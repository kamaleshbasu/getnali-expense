import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/archive_service.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';
import 'backup_tiles.dart';

String formatBytes(int b) {
  const gb = 1024 * 1024 * 1024;
  const mb = 1024 * 1024;
  if (b >= gb) return '${(b / gb).toStringAsFixed(b >= 10 * gb ? 0 : 1)} GB';
  if (b >= mb) return '${(b / mb).toStringAsFixed(0)} MB';
  return '${(b / 1024).toStringAsFixed(0)} KB';
}

final _productsProvider =
    FutureProvider.autoDispose<Map<CloudTier, ProductDetails>>((ref) async {
      final store = ref.watch(storeProvider);
      if (!Env.storePurchases || store == null || !await store.available) {
        return const {};
      }
      return store.products();
    });

/// Settings → Storage: "On this phone" (free) or "Cloud" (paid, synced).
class StorageScreen extends ConsumerStatefulWidget {
  const StorageScreen({super.key});
  @override
  ConsumerState<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends ConsumerState<StorageScreen> {
  bool _busy = false;
  StreamSubscription<StoreEvent>? _events;

  @override
  void initState() {
    super.initState();
    _events = ref.read(storeProvider)?.events.listen(_onStore);
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  void _onStore(StoreEvent e) {
    if (!mounted) return;
    final l = context.l10n;
    setState(() => _busy = false);
    ref.invalidate(cloudUsageProvider);
    ref.invalidate(archiveEntitledProvider);
    if (e.ok) {
      showSnack(context, l.cloudActive);
      _turnOnCloud();
    } else if (e.pending) {
      showSnack(context, l.purchasePending);
    } else if (e.message != null) {
      showSnack(context, l.purchaseFailed(e.message!));
    }
  }

  Future<void> _turnOnCloud() async {
    await ref.read(storageModeProvider.notifier).set('cloud');
    setState(() => _busy = true);
    try {
      await ref.read(cloudSyncProvider)?.sync();
      if (mounted) showSnack(context, context.l10n.cloudSynced);
    } on CloudFullException {
      if (mounted) showSnack(context, context.l10n.cloudFull);
    } catch (e) {
      if (mounted) showSnack(context, context.l10n.cloudSyncFailed('$e'));
    } finally {
      ref.invalidate(cloudUsageProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _turnOffCloud() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.cloudOffTitle),
        content: Text(l.cloudOffBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.cloudOffConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final archive = ref.read(archiveProvider)!;
      final repo = ref.read(repoProvider);
      // Bring back images that only exist in the cloud before deleting it.
      final offPhone = await repo.archivedOffPhoneBetween(
        DateTime(1970),
        DateTime(3000),
      );
      await archive.restore(offPhone);
      await archive.deleteAll();
      await ref.read(cloudSyncProvider)?.reset();
      await ref.read(storageModeProvider.notifier).set('phone');
      if (mounted) showSnack(context, l.cloudOffDone);
    } catch (e) {
      if (mounted) showSnack(context, l.cloudSyncFailed('$e'));
    } finally {
      ref.invalidate(cloudUsageProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _redeem() async {
    final l = context.l10n;
    final ctl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.promoCode),
        content: TextField(
          controller: ctl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'NALI-XXXX-XXXX'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctl.text),
            child: Text(l.redeem),
          ),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      final until = await ref.read(storeProvider)!.redeemPromo(code);
      ref.invalidate(cloudUsageProvider);
      if (mounted) {
        showSnack(context, l.promoRedeemed(DateFormat.yMMMd().format(until)));
      }
      await _turnOnCloud();
    } catch (e) {
      if (mounted) showSnack(context, '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _buy(
    ProductDetails p,
    CloudTier target,
    CloudTier? current,
  ) async {
    setState(() => _busy = true);
    try {
      await ref.read(storeProvider)!.buy(p, current: current, target: target);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, context.l10n.purchaseFailed('$e'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final mode = ref.watch(storageModeProvider);
    final signedIn = ref.watch(dbAccountProvider) != 'local';
    final usage = ref.watch(cloudUsageProvider).value;
    final entitled = usage?.entitled == true;
    final current = CloudTier.fromTier(usage?.tier);
    final products = ref.watch(_productsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.storage)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (mode == 'cloud' && usage != null && !entitled)
            Card(
              color: Samipe.red50,
              child: ListTile(
                leading: const Icon(Icons.cloud_off, color: Samipe.red),
                title: Text(l.cloudLapsedTitle),
                subtitle: Text(l.cloudLapsedBody),
              ),
            ),
          Section(
            title: l.whereReceiptsLive,
            child: Card(
              child: RadioGroup<String>(
                groupValue: mode,
                onChanged: (v) {
                  if (_busy || v == mode) return;
                  if (v == 'phone') {
                    _turnOffCloud();
                  } else if (entitled) {
                    _turnOnCloud();
                  } else {
                    showSnack(
                      context,
                      Env.storePurchases
                          ? l.cloudPickPlan
                          : StoreService.canRedeemInApp
                          ? l.cloudNeedsCode
                          : l.cloudByInvitation,
                    );
                  }
                },
                child: Column(
                  children: [
                    RadioListTile<String>(
                      value: 'phone',
                      title: Text(l.storagePhone),
                      subtitle: Text(l.storagePhoneBody),
                    ),
                    RadioListTile<String>(
                      value: 'cloud',
                      enabled: signedIn,
                      title: Text(l.storageCloud),
                      subtitle: Text(
                        !signedIn
                            ? l.storageCloudSignIn
                            : Env.storePurchases
                            ? l.storageCloudBody
                            : l.storageCloudBodyPromo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (mode == 'phone')
            Section(
              title: l.data,
              child: const Card(child: BackupTiles()),
            ),
          if (signedIn && entitled && usage != null)
            Section(
              title: l.cloudUsageTitle,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.cloudUsage(
                          formatBytes(usage.usedBytes),
                          formatBytes(usage.quotaBytes),
                        ),
                        style: Samipe.data(),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: usage.fraction,
                        color: usage.nearlyFull ? Samipe.red : null,
                      ),
                      if (usage.nearlyFull) ...[
                        const SizedBox(height: 8),
                        Text(
                          usage.fraction >= 1 ? l.cloudFull : l.cloudNearlyFull,
                          style: const TextStyle(color: Samipe.red),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          if (signedIn && Env.storePurchases)
            Section(
              title: entitled ? l.cloudChangePlan : l.cloudPlans,
              child: Card(
                child: products.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator(),
                  ),
                  error: (e, _) => ListTile(title: Text(l.storeUnavailable)),
                  data: (ps) => ps.isEmpty
                      ? ListTile(title: Text(l.storeUnavailable))
                      : Column(
                          children: [
                            for (final t in CloudTier.values)
                              if (ps[t] != null)
                                ListTile(
                                  leading: Icon(
                                    t == CloudTier.gb5
                                        ? Icons.cloud_outlined
                                        : Icons.cloud,
                                  ),
                                  title: Text(l.cloudTier(t.gigabytes)),
                                  subtitle: Text(l.perMonth(ps[t]!.price)),
                                  trailing: current == t
                                      ? StatusPill(
                                          l.currentPlan,
                                          tone: PillTone.approved,
                                        )
                                      : FilledButton(
                                          onPressed: _busy
                                              ? null
                                              : () => _buy(ps[t]!, t, current),
                                          child: Text(
                                            current == null
                                                ? l.subscribe
                                                : t.gigabytes >
                                                      current.gigabytes
                                                ? l.upgrade
                                                : l.downgrade,
                                          ),
                                        ),
                                ),
                            if (current != null && current == CloudTier.gb20)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: Text(
                                  l.downgradeNote,
                                  style: const TextStyle(
                                    color: Samipe.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ),
          if (signedIn && (Env.storePurchases || StoreService.canRedeemInApp))
            Card(
              child: Column(
                children: [
                  if (Env.storePurchases)
                    ListTile(
                      leading: const Icon(Icons.restore),
                      title: Text(l.restorePurchases),
                      onTap: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              await ref.read(storeProvider)?.restore();
                              if (mounted) setState(() => _busy = false);
                            },
                    ),
                  if (StoreService.canRedeemInApp)
                    ListTile(
                      leading: const Icon(Icons.redeem),
                      title: Text(l.promoCode),
                      subtitle: Text(l.promoCodeSub),
                      onTap: _busy ? null : _redeem,
                    ),
                  if (entitled && Env.storePurchases)
                    ListTile(
                      leading: const Icon(Icons.manage_accounts_outlined),
                      title: Text(l.manageSubscription),
                      subtitle: Text(l.manageSubscriptionSub),
                      onTap: () => ref.read(storeProvider)?.manage(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
