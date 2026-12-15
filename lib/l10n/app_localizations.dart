import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('ja'),
    Locale('zh'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @accepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get accepted;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @possibleDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get possibleDuplicate;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @couldntLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load'**
  String get couldntLoad;

  /// No description provided for @unknownMerchant.
  ///
  /// In en, this message translates to:
  /// **'Unknown merchant'**
  String get unknownMerchant;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get lastMonth;

  /// No description provided for @thisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get thisYear;

  /// No description provided for @lastYear.
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get lastYear;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @atLeast8.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters.'**
  String get atLeast8;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String dateRange(String from, String to);

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get navReceipts;

  /// No description provided for @navSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get navSharing;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @addReceipt.
  ///
  /// In en, this message translates to:
  /// **'Add receipt'**
  String get addReceipt;

  /// No description provided for @brandTagline1.
  ///
  /// In en, this message translates to:
  /// **'Every receipt, '**
  String get brandTagline1;

  /// No description provided for @brandTagline2.
  ///
  /// In en, this message translates to:
  /// **'counted.'**
  String get brandTagline2;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account'**
  String get signInCodeTitle;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @signInPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Use the email and password for your account.'**
  String get signInPasswordIntro;

  /// No description provided for @signInCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a 6-digit code. New here? This creates your account. You can add a password later in Settings.'**
  String get signInCodeIntro;

  /// No description provided for @resetIntro.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a code. Enter it with your new password.'**
  String get resetIntro;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @codeFromEmail.
  ///
  /// In en, this message translates to:
  /// **'Code from your email'**
  String get codeFromEmail;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @emailMeCode.
  ///
  /// In en, this message translates to:
  /// **'Email me a code'**
  String get emailMeCode;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get setNewPassword;

  /// No description provided for @emailMeResetCode.
  ///
  /// In en, this message translates to:
  /// **'Email me a reset code'**
  String get emailMeResetCode;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @useEmailedCode.
  ///
  /// In en, this message translates to:
  /// **'New here, or no password? Get an emailed code'**
  String get useEmailedCode;

  /// No description provided for @sendNewCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get sendNewCode;

  /// No description provided for @usePasswordInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a password instead'**
  String get usePasswordInstead;

  /// No description provided for @continueWithoutAccount.
  ///
  /// In en, this message translates to:
  /// **'Continue without an account'**
  String get continueWithoutAccount;

  /// No description provided for @withoutAccountNote.
  ///
  /// In en, this message translates to:
  /// **'Without an account, receipts stay on this phone only and you can\'t invite people. You can sign in later from Settings and keep everything.'**
  String get withoutAccountNote;

  /// No description provided for @errSendCode.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the code. Try again.'**
  String get errSendCode;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Check your connection and try again.'**
  String get errGeneric;

  /// No description provided for @errBadLogin.
  ///
  /// In en, this message translates to:
  /// **'That email and password don\'t match. Try again, or use Forgot password.'**
  String get errBadLogin;

  /// No description provided for @errBadCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Ask for a new one.'**
  String get errBadCode;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get errInvalidEmail;

  /// No description provided for @errEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get errEnterPassword;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}.'**
  String codeSentTo(String email);

  /// No description provided for @errEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your email.'**
  String get errEnterCode;

  /// No description provided for @errPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Choose a password of at least 8 characters.'**
  String get errPasswordLength;

  /// No description provided for @setUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get setUp;

  /// No description provided for @byoKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring your own AI key'**
  String get byoKeyTitle;

  /// No description provided for @byoKeyIntro.
  ///
  /// In en, this message translates to:
  /// **'Receipts are read by Claude, OpenAI or DeepSeek using your own API key, so you only pay for what you scan. You can change this later in Settings.'**
  String get byoKeyIntro;

  /// No description provided for @baseCurrencyNote.
  ///
  /// In en, this message translates to:
  /// **'Totals are shown in this currency. Receipts in other currencies keep their own subtotals and are converted with hourly exchange rates.'**
  String get baseCurrencyNote;

  /// No description provided for @startScanning.
  ///
  /// In en, this message translates to:
  /// **'Start scanning'**
  String get startScanning;

  /// No description provided for @apiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'{provider} API key'**
  String apiKeyLabel(String provider);

  /// No description provided for @keySavedHint.
  ///
  /// In en, this message translates to:
  /// **'Saved. Paste a new key to replace it.'**
  String get keySavedHint;

  /// No description provided for @keySavedDevice.
  ///
  /// In en, this message translates to:
  /// **'Key saved on this device only.'**
  String get keySavedDevice;

  /// No description provided for @keyStaysDevice.
  ///
  /// In en, this message translates to:
  /// **'Your key stays on this device, in the secure keychain.'**
  String get keyStaysDevice;

  /// No description provided for @saveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get saveKey;

  /// No description provided for @removeKey.
  ///
  /// In en, this message translates to:
  /// **'Remove key'**
  String get removeKey;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Send receipt images to {provider} to read them'**
  String consentTitle(String provider);

  /// No description provided for @consentBody.
  ///
  /// In en, this message translates to:
  /// **'Each photo or PDF you add is sent to {provider} with your key, only to extract its items and totals. Nothing is sent until you allow this.'**
  String consentBody(String provider);

  /// No description provided for @deepseekNoPdf.
  ///
  /// In en, this message translates to:
  /// **'DeepSeek can\'t read PDFs. Use photos, or switch to Claude or OpenAI for PDFs.'**
  String get deepseekNoPdf;

  /// No description provided for @baseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Base currency'**
  String get baseCurrency;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemLanguage;

  /// No description provided for @errReadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that receipt. {error}'**
  String errReadReceipt(String error);

  /// No description provided for @sentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {email}.'**
  String sentTo(String email);

  /// No description provided for @errSend.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send it. {error}'**
  String errSend(String error);

  /// No description provided for @consentDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this receipt to {provider}?'**
  String consentDialogTitle(String provider);

  /// No description provided for @consentDialogBody.
  ///
  /// In en, this message translates to:
  /// **'To read the items, tax and total, the image or PDF is sent to {provider} using your API key. It is used only to extract this receipt. You can switch providers or turn this off in Settings.'**
  String consentDialogBody(String provider);

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @addAReceipt.
  ///
  /// In en, this message translates to:
  /// **'Add a receipt'**
  String get addAReceipt;

  /// No description provided for @addTo.
  ///
  /// In en, this message translates to:
  /// **'Add to'**
  String get addTo;

  /// No description provided for @myReceipts.
  ///
  /// In en, this message translates to:
  /// **'My receipts'**
  String get myReceipts;

  /// No description provided for @ownersReceipts.
  ///
  /// In en, this message translates to:
  /// **'{email}\'s receipts'**
  String ownersReceipts(String email);

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo or screenshot'**
  String get choosePhoto;

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'Import a PDF or file'**
  String get importFile;

  /// No description provided for @readingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Reading the receipt…'**
  String get readingReceipt;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @receiptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 receipt} other{{count} receipts}}'**
  String receiptCount(int count);

  /// No description provided for @taxPaid.
  ///
  /// In en, this message translates to:
  /// **'Tax paid'**
  String get taxPaid;

  /// No description provided for @pctOfSpend.
  ///
  /// In en, this message translates to:
  /// **'{pct}% of spend'**
  String pctOfSpend(String pct);

  /// No description provided for @noRate.
  ///
  /// In en, this message translates to:
  /// **'No rate'**
  String get noRate;

  /// No description provided for @noRateBody.
  ///
  /// In en, this message translates to:
  /// **'No exchange rate yet for {currencies}. Those receipts are left out of the {base} total.'**
  String noRateBody(String currencies, String base);

  /// No description provided for @noReceiptsMonth.
  ///
  /// In en, this message translates to:
  /// **'No receipts this month'**
  String get noReceiptsMonth;

  /// No description provided for @noReceiptsMonthBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Add receipt to scan one. Items, tax and the total are read for you.'**
  String get noReceiptsMonthBody;

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get byCategory;

  /// No description provided for @last6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months · {base}'**
  String last6Months(String base);

  /// No description provided for @topMerchants.
  ///
  /// In en, this message translates to:
  /// **'Top merchants'**
  String get topMerchants;

  /// No description provided for @ratesNotLoadedPull.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates not loaded yet. Pull down to refresh.'**
  String get ratesNotLoadedPull;

  /// No description provided for @ratesAttributionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rates by Exchange Rate API (exchangerate-api.com). Updated {time}.'**
  String ratesAttributionUpdated(String time);

  /// No description provided for @byCurrency.
  ///
  /// In en, this message translates to:
  /// **'By currency'**
  String get byCurrency;

  /// No description provided for @currencyRowSub.
  ///
  /// In en, this message translates to:
  /// **'{receipts} · tax {tax}'**
  String currencyRowSub(String receipts, String tax);

  /// No description provided for @totalIn.
  ///
  /// In en, this message translates to:
  /// **'Total in {currency}'**
  String totalIn(String currency);

  /// No description provided for @searchMerchants.
  ///
  /// In en, this message translates to:
  /// **'Search merchants'**
  String get searchMerchants;

  /// No description provided for @needsCheck.
  ///
  /// In en, this message translates to:
  /// **'Needs a check'**
  String get needsCheck;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHere;

  /// No description provided for @nothingHereBody.
  ///
  /// In en, this message translates to:
  /// **'Scanned receipts show up here, newest first.'**
  String get nothingHereBody;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @receiptNotFound.
  ///
  /// In en, this message translates to:
  /// **'Receipt not found'**
  String get receiptNotFound;

  /// No description provided for @maybeDeleted.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get maybeDeleted;

  /// No description provided for @deleteReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this receipt?'**
  String get deleteReceiptTitle;

  /// No description provided for @deleteReceiptBody.
  ///
  /// In en, this message translates to:
  /// **'The receipt and its image are removed from this phone.'**
  String get deleteReceiptBody;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @duplicateBody.
  ///
  /// In en, this message translates to:
  /// **'Another receipt has the same merchant, date and total.'**
  String get duplicateBody;

  /// No description provided for @viewOther.
  ///
  /// In en, this message translates to:
  /// **'View the other one'**
  String get viewOther;

  /// No description provided for @notDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Not a duplicate'**
  String get notDuplicate;

  /// No description provided for @checkDetails.
  ///
  /// In en, this message translates to:
  /// **'Check these details'**
  String get checkDetails;

  /// No description provided for @looksRight.
  ///
  /// In en, this message translates to:
  /// **'Looks right'**
  String get looksRight;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @merchant.
  ///
  /// In en, this message translates to:
  /// **'Merchant'**
  String get merchant;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @currencyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Currency (ISO code, e.g. USD)'**
  String get currencyPrompt;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @addedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by'**
  String get addedBy;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'Items · {count}'**
  String itemsCount(int count);

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'No items were read.'**
  String get noItems;

  /// No description provided for @totals.
  ///
  /// In en, this message translates to:
  /// **'Totals'**
  String get totals;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @taxTotal.
  ///
  /// In en, this message translates to:
  /// **'Tax total'**
  String get taxTotal;

  /// No description provided for @tip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get tip;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @readBy.
  ///
  /// In en, this message translates to:
  /// **'Read by {model}'**
  String readBy(String model);

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qty;

  /// No description provided for @amountIn.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String amountIn(String currency);

  /// No description provided for @addedByBodyAccepted.
  ///
  /// In en, this message translates to:
  /// **'Added by {email}. It counts towards your totals.'**
  String addedByBodyAccepted(String email);

  /// No description provided for @addedByBodyRejected.
  ///
  /// In en, this message translates to:
  /// **'Added by {email}. It is left out of your totals.'**
  String addedByBodyRejected(String email);

  /// No description provided for @signInToRestore.
  ///
  /// In en, this message translates to:
  /// **'Sign in to restore archived images.'**
  String get signInToRestore;

  /// No description provided for @errRestoreImage.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the image. Try again.'**
  String get errRestoreImage;

  /// No description provided for @archivedLabel.
  ///
  /// In en, this message translates to:
  /// **'ARCHIVED'**
  String get archivedLabel;

  /// No description provided for @tapToRestore.
  ///
  /// In en, this message translates to:
  /// **'Tap to restore'**
  String get tapToRestore;

  /// No description provided for @signInToShare.
  ///
  /// In en, this message translates to:
  /// **'Sign in to share'**
  String get signInToShare;

  /// No description provided for @signInToShareBody.
  ///
  /// In en, this message translates to:
  /// **'Inviting people to add receipts needs an account. Your receipts on this phone stay as they are.'**
  String get signInToShareBody;

  /// No description provided for @tabReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get tabReview;

  /// No description provided for @tabPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get tabPeople;

  /// No description provided for @tabSharedWithMe.
  ///
  /// In en, this message translates to:
  /// **'Shared with me'**
  String get tabSharedWithMe;

  /// No description provided for @readNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Read 1 new receipt.} other{Read {count} new receipts.}}'**
  String readNew(int count);

  /// No description provided for @noSharedYet.
  ///
  /// In en, this message translates to:
  /// **'No shared receipts yet'**
  String get noSharedYet;

  /// No description provided for @noSharedYetBody.
  ///
  /// In en, this message translates to:
  /// **'When people you invite add receipts, they appear here. Accepted ones are read with your API key and added to your totals.'**
  String get noSharedYetBody;

  /// No description provided for @pullToFetch.
  ///
  /// In en, this message translates to:
  /// **'Pull down to fetch new receipts.'**
  String get pullToFetch;

  /// No description provided for @waitingToRead.
  ///
  /// In en, this message translates to:
  /// **'Waiting to read'**
  String get waitingToRead;

  /// No description provided for @inviteSomeone.
  ///
  /// In en, this message translates to:
  /// **'Invite someone'**
  String get inviteSomeone;

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'They\'ll get an email with a link to the app. Once they sign in with this address, they can add receipts to your account.'**
  String get inviteBody;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send invite'**
  String get sendInvite;

  /// No description provided for @inviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invite sent to {email}.'**
  String inviteSent(String email);

  /// No description provided for @errInvite.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the invite. {error}'**
  String errInvite(String error);

  /// No description provided for @peopleIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose whether each person\'s receipts are accepted automatically. You can still change any single receipt later.'**
  String get peopleIntro;

  /// No description provided for @peopleCount.
  ///
  /// In en, this message translates to:
  /// **'People · {count}'**
  String peopleCount(int count);

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @invited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get invited;

  /// No description provided for @removeAccess.
  ///
  /// In en, this message translates to:
  /// **'Remove access'**
  String get removeAccess;

  /// No description provided for @autoAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept their receipts automatically'**
  String get autoAccept;

  /// No description provided for @autoAcceptOn.
  ///
  /// In en, this message translates to:
  /// **'New receipts count towards your totals.'**
  String get autoAcceptOn;

  /// No description provided for @autoAcceptOff.
  ///
  /// In en, this message translates to:
  /// **'Each new receipt waits for your approval. We\'ll email you when one arrives.'**
  String get autoAcceptOff;

  /// No description provided for @noInvites.
  ///
  /// In en, this message translates to:
  /// **'No invites yet'**
  String get noInvites;

  /// No description provided for @noInvitesBody.
  ///
  /// In en, this message translates to:
  /// **'When someone invites you to add receipts, their account shows up here. Use Add receipt and pick it under \"Add to\".'**
  String get noInvitesBody;

  /// No description provided for @canAddFor.
  ///
  /// In en, this message translates to:
  /// **'You can add receipts for'**
  String get canAddFor;

  /// No description provided for @sentByYou.
  ///
  /// In en, this message translates to:
  /// **'Sent by you'**
  String get sentByYou;

  /// No description provided for @exportIntro.
  ///
  /// In en, this message translates to:
  /// **'An Excel file with sheets for receipts, items, monthly totals per currency, and categories.'**
  String get exportIntro;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @exportAndShare.
  ///
  /// In en, this message translates to:
  /// **'Export and share'**
  String get exportAndShare;

  /// No description provided for @exportShareNote.
  ///
  /// In en, this message translates to:
  /// **'Opens the share sheet. Pick any mail app (Gmail, Proton, Zoho, Mail), Google Drive, Files, or a chat app.'**
  String get exportShareNote;

  /// No description provided for @receiptReading.
  ///
  /// In en, this message translates to:
  /// **'Receipt reading'**
  String get receiptReading;

  /// No description provided for @money.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get money;

  /// No description provided for @ratesNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates not loaded yet.'**
  String get ratesNotLoaded;

  /// No description provided for @ratesUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates updated {time}. Checked every hour.'**
  String ratesUpdatedAt(String time);

  /// No description provided for @ratesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates updated.'**
  String get ratesUpdated;

  /// No description provided for @errRates.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the rates service.'**
  String get errRates;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @exportToExcel.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportToExcel;

  /// No description provided for @cloudArchive.
  ///
  /// In en, this message translates to:
  /// **'Cloud archive'**
  String get cloudArchive;

  /// No description provided for @cloudArchiveSub.
  ///
  /// In en, this message translates to:
  /// **'Move old receipt images off your phone'**
  String get cloudArchiveSub;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @localModeNote.
  ///
  /// In en, this message translates to:
  /// **'Using the app without an account. Sign in to invite people; your receipts on this phone are kept.'**
  String get localModeNote;

  /// No description provided for @signedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get signedIn;

  /// No description provided for @setChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Set or change password'**
  String get setChangePassword;

  /// No description provided for @setChangePasswordSub.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email and password next time.'**
  String get setChangePasswordSub;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountSub.
  ///
  /// In en, this message translates to:
  /// **'Removes your account, shared data and everything on this phone.'**
  String get deleteAccountSub;

  /// No description provided for @setPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a password'**
  String get setPassword;

  /// No description provided for @typeAgain.
  ///
  /// In en, this message translates to:
  /// **'Type it again'**
  String get typeAgain;

  /// No description provided for @errMin8.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get errMin8;

  /// No description provided for @errMismatch.
  ///
  /// In en, this message translates to:
  /// **'Those don\'t match.'**
  String get errMismatch;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved.'**
  String get passwordSaved;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account, your invites, receipts shared with you, archived images, and every receipt on this phone. It cannot be undone. Export first if you want a copy.'**
  String get deleteAccountBody;

  /// No description provided for @deleteEverything.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteEverything;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @archiveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Archive 1 image?} other{Archive {count} images?}}'**
  String archiveConfirmTitle(int count);

  /// No description provided for @archiveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Each image is uploaded to your private cloud archive, then removed from this phone once it is safely stored. Receipt details and totals stay on the phone. You can restore images any time.'**
  String get archiveConfirmBody;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archivedNofM.
  ///
  /// In en, this message translates to:
  /// **'Archived {n} of {m} images.'**
  String archivedNofM(int n, int m);

  /// No description provided for @restoredN.
  ///
  /// In en, this message translates to:
  /// **'Restored {n} images to this phone.'**
  String restoredN(int n);

  /// No description provided for @archiveHeadline.
  ///
  /// In en, this message translates to:
  /// **'Free up space on your phone'**
  String get archiveHeadline;

  /// No description provided for @archiveIntro.
  ///
  /// In en, this message translates to:
  /// **'Move receipt images for a period to private cloud storage. Totals and items stay on the phone; images come back when you need them.'**
  String get archiveIntro;

  /// No description provided for @signInForArchive.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use the archive'**
  String get signInForArchive;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @paidFeature.
  ///
  /// In en, this message translates to:
  /// **'Paid feature'**
  String get paidFeature;

  /// No description provided for @archiveActive.
  ///
  /// In en, this message translates to:
  /// **'Your archive is active.'**
  String get archiveActive;

  /// No description provided for @archiveInactive.
  ///
  /// In en, this message translates to:
  /// **'Archiving isn\'t active on this account yet. You can still restore anything you archived before.'**
  String get archiveInactive;

  /// No description provided for @last3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get last3Months;

  /// No description provided for @olderThanYear.
  ///
  /// In en, this message translates to:
  /// **'Older than a year'**
  String get olderThanYear;

  /// No description provided for @onThisPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get onThisPhone;

  /// No description provided for @imagesSize.
  ///
  /// In en, this message translates to:
  /// **'{count} images · {size}'**
  String imagesSize(int count, String size);

  /// No description provided for @archiveAndRemove.
  ///
  /// In en, this message translates to:
  /// **'Archive and remove from phone'**
  String get archiveAndRemove;

  /// No description provided for @inTheArchive.
  ///
  /// In en, this message translates to:
  /// **'In the archive'**
  String get inTheArchive;

  /// No description provided for @imagesNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{count} images not on this phone'**
  String imagesNotOnPhone(int count);

  /// No description provided for @restoreToPhone.
  ///
  /// In en, this message translates to:
  /// **'Restore to phone'**
  String get restoreToPhone;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get starting;

  /// No description provided for @nOfM.
  ///
  /// In en, this message translates to:
  /// **'{n} of {m}'**
  String nOfM(int n, int m);

  /// No description provided for @formatLabel.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get formatLabel;

  /// No description provided for @includeImages.
  ///
  /// In en, this message translates to:
  /// **'Include receipt images (ZIP)'**
  String get includeImages;

  /// No description provided for @includeImagesSub.
  ///
  /// In en, this message translates to:
  /// **'Each image is named after its reference in the file, like R-1A2B3C4D.'**
  String get includeImagesSub;

  /// No description provided for @accountMapping.
  ///
  /// In en, this message translates to:
  /// **'Account mapping'**
  String get accountMapping;

  /// No description provided for @accountMappingSub.
  ///
  /// In en, this message translates to:
  /// **'Match categories to accounts in {tool}.'**
  String accountMappingSub(String tool);

  /// No description provided for @formatNoteBank.
  ///
  /// In en, this message translates to:
  /// **'A bank statement CSV in {currency}. Categorise each line in {tool} after importing.'**
  String formatNoteBank(String currency, String tool);

  /// No description provided for @formatNoteXero.
  ///
  /// In en, this message translates to:
  /// **'A bills CSV for Xero (Bills to pay > Import). One bill per receipt, in its own currency.'**
  String get formatNoteXero;

  /// No description provided for @formatNoteZoho.
  ///
  /// In en, this message translates to:
  /// **'An expenses CSV for Zoho Books (Expenses > Import). Check the columns on the Map Fields step.'**
  String get formatNoteZoho;

  /// No description provided for @formatNoteHolded.
  ///
  /// In en, this message translates to:
  /// **'A journal workbook for Holded (Import > Libro diario), in {currency}. Two lines per receipt.'**
  String formatNoteHolded(String currency);

  /// No description provided for @formatNoteAlegra.
  ///
  /// In en, this message translates to:
  /// **'A purchases CSV for Alegra. Alegra has no published template for importing expenses, so check the columns before you import.'**
  String get formatNoteAlegra;

  /// No description provided for @skippedNoRate.
  ///
  /// In en, this message translates to:
  /// **'{count} receipts had no exchange rate and were left out.'**
  String skippedNoRate(int count);

  /// No description provided for @missingImages.
  ///
  /// In en, this message translates to:
  /// **'{count} images aren\'t on this phone and were left out of the ZIP.'**
  String missingImages(int count);

  /// No description provided for @accountHint.
  ///
  /// In en, this message translates to:
  /// **'Account code or name'**
  String get accountHint;

  /// No description provided for @accountHintHolded.
  ///
  /// In en, this message translates to:
  /// **'Number then name, e.g. 62900000 Otros servicios'**
  String get accountHintHolded;

  /// No description provided for @paymentAccount.
  ///
  /// In en, this message translates to:
  /// **'Paid from account'**
  String get paymentAccount;

  /// No description provided for @taxType.
  ///
  /// In en, this message translates to:
  /// **'Tax type'**
  String get taxType;

  /// No description provided for @dateFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get dateFormatLabel;

  /// No description provided for @keySavedMasked.
  ///
  /// In en, this message translates to:
  /// **'Saved key: {key}'**
  String keySavedMasked(String key);

  /// No description provided for @keyWorks.
  ///
  /// In en, this message translates to:
  /// **'Key works.'**
  String get keyWorks;

  /// No description provided for @keyRejected.
  ///
  /// In en, this message translates to:
  /// **'{provider} rejected this key. Check it and paste it again.'**
  String keyRejected(String provider);

  /// No description provided for @keyUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Key saved. Couldn\'t check it right now.'**
  String get keyUnchecked;

  /// No description provided for @testKey.
  ///
  /// In en, this message translates to:
  /// **'Test key'**
  String get testKey;

  /// No description provided for @choosePhotos.
  ///
  /// In en, this message translates to:
  /// **'Choose photos or screenshots'**
  String get choosePhotos;

  /// No description provided for @importFiles.
  ///
  /// In en, this message translates to:
  /// **'Import PDFs or files'**
  String get importFiles;

  /// No description provided for @readingNofM.
  ///
  /// In en, this message translates to:
  /// **'Reading {n} of {m}…'**
  String readingNofM(int n, int m);

  /// No description provided for @readCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Read 1 receipt.} other{Read {count} receipts.}}'**
  String readCount(int count);

  /// No description provided for @needCheckCount.
  ///
  /// In en, this message translates to:
  /// **'{count} need a check.'**
  String needCheckCount(int count);

  /// No description provided for @failedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} couldn\'t be read.'**
  String failedCount(int count);

  /// No description provided for @takeAnotherTitle.
  ///
  /// In en, this message translates to:
  /// **'Take another photo?'**
  String get takeAnotherTitle;

  /// No description provided for @takeAnotherBody.
  ///
  /// In en, this message translates to:
  /// **'Add the next receipt, or tap Done to start reading.'**
  String get takeAnotherBody;

  /// No description provided for @takeAnother.
  ///
  /// In en, this message translates to:
  /// **'Take another'**
  String get takeAnother;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @sentCountTo.
  ///
  /// In en, this message translates to:
  /// **'Sent {count} to {email}.'**
  String sentCountTo(int count, String email);

  /// No description provided for @exportSub.
  ///
  /// In en, this message translates to:
  /// **'Excel, Xero, QuickBooks and other accounting apps'**
  String get exportSub;

  /// No description provided for @needsApproval.
  ///
  /// In en, this message translates to:
  /// **'Needs your approval'**
  String get needsApproval;

  /// No description provided for @pdfPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'This is a PDF. Approve it to read it, then open it from Receipts.'**
  String get pdfPreviewNote;

  /// No description provided for @peopleOwnAccount.
  ///
  /// In en, this message translates to:
  /// **'People you invite add receipts to your account only. They can\'t see your receipts, and they can\'t invite anyone else.'**
  String get peopleOwnAccount;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @historyEntered.
  ///
  /// In en, this message translates to:
  /// **'Entered'**
  String get historyEntered;

  /// No description provided for @historyApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get historyApproved;

  /// No description provided for @historyRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get historyRejected;

  /// No description provided for @historyEdited.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get historyEdited;

  /// No description provided for @historyYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get historyYou;

  /// No description provided for @historyAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatically'**
  String get historyAuto;

  /// No description provided for @secondaryNoInvite.
  ///
  /// In en, this message translates to:
  /// **'You were invited into {owner}\'s account, so you can\'t invite people. Only the account owner can.'**
  String secondaryNoInvite(String owner);

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @notYouSignOut.
  ///
  /// In en, this message translates to:
  /// **'Not {email}? Sign out'**
  String notYouSignOut(String email);

  /// No description provided for @sentForApproval.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sent to {email} for approval.} other{Sent {count} to {email} for approval.}}'**
  String sentForApproval(int count, String email);

  /// No description provided for @sentAccepted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added to {email}\'s receipts.} other{Added {count} to {email}\'s receipts.}}'**
  String sentAccepted(int count, String email);

  /// No description provided for @addToOwnerHint.
  ///
  /// In en, this message translates to:
  /// **'Sent to them. They see it as added by you.'**
  String get addToOwnerHint;

  /// No description provided for @addToMineHint.
  ///
  /// In en, this message translates to:
  /// **'Stays on this phone, in your own receipts.'**
  String get addToMineHint;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice no.'**
  String get invoiceNumber;

  /// No description provided for @discountBeforeTax.
  ///
  /// In en, this message translates to:
  /// **'Discount before tax'**
  String get discountBeforeTax;

  /// No description provided for @discountBeforeTaxHint.
  ///
  /// In en, this message translates to:
  /// **'On when tax and service charge were worked out on the discounted amount.'**
  String get discountBeforeTaxHint;

  /// No description provided for @backUp.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get backUp;

  /// No description provided for @backupSubject.
  ///
  /// In en, this message translates to:
  /// **'Receipts backup'**
  String get backupSubject;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup made. Keep the file somewhere safe, like Drive or email.'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the backup. {error}'**
  String backupFailed(String error);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'Never backed up. Uninstalling the app deletes your receipts.'**
  String get backupNever;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}. Saves receipts and images to one file.'**
  String backupLast(String date);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreSub.
  ///
  /// In en, this message translates to:
  /// **'Add receipts from a backup file. Ones already here are kept.'**
  String get restoreSub;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restored {added} receipts ({skipped} were already here).'**
  String restoreDone(int added, int skipped);

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore. {error}'**
  String restoreFailed(String error);

  /// No description provided for @backupReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up your receipts'**
  String get backupReminderTitle;

  /// No description provided for @backupReminderBody.
  ///
  /// In en, this message translates to:
  /// **'They\'re only on this phone. Without a backup, uninstalling or losing the phone deletes them.'**
  String get backupReminderBody;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @whereReceiptsLive.
  ///
  /// In en, this message translates to:
  /// **'Where your receipts are kept'**
  String get whereReceiptsLive;

  /// No description provided for @storagePhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone (free)'**
  String get storagePhone;

  /// No description provided for @storagePhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing leaves your phone. Back up to a file to move to a new phone.'**
  String get storagePhoneBody;

  /// No description provided for @storageCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud (paid)'**
  String get storageCloud;

  /// No description provided for @storageCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Receipts and images sync to every phone you sign in on. From US\$2.99 a month.'**
  String get storageCloudBody;

  /// No description provided for @storageCloudSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use Cloud.'**
  String get storageCloudSignIn;

  /// No description provided for @cloudPlans.
  ///
  /// In en, this message translates to:
  /// **'Cloud plans'**
  String get cloudPlans;

  /// No description provided for @cloudChangePlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get cloudChangePlan;

  /// No description provided for @cloudTier.
  ///
  /// In en, this message translates to:
  /// **'Cloud {gb} GB'**
  String cloudTier(int gb);

  /// No description provided for @perMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} a month'**
  String perMonth(String price);

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @upgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgrade;

  /// No description provided for @downgrade.
  ///
  /// In en, this message translates to:
  /// **'Downgrade'**
  String get downgrade;

  /// No description provided for @currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get currentPlan;

  /// No description provided for @downgradeNote.
  ///
  /// In en, this message translates to:
  /// **'A downgrade starts at your next renewal. If you\'re over 5 GB then, nothing is deleted, but new uploads pause.'**
  String get downgradeNote;

  /// No description provided for @storeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The store isn\'t available right now. Try again later.'**
  String get storeUnavailable;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @manageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get manageSubscription;

  /// No description provided for @manageSubscriptionSub.
  ///
  /// In en, this message translates to:
  /// **'Cancel or change it in the App Store or Google Play.'**
  String get manageSubscriptionSub;

  /// No description provided for @cloudUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud storage'**
  String get cloudUsageTitle;

  /// No description provided for @cloudUsage.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total} used'**
  String cloudUsage(String used, String total);

  /// No description provided for @cloudNearlyFull.
  ///
  /// In en, this message translates to:
  /// **'Your cloud storage is nearly full. Upgrade to 20 GB to keep syncing images.'**
  String get cloudNearlyFull;

  /// No description provided for @cloudFull.
  ///
  /// In en, this message translates to:
  /// **'Your cloud storage is full. New images stay on this phone until you upgrade or free up space.'**
  String get cloudFull;

  /// No description provided for @cloudPickPlan.
  ///
  /// In en, this message translates to:
  /// **'Pick a Cloud plan below first.'**
  String get cloudPickPlan;

  /// No description provided for @cloudActive.
  ///
  /// In en, this message translates to:
  /// **'Cloud is active. Syncing your receipts…'**
  String get cloudActive;

  /// No description provided for @cloudSynced.
  ///
  /// In en, this message translates to:
  /// **'Receipts synced.'**
  String get cloudSynced;

  /// No description provided for @cloudSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync. {error}'**
  String cloudSyncFailed(String error);

  /// No description provided for @purchasePending.
  ///
  /// In en, this message translates to:
  /// **'Purchase pending. Cloud turns on when the store confirms it.'**
  String get purchasePending;

  /// No description provided for @purchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase didn\'t go through. {error}'**
  String purchaseFailed(String error);

  /// No description provided for @cloudOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep receipts on this phone only?'**
  String get cloudOffTitle;

  /// No description provided for @cloudOffBody.
  ///
  /// In en, this message translates to:
  /// **'Images stored only in the cloud are downloaded to this phone first. Then the cloud copy is deleted, and other phones stop syncing. Your subscription isn\'t cancelled: do that in Manage subscription.'**
  String get cloudOffBody;

  /// No description provided for @cloudOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete cloud copy'**
  String get cloudOffConfirm;

  /// No description provided for @cloudOffDone.
  ///
  /// In en, this message translates to:
  /// **'Receipts are now kept on this phone only. Remember to back up.'**
  String get cloudOffDone;

  /// No description provided for @cloudLapsedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cloud plan has ended'**
  String get cloudLapsedTitle;

  /// No description provided for @cloudLapsedBody.
  ///
  /// In en, this message translates to:
  /// **'Syncing has stopped. Your receipts on this phone are safe. The cloud copy is deleted 30 days after the plan ends: renew, or back up to a file.'**
  String get cloudLapsedBody;

  /// No description provided for @promoCode.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCode;

  /// No description provided for @promoCodeSub.
  ///
  /// In en, this message translates to:
  /// **'Have a code for Cloud? Redeem it here.'**
  String get promoCodeSub;

  /// No description provided for @redeem.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get redeem;

  /// No description provided for @promoRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Code redeemed. Cloud is yours until {date}.'**
  String promoRedeemed(String date);

  /// No description provided for @storageCloudBodyPromo.
  ///
  /// In en, this message translates to:
  /// **'Receipts and images sync to every phone you sign in on. Available with a promo code.'**
  String get storageCloudBodyPromo;

  /// No description provided for @cloudNeedsCode.
  ///
  /// In en, this message translates to:
  /// **'Redeem a promo code below to turn on Cloud.'**
  String get cloudNeedsCode;

  /// No description provided for @cloudByInvitation.
  ///
  /// In en, this message translates to:
  /// **'Cloud isn\'t active on this account yet.'**
  String get cloudByInvitation;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
