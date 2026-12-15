import 'dart:async';
import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// The two Cloud tiers. Product ids must match App Store Connect, Play
/// Console and `public.cloud_plans`.
enum CloudTier {
  gb5('cloud_5gb_monthly', 5),
  gb20('cloud_20gb_monthly', 20);

  const CloudTier(this.productId, this.gigabytes);
  final String productId;
  final int gigabytes;

  static CloudTier? fromProduct(String? id) => values.where((t) => t.productId == id).firstOrNull;
  static CloudTier? fromTier(String? tier) => switch (tier) {
    'cloud_5gb' => gb5,
    'cloud_20gb' => gb20,
    _ => null,
  };
}

class StoreEvent {
  const StoreEvent({required this.ok, this.message, this.pending = false});
  final bool ok;
  final bool pending;
  final String? message;
}

/// App Store / Google Play subscriptions for Cloud. Every purchase is checked
/// by the `verify-purchase` edge function before it unlocks anything.
class StoreService {
  StoreService(this._sb, {InAppPurchase? iap}) : _iap = iap ?? InAppPurchase.instance;
  final SupabaseClient _sb;
  final InAppPurchase _iap;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  final _events = StreamController<StoreEvent>.broadcast();
  Stream<StoreEvent> get events => _events.stream;

  /// Starts listening for purchases (including ones finished while the app
  /// was closed). Call once at start-up.
  void start() {
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      _events.add(StoreEvent(ok: false, message: '$e'));
    });
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _events.close();
  }

  Future<bool> get available => _iap.isAvailable();

  /// Store products by tier, with local prices.
  Future<Map<CloudTier, ProductDetails>> products() async {
    final res = await _iap.queryProductDetails({for (final t in CloudTier.values) t.productId});
    final out = <CloudTier, ProductDetails>{};
    for (final p in res.productDetails) {
      final tier = CloudTier.fromProduct(p.id);
      if (tier == null) continue;
      // Play lists one entry per offer; prefer the plain base plan.
      if (p is GooglePlayProductDetails && out[tier] != null) {
        final phases = p.productDetails.subscriptionOfferDetails?[p.subscriptionIndex ?? 0].pricingPhases ?? const [];
        if (phases.length > 1) continue;
      }
      out[tier] = p;
    }
    return out;
  }

  /// Buys [tier]. On Android, switching from another tier upgrades straight
  /// away and downgrades at renewal; the App Store does the same by itself
  /// because both tiers are in one subscription group.
  Future<void> buy(ProductDetails product, {required CloudTier? current, required CloudTier target}) async {
    final user = _sb.auth.currentUser;
    if (user == null) throw StateError('Sign in first.');
    PurchaseParam param = PurchaseParam(productDetails: product, applicationUserName: user.id);
    if (Platform.isAndroid && product is GooglePlayProductDetails) {
      ChangeSubscriptionParam? change;
      if (current != null && current != target) {
        final old = await _currentPlayPurchase();
        if (old != null) {
          change = ChangeSubscriptionParam(
            oldPurchaseDetails: old,
            replacementMode: target.gigabytes > current.gigabytes
                ? ReplacementMode.chargeProratedPrice
                : ReplacementMode.deferred,
          );
        }
      }
      param = GooglePlayPurchaseParam(
        productDetails: product,
        applicationUserName: user.id,
        offerToken: product.offerToken,
        changeSubscriptionParam: change,
      );
    }
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<GooglePlayPurchaseDetails?> _currentPlayPurchase() async {
    final addition = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final res = await addition.queryPastPurchases();
    return res.pastPurchases
        .where((p) => CloudTier.fromProduct(p.productID) != null)
        .firstOrNull;
  }

  /// "Restore purchases": the store replays past purchases on the stream.
  Future<void> restore() => _iap.restorePurchases(applicationUserName: _sb.auth.currentUser?.id);

  /// The store's own page for cancelling or changing the plan.
  Future<void> manage() async {
    if (Platform.isIOS) {
      try {
        await _iap.getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>().showManageSubscriptions();
        return;
      } catch (_) {}
      await launchUrl(Uri.parse('https://apps.apple.com/account/subscriptions'), mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(
        Uri.parse('https://play.google.com/store/account/subscriptions'),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (CloudTier.fromProduct(p.productID) == null) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          _events.add(const StoreEvent(ok: false, pending: true));
        case PurchaseStatus.canceled:
          _events.add(const StoreEvent(ok: false));
        case PurchaseStatus.error:
          _events.add(StoreEvent(ok: false, message: p.error?.message));
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          try {
            final res = await verify(p);
            _events.add(StoreEvent(ok: res));
          } catch (e) {
            _events.add(StoreEvent(ok: false, message: '$e'));
          }
      }
      // Finish the transaction either way so the store doesn't replay it
      // forever. Play's acknowledgement is also done on the server.
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  /// Redeems a Cloud promo code for the signed-in account. Android only:
  /// App Store rule 3.1.1 doesn't allow iOS apps to unlock features with
  /// their own codes (iPhone users redeem on expenses.getnali.com/redeem).
  /// Returns the date the plan runs to.
  Future<DateTime> redeemPromo(String code) async {
    try {
      final res = await _sb.functions.invoke('redeem-promo', body: {'code': code.trim().toUpperCase()});
      return DateTime.parse((res.data as Map)['until'] as String).toLocal();
    } on FunctionException catch (e) {
      final d = e.details;
      throw Exception((d is Map ? d['error'] as String? : null) ?? "Couldn't redeem the code.");
    }
  }

  static bool get canRedeemInApp => Platform.isAndroid;

  /// Sends the purchase to the server, which checks it with the store.
  Future<bool> verify(PurchaseDetails p) async {
    final body = Platform.isIOS || Platform.isMacOS
        ? {'store': 'app_store', 'transactionId': p.purchaseID}
        : {'store': 'play', 'purchaseToken': p.verificationData.serverVerificationData};
    try {
      final res = await _sb.functions.invoke('verify-purchase', body: body);
      final data = (res.data as Map).cast<String, dynamic>();
      return data['live'] == true;
    } on FunctionException catch (e) {
      final d = e.details;
      throw Exception((d is Map ? d['error'] as String? : null) ?? "Couldn't check the purchase.");
    }
  }
}
