// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get accept => 'Accept';

  @override
  String get reject => 'Reject';

  @override
  String get accepted => 'Accepted';

  @override
  String get rejected => 'Rejected';

  @override
  String get possibleDuplicate => 'Possible duplicate';

  @override
  String get email => 'Email';

  @override
  String get signIn => 'Sign in';

  @override
  String get couldntLoad => 'Couldn\'t load';

  @override
  String get unknownMerchant => 'Unknown merchant';

  @override
  String get other => 'Other';

  @override
  String get period => 'Period';

  @override
  String get thisMonth => 'This month';

  @override
  String get lastMonth => 'Last month';

  @override
  String get thisYear => 'This year';

  @override
  String get lastYear => 'Last year';

  @override
  String get custom => 'Custom';

  @override
  String get newPassword => 'New password';

  @override
  String get atLeast8 => 'At least 8 characters.';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navReceipts => 'Receipts';

  @override
  String get navSharing => 'Sharing';

  @override
  String get navSettings => 'Settings';

  @override
  String get addReceipt => 'Add receipt';

  @override
  String get brandTagline1 => 'Every receipt, ';

  @override
  String get brandTagline2 => 'counted.';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInCodeTitle => 'Sign in or create an account';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get signInPasswordIntro =>
      'Use the email and password for your account.';

  @override
  String get signInCodeIntro =>
      'We\'ll email you a 6-digit code. New here? This creates your account. You can add a password later in Settings.';

  @override
  String get resetIntro =>
      'We\'ll email you a code. Enter it with your new password.';

  @override
  String get password => 'Password';

  @override
  String get codeFromEmail => 'Code from your email';

  @override
  String get continueLabel => 'Continue';

  @override
  String get emailMeCode => 'Email me a code';

  @override
  String get setNewPassword => 'Set new password';

  @override
  String get emailMeResetCode => 'Email me a reset code';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get useEmailedCode => 'New here, or no password? Get an emailed code';

  @override
  String get sendNewCode => 'Send a new code';

  @override
  String get usePasswordInstead => 'Sign in with a password instead';

  @override
  String get continueWithoutAccount => 'Continue without an account';

  @override
  String get withoutAccountNote =>
      'Without an account, receipts stay on this phone only and you can\'t invite people. You can sign in later from Settings and keep everything.';

  @override
  String get errSendCode => 'Couldn\'t send the code. Try again.';

  @override
  String get errGeneric =>
      'Something went wrong. Check your connection and try again.';

  @override
  String get errBadLogin =>
      'That email and password don\'t match. Try again, or use Forgot password.';

  @override
  String get errBadCode =>
      'That code is wrong or has expired. Ask for a new one.';

  @override
  String get errInvalidEmail => 'Enter a valid email address.';

  @override
  String get errEnterPassword => 'Enter your password.';

  @override
  String codeSentTo(String email) {
    return 'We sent a code to $email.';
  }

  @override
  String get errEnterCode => 'Enter the code from your email.';

  @override
  String get errPasswordLength => 'Choose a password of at least 8 characters.';

  @override
  String get setUp => 'Set up';

  @override
  String get byoKeyTitle => 'Bring your own AI key';

  @override
  String get byoKeyIntro =>
      'Receipts are read by Claude, OpenAI or DeepSeek using your own API key, so you only pay for what you scan. You can change this later in Settings.';

  @override
  String get baseCurrencyNote =>
      'Totals are shown in this currency. Receipts in other currencies keep their own subtotals and are converted with hourly exchange rates.';

  @override
  String get startScanning => 'Start scanning';

  @override
  String apiKeyLabel(String provider) {
    return '$provider API key';
  }

  @override
  String get keySavedHint => 'Saved. Paste a new key to replace it.';

  @override
  String get keySavedDevice => 'Key saved on this device only.';

  @override
  String get keyStaysDevice =>
      'Your key stays on this device, in the secure keychain.';

  @override
  String get saveKey => 'Save key';

  @override
  String get removeKey => 'Remove key';

  @override
  String get model => 'Model';

  @override
  String consentTitle(String provider) {
    return 'Send receipt images to $provider to read them';
  }

  @override
  String consentBody(String provider) {
    return 'Each photo or PDF you add is sent to $provider with your key, only to extract its items and totals. Nothing is sent until you allow this.';
  }

  @override
  String get deepseekNoPdf =>
      'DeepSeek can\'t read PDFs. Use photos, or switch to Claude or OpenAI for PDFs.';

  @override
  String get baseCurrency => 'Base currency';

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'System default';

  @override
  String errReadReceipt(String error) {
    return 'Couldn\'t read that receipt. $error';
  }

  @override
  String sentTo(String email) {
    return 'Sent to $email.';
  }

  @override
  String errSend(String error) {
    return 'Couldn\'t send it. $error';
  }

  @override
  String consentDialogTitle(String provider) {
    return 'Send this receipt to $provider?';
  }

  @override
  String consentDialogBody(String provider) {
    return 'To read the items, tax and total, the image or PDF is sent to $provider using your API key. It is used only to extract this receipt. You can switch providers or turn this off in Settings.';
  }

  @override
  String get notNow => 'Not now';

  @override
  String get allow => 'Allow';

  @override
  String get addAReceipt => 'Add a receipt';

  @override
  String get addTo => 'Add to';

  @override
  String get myReceipts => 'My receipts';

  @override
  String ownersReceipts(String email) {
    return '$email\'s receipts';
  }

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get choosePhoto => 'Choose a photo or screenshot';

  @override
  String get importFile => 'Import a PDF or file';

  @override
  String get readingReceipt => 'Reading the receipt…';

  @override
  String get export => 'Export';

  @override
  String get spent => 'Spent';

  @override
  String receiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts',
      one: '1 receipt',
    );
    return '$_temp0';
  }

  @override
  String get taxPaid => 'Tax paid';

  @override
  String pctOfSpend(String pct) {
    return '$pct% of spend';
  }

  @override
  String get noRate => 'No rate';

  @override
  String noRateBody(String currencies, String base) {
    return 'No exchange rate yet for $currencies. Those receipts are left out of the $base total.';
  }

  @override
  String get noReceiptsMonth => 'No receipts this month';

  @override
  String get noReceiptsMonthBody =>
      'Tap Add receipt to scan one. Items, tax and the total are read for you.';

  @override
  String get byCategory => 'By category';

  @override
  String last6Months(String base) {
    return 'Last 6 months · $base';
  }

  @override
  String get topMerchants => 'Top merchants';

  @override
  String get ratesNotLoadedPull =>
      'Exchange rates not loaded yet. Pull down to refresh.';

  @override
  String ratesAttributionUpdated(String time) {
    return 'Rates by Exchange Rate API (exchangerate-api.com). Updated $time.';
  }

  @override
  String get byCurrency => 'By currency';

  @override
  String currencyRowSub(String receipts, String tax) {
    return '$receipts · tax $tax';
  }

  @override
  String totalIn(String currency) {
    return 'Total in $currency';
  }

  @override
  String get searchMerchants => 'Search merchants';

  @override
  String get needsCheck => 'Needs a check';

  @override
  String get nothingHere => 'Nothing here yet';

  @override
  String get nothingHereBody => 'Scanned receipts show up here, newest first.';

  @override
  String get check => 'Check';

  @override
  String get receipt => 'Receipt';

  @override
  String get receiptNotFound => 'Receipt not found';

  @override
  String get maybeDeleted => 'It may have been deleted.';

  @override
  String get deleteReceiptTitle => 'Delete this receipt?';

  @override
  String get deleteReceiptBody =>
      'The receipt and its image are removed from this phone.';

  @override
  String get keep => 'Keep';

  @override
  String get duplicateBody =>
      'Another receipt has the same merchant, date and total.';

  @override
  String get viewOther => 'View the other one';

  @override
  String get notDuplicate => 'Not a duplicate';

  @override
  String get checkDetails => 'Check these details';

  @override
  String get looksRight => 'Looks right';

  @override
  String get details => 'Details';

  @override
  String get merchant => 'Merchant';

  @override
  String get date => 'Date';

  @override
  String get category => 'Category';

  @override
  String get currency => 'Currency';

  @override
  String get currencyPrompt => 'Currency (ISO code, e.g. USD)';

  @override
  String get payment => 'Payment';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get addedBy => 'Added by';

  @override
  String itemsCount(int count) {
    return 'Items · $count';
  }

  @override
  String get add => 'Add';

  @override
  String get noItems => 'No items were read.';

  @override
  String get totals => 'Totals';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get taxTotal => 'Tax total';

  @override
  String get tip => 'Tip';

  @override
  String get discount => 'Discount';

  @override
  String get total => 'Total';

  @override
  String readBy(String model) {
    return 'Read by $model';
  }

  @override
  String get addItem => 'Add item';

  @override
  String get editItem => 'Edit item';

  @override
  String get item => 'Item';

  @override
  String get qty => 'Qty';

  @override
  String amountIn(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String addedByBodyAccepted(String email) {
    return 'Added by $email. It counts towards your totals.';
  }

  @override
  String addedByBodyRejected(String email) {
    return 'Added by $email. It is left out of your totals.';
  }

  @override
  String get signInToRestore => 'Sign in to restore archived images.';

  @override
  String get errRestoreImage => 'Couldn\'t restore the image. Try again.';

  @override
  String get archivedLabel => 'ARCHIVED';

  @override
  String get tapToRestore => 'Tap to restore';

  @override
  String get signInToShare => 'Sign in to share';

  @override
  String get signInToShareBody =>
      'Inviting people to add receipts needs an account. Your receipts on this phone stay as they are.';

  @override
  String get tabReview => 'Review';

  @override
  String get tabPeople => 'People';

  @override
  String get tabSharedWithMe => 'Shared with me';

  @override
  String readNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Read $count new receipts.',
      one: 'Read 1 new receipt.',
    );
    return '$_temp0';
  }

  @override
  String get noSharedYet => 'No shared receipts yet';

  @override
  String get noSharedYetBody =>
      'When people you invite add receipts, they appear here. Accepted ones are read with your API key and added to your totals.';

  @override
  String get pullToFetch => 'Pull down to fetch new receipts.';

  @override
  String get waitingToRead => 'Waiting to read';

  @override
  String get inviteSomeone => 'Invite someone';

  @override
  String get inviteBody =>
      'They\'ll get an email with a link to the app. Once they sign in with this address, they can add receipts to your account.';

  @override
  String get sendInvite => 'Send invite';

  @override
  String inviteSent(String email) {
    return 'Invite sent to $email.';
  }

  @override
  String errInvite(String error) {
    return 'Couldn\'t send the invite. $error';
  }

  @override
  String get peopleIntro =>
      'Choose whether each person\'s receipts are accepted automatically. You can still change any single receipt later.';

  @override
  String peopleCount(int count) {
    return 'People · $count';
  }

  @override
  String get joined => 'Joined';

  @override
  String get invited => 'Invited';

  @override
  String get removeAccess => 'Remove access';

  @override
  String get autoAccept => 'Accept their receipts automatically';

  @override
  String get autoAcceptOn => 'New receipts count towards your totals.';

  @override
  String get autoAcceptOff =>
      'Each new receipt waits for your approval. We\'ll email you when one arrives.';

  @override
  String get noInvites => 'No invites yet';

  @override
  String get noInvitesBody =>
      'When someone invites you to add receipts, their account shows up here. Use Add receipt and pick it under \"Add to\".';

  @override
  String get canAddFor => 'You can add receipts for';

  @override
  String get sentByYou => 'Sent by you';

  @override
  String get exportIntro =>
      'An Excel file with sheets for receipts, items, monthly totals per currency, and categories.';

  @override
  String get send => 'Send';

  @override
  String get exportAndShare => 'Export and share';

  @override
  String get exportShareNote =>
      'Opens the share sheet. Pick any mail app (Gmail, Proton, Zoho, Mail), Google Drive, Files, or a chat app.';

  @override
  String get receiptReading => 'Receipt reading';

  @override
  String get money => 'Money';

  @override
  String get ratesNotLoaded => 'Exchange rates not loaded yet.';

  @override
  String ratesUpdatedAt(String time) {
    return 'Exchange rates updated $time. Checked every hour.';
  }

  @override
  String get ratesUpdated => 'Exchange rates updated.';

  @override
  String get errRates => 'Couldn\'t reach the rates service.';

  @override
  String get refresh => 'Refresh';

  @override
  String get data => 'Data';

  @override
  String get categories => 'Categories';

  @override
  String get exportToExcel => 'Export';

  @override
  String get cloudArchive => 'Cloud archive';

  @override
  String get cloudArchiveSub => 'Move old receipt images off your phone';

  @override
  String get account => 'Account';

  @override
  String get localModeNote =>
      'Using the app without an account. Sign in to invite people; your receipts on this phone are kept.';

  @override
  String get signedIn => 'Signed in';

  @override
  String get setChangePassword => 'Set or change password';

  @override
  String get setChangePasswordSub =>
      'Sign in with email and password next time.';

  @override
  String get signOut => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountSub =>
      'Removes your account, shared data and everything on this phone.';

  @override
  String get setPassword => 'Set a password';

  @override
  String get typeAgain => 'Type it again';

  @override
  String get errMin8 => 'Use at least 8 characters.';

  @override
  String get errMismatch => 'Those don\'t match.';

  @override
  String get passwordSaved => 'Password saved.';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This deletes your account, your invites, receipts shared with you, archived images, and every receipt on this phone. It cannot be undone. Export first if you want a copy.';

  @override
  String get deleteEverything => 'Delete everything';

  @override
  String get newCategory => 'New category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get name => 'Name';

  @override
  String archiveConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Archive $count images?',
      one: 'Archive 1 image?',
    );
    return '$_temp0';
  }

  @override
  String get archiveConfirmBody =>
      'Each image is uploaded to your private cloud archive, then removed from this phone once it is safely stored. Receipt details and totals stay on the phone. You can restore images any time.';

  @override
  String get archive => 'Archive';

  @override
  String archivedNofM(int n, int m) {
    return 'Archived $n of $m images.';
  }

  @override
  String restoredN(int n) {
    return 'Restored $n images to this phone.';
  }

  @override
  String get archiveHeadline => 'Free up space on your phone';

  @override
  String get archiveIntro =>
      'Move receipt images for a period to private cloud storage. Totals and items stay on the phone; images come back when you need them.';

  @override
  String get signInForArchive => 'Sign in to use the archive';

  @override
  String get active => 'Active';

  @override
  String get paidFeature => 'Paid feature';

  @override
  String get archiveActive => 'Your archive is active.';

  @override
  String get archiveInactive =>
      'Archiving isn\'t active on this account yet. You can still restore anything you archived before.';

  @override
  String get last3Months => 'Last 3 months';

  @override
  String get olderThanYear => 'Older than a year';

  @override
  String get onThisPhone => 'On this phone';

  @override
  String imagesSize(int count, String size) {
    return '$count images · $size';
  }

  @override
  String get archiveAndRemove => 'Archive and remove from phone';

  @override
  String get inTheArchive => 'In the archive';

  @override
  String imagesNotOnPhone(int count) {
    return '$count images not on this phone';
  }

  @override
  String get restoreToPhone => 'Restore to phone';

  @override
  String get starting => 'Starting…';

  @override
  String nOfM(int n, int m) {
    return '$n of $m';
  }

  @override
  String get formatLabel => 'Format';

  @override
  String get includeImages => 'Include receipt images (ZIP)';

  @override
  String get includeImagesSub =>
      'Each image is named after its reference in the file, like R-1A2B3C4D.';

  @override
  String get accountMapping => 'Account mapping';

  @override
  String accountMappingSub(String tool) {
    return 'Match categories to accounts in $tool.';
  }

  @override
  String formatNoteBank(String currency, String tool) {
    return 'A bank statement CSV in $currency. Categorise each line in $tool after importing.';
  }

  @override
  String get formatNoteXero =>
      'A bills CSV for Xero (Bills to pay > Import). One bill per receipt, in its own currency.';

  @override
  String get formatNoteZoho =>
      'An expenses CSV for Zoho Books (Expenses > Import). Check the columns on the Map Fields step.';

  @override
  String formatNoteHolded(String currency) {
    return 'A journal workbook for Holded (Import > Libro diario), in $currency. Two lines per receipt.';
  }

  @override
  String get formatNoteAlegra =>
      'A purchases CSV for Alegra. Alegra has no published template for importing expenses, so check the columns before you import.';

  @override
  String skippedNoRate(int count) {
    return '$count receipts had no exchange rate and were left out.';
  }

  @override
  String missingImages(int count) {
    return '$count images aren\'t on this phone and were left out of the ZIP.';
  }

  @override
  String get accountHint => 'Account code or name';

  @override
  String get accountHintHolded =>
      'Number then name, e.g. 62900000 Otros servicios';

  @override
  String get paymentAccount => 'Paid from account';

  @override
  String get taxType => 'Tax type';

  @override
  String get dateFormatLabel => 'Date format';

  @override
  String keySavedMasked(String key) {
    return 'Saved key: $key';
  }

  @override
  String get keyWorks => 'Key works.';

  @override
  String keyRejected(String provider) {
    return '$provider rejected this key. Check it and paste it again.';
  }

  @override
  String get keyUnchecked => 'Key saved. Couldn\'t check it right now.';

  @override
  String get testKey => 'Test key';

  @override
  String get choosePhotos => 'Choose photos or screenshots';

  @override
  String get importFiles => 'Import PDFs or files';

  @override
  String readingNofM(int n, int m) {
    return 'Reading $n of $m…';
  }

  @override
  String readCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Read $count receipts.',
      one: 'Read 1 receipt.',
    );
    return '$_temp0';
  }

  @override
  String needCheckCount(int count) {
    return '$count need a check.';
  }

  @override
  String failedCount(int count) {
    return '$count couldn\'t be read.';
  }

  @override
  String get takeAnotherTitle => 'Take another photo?';

  @override
  String get takeAnotherBody =>
      'Add the next receipt, or tap Done to start reading.';

  @override
  String get takeAnother => 'Take another';

  @override
  String get done => 'Done';

  @override
  String sentCountTo(int count, String email) {
    return 'Sent $count to $email.';
  }

  @override
  String get exportSub => 'Excel, Xero, QuickBooks and other accounting apps';

  @override
  String get needsApproval => 'Needs your approval';

  @override
  String get pdfPreviewNote =>
      'This is a PDF. Approve it to read it, then open it from Receipts.';

  @override
  String get peopleOwnAccount =>
      'People you invite add receipts to your account only. They can\'t see your receipts, and they can\'t invite anyone else.';

  @override
  String get history => 'History';

  @override
  String get historyEntered => 'Entered';

  @override
  String get historyApproved => 'Approved';

  @override
  String get historyRejected => 'Rejected';

  @override
  String get historyEdited => 'Last edited';

  @override
  String get historyYou => 'you';

  @override
  String get historyAuto => 'Automatically';

  @override
  String secondaryNoInvite(String owner) {
    return 'You were invited into $owner\'s account, so you can\'t invite people. Only the account owner can.';
  }

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String notYouSignOut(String email) {
    return 'Not $email? Sign out';
  }

  @override
  String sentForApproval(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sent $count to $email for approval.',
      one: 'Sent to $email for approval.',
    );
    return '$_temp0';
  }

  @override
  String sentAccepted(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count to $email\'s receipts.',
      one: 'Added to $email\'s receipts.',
    );
    return '$_temp0';
  }

  @override
  String get addToOwnerHint => 'Sent to them. They see it as added by you.';

  @override
  String get addToMineHint => 'Stays on this phone, in your own receipts.';

  @override
  String get invoiceNumber => 'Invoice no.';

  @override
  String get discountBeforeTax => 'Discount before tax';

  @override
  String get discountBeforeTaxHint =>
      'On when tax and service charge were worked out on the discounted amount.';

  @override
  String get backUp => 'Back up';

  @override
  String get backupSubject => 'Receipts backup';

  @override
  String get backupSaved =>
      'Backup made. Keep the file somewhere safe, like Drive or email.';

  @override
  String backupFailed(String error) {
    return 'Couldn\'t make the backup. $error';
  }

  @override
  String get backupNever =>
      'Never backed up. Uninstalling the app deletes your receipts.';

  @override
  String backupLast(String date) {
    return 'Last backup: $date. Saves receipts and images to one file.';
  }

  @override
  String get restore => 'Restore';

  @override
  String get restoreSub =>
      'Add receipts from a backup file. Ones already here are kept.';

  @override
  String restoreDone(int added, int skipped) {
    return 'Restored $added receipts ($skipped were already here).';
  }

  @override
  String restoreFailed(String error) {
    return 'Couldn\'t restore. $error';
  }

  @override
  String get backupReminderTitle => 'Back up your receipts';

  @override
  String get backupReminderBody =>
      'They\'re only on this phone. Without a backup, uninstalling or losing the phone deletes them.';

  @override
  String get storage => 'Storage';

  @override
  String get whereReceiptsLive => 'Where your receipts are kept';

  @override
  String get storagePhone => 'On this phone (free)';

  @override
  String get storagePhoneBody =>
      'Nothing leaves your phone. Back up to a file to move to a new phone.';

  @override
  String get storageCloud => 'Cloud (paid)';

  @override
  String get storageCloudBody =>
      'Receipts and images sync to every phone you sign in on. From US\$2.99 a month.';

  @override
  String get storageCloudSignIn => 'Sign in to use Cloud.';

  @override
  String get cloudPlans => 'Cloud plans';

  @override
  String get cloudChangePlan => 'Your plan';

  @override
  String cloudTier(int gb) {
    return 'Cloud $gb GB';
  }

  @override
  String perMonth(String price) {
    return '$price a month';
  }

  @override
  String get subscribe => 'Subscribe';

  @override
  String get upgrade => 'Upgrade';

  @override
  String get downgrade => 'Downgrade';

  @override
  String get currentPlan => 'Current';

  @override
  String get downgradeNote =>
      'A downgrade starts at your next renewal. If you\'re over 5 GB then, nothing is deleted, but new uploads pause.';

  @override
  String get storeUnavailable =>
      'The store isn\'t available right now. Try again later.';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get manageSubscription => 'Manage subscription';

  @override
  String get manageSubscriptionSub =>
      'Cancel or change it in the App Store or Google Play.';

  @override
  String get cloudUsageTitle => 'Cloud storage';

  @override
  String cloudUsage(String used, String total) {
    return '$used of $total used';
  }

  @override
  String get cloudNearlyFull =>
      'Your cloud storage is nearly full. Upgrade to 20 GB to keep syncing images.';

  @override
  String get cloudFull =>
      'Your cloud storage is full. New images stay on this phone until you upgrade or free up space.';

  @override
  String get cloudPickPlan => 'Pick a Cloud plan below first.';

  @override
  String get cloudActive => 'Cloud is active. Syncing your receipts…';

  @override
  String get cloudSynced => 'Receipts synced.';

  @override
  String cloudSyncFailed(String error) {
    return 'Couldn\'t sync. $error';
  }

  @override
  String get purchasePending =>
      'Purchase pending. Cloud turns on when the store confirms it.';

  @override
  String purchaseFailed(String error) {
    return 'Purchase didn\'t go through. $error';
  }

  @override
  String get cloudOffTitle => 'Keep receipts on this phone only?';

  @override
  String get cloudOffBody =>
      'Images stored only in the cloud are downloaded to this phone first. Then the cloud copy is deleted, and other phones stop syncing. Your subscription isn\'t cancelled: do that in Manage subscription.';

  @override
  String get cloudOffConfirm => 'Delete cloud copy';

  @override
  String get cloudOffDone =>
      'Receipts are now kept on this phone only. Remember to back up.';

  @override
  String get cloudLapsedTitle => 'Your Cloud plan has ended';

  @override
  String get cloudLapsedBody =>
      'Syncing has stopped. Your receipts on this phone are safe. The cloud copy is deleted 30 days after the plan ends: renew, or back up to a file.';

  @override
  String get promoCode => 'Promo code';

  @override
  String get promoCodeSub => 'Have a code for Cloud? Redeem it here.';

  @override
  String get redeem => 'Redeem';

  @override
  String promoRedeemed(String date) {
    return 'Code redeemed. Cloud is yours until $date.';
  }

  @override
  String get storageCloudBodyPromo =>
      'Receipts and images sync to every phone you sign in on. Available with a promo code.';

  @override
  String get cloudNeedsCode => 'Redeem a promo code below to turn on Cloud.';

  @override
  String get cloudByInvitation => 'Cloud isn\'t active on this account yet.';
}
