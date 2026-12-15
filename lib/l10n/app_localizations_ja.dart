// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get accept => '承認';

  @override
  String get reject => '却下';

  @override
  String get accepted => '承認済み';

  @override
  String get rejected => '却下済み';

  @override
  String get possibleDuplicate => '重複の可能性';

  @override
  String get email => 'メールアドレス';

  @override
  String get signIn => 'ログイン';

  @override
  String get couldntLoad => '読み込めませんでした';

  @override
  String get unknownMerchant => '不明な店舗';

  @override
  String get other => 'その他';

  @override
  String get period => '期間';

  @override
  String get thisMonth => '今月';

  @override
  String get lastMonth => '先月';

  @override
  String get thisYear => '今年';

  @override
  String get lastYear => '昨年';

  @override
  String get custom => 'カスタム';

  @override
  String get newPassword => '新しいパスワード';

  @override
  String get atLeast8 => '8文字以上。';

  @override
  String dateRange(String from, String to) {
    return '$from～$to';
  }

  @override
  String get navDashboard => 'ダッシュボード';

  @override
  String get navReceipts => 'レシート';

  @override
  String get navSharing => '共有';

  @override
  String get navSettings => '設定';

  @override
  String get addReceipt => 'レシートを追加';

  @override
  String get brandTagline1 => 'すべてのレシートを、';

  @override
  String get brandTagline2 => '記録。';

  @override
  String get signInTitle => 'ログイン';

  @override
  String get signInCodeTitle => 'ログインまたはアカウント作成';

  @override
  String get resetTitle => 'パスワードの再設定';

  @override
  String get signInPasswordIntro => 'アカウントのメールアドレスとパスワードを入力してください。';

  @override
  String get signInCodeIntro =>
      '6桁のコードをメールでお送りします。初めての方はこれでアカウントが作成されます。パスワードは後から設定で追加できます。';

  @override
  String get resetIntro => 'コードをメールでお送りします。新しいパスワードと一緒に入力してください。';

  @override
  String get password => 'パスワード';

  @override
  String get codeFromEmail => 'メールに届いたコード';

  @override
  String get continueLabel => '続ける';

  @override
  String get emailMeCode => 'コードを送信';

  @override
  String get setNewPassword => '新しいパスワードを設定';

  @override
  String get emailMeResetCode => '再設定コードを送信';

  @override
  String get forgotPassword => 'パスワードをお忘れですか？';

  @override
  String get useEmailedCode => '初めての方・パスワード未設定の方はコードでログイン';

  @override
  String get sendNewCode => '新しいコードを送信';

  @override
  String get usePasswordInstead => 'パスワードでログイン';

  @override
  String get continueWithoutAccount => 'アカウントなしで続ける';

  @override
  String get withoutAccountNote =>
      'アカウントなしでは、レシートはこの端末にのみ保存され、招待はできません。後から設定でログインしても、データはすべて残ります。';

  @override
  String get errSendCode => 'コードを送信できませんでした。もう一度お試しください。';

  @override
  String get errGeneric => '問題が発生しました。接続を確認してもう一度お試しください。';

  @override
  String get errBadLogin => 'メールアドレスとパスワードが一致しません。もう一度入力するか、パスワードの再設定をご利用ください。';

  @override
  String get errBadCode => 'コードが間違っているか期限切れです。新しいコードを取得してください。';

  @override
  String get errInvalidEmail => '有効なメールアドレスを入力してください。';

  @override
  String get errEnterPassword => 'パスワードを入力してください。';

  @override
  String codeSentTo(String email) {
    return '$email にコードを送信しました。';
  }

  @override
  String get errEnterCode => 'メールに届いたコードを入力してください。';

  @override
  String get errPasswordLength => '8文字以上のパスワードを設定してください。';

  @override
  String get setUp => 'セットアップ';

  @override
  String get byoKeyTitle => 'ご自身のAIキーを使用';

  @override
  String get byoKeyIntro =>
      'レシートはご自身のAPIキーを使ってClaude、OpenAI、DeepSeekが読み取るため、スキャンした分だけの支払いです。後から設定で変更できます。';

  @override
  String get baseCurrencyNote =>
      '合計はこの通貨で表示されます。他の通貨のレシートは通貨ごとの小計を保ち、1時間ごとの為替レートで換算されます。';

  @override
  String get startScanning => 'スキャンを始める';

  @override
  String apiKeyLabel(String provider) {
    return '$provider APIキー';
  }

  @override
  String get keySavedHint => '保存済み。新しいキーを貼り付けると置き換わります。';

  @override
  String get keySavedDevice => 'キーはこの端末にのみ保存されています。';

  @override
  String get keyStaysDevice => 'キーはこの端末の安全なキーチェーンに保存されます。';

  @override
  String get saveKey => 'キーを保存';

  @override
  String get removeKey => 'キーを削除';

  @override
  String get model => 'モデル';

  @override
  String consentTitle(String provider) {
    return 'レシート画像を$providerに送信して読み取る';
  }

  @override
  String consentBody(String provider) {
    return '追加した写真やPDFは、品目と合計を読み取る目的でのみ、あなたのキーで$providerに送信されます。許可するまで何も送信されません。';
  }

  @override
  String get deepseekNoPdf =>
      'DeepSeekはPDFを読み取れません。写真を使うか、PDFにはClaudeかOpenAIをお使いください。';

  @override
  String get baseCurrency => '基準通貨';

  @override
  String get language => '言語';

  @override
  String get systemLanguage => 'システム設定';

  @override
  String errReadReceipt(String error) {
    return 'レシートを読み取れませんでした。$error';
  }

  @override
  String sentTo(String email) {
    return '$email に送信しました。';
  }

  @override
  String errSend(String error) {
    return '送信できませんでした。$error';
  }

  @override
  String consentDialogTitle(String provider) {
    return 'このレシートを$providerに送信しますか？';
  }

  @override
  String consentDialogBody(String provider) {
    return '品目・税・合計を読み取るため、画像またはPDFをあなたのAPIキーで$providerに送信します。このレシートの読み取りにのみ使われます。設定でプロバイダの変更やオフができます。';
  }

  @override
  String get notNow => '今はしない';

  @override
  String get allow => '許可';

  @override
  String get addAReceipt => 'レシートを追加';

  @override
  String get addTo => '追加先';

  @override
  String get myReceipts => '自分のレシート';

  @override
  String ownersReceipts(String email) {
    return '$email のレシート';
  }

  @override
  String get takePhoto => '写真を撮る';

  @override
  String get choosePhoto => '写真・スクリーンショットを選ぶ';

  @override
  String get importFile => 'PDF・ファイルを読み込む';

  @override
  String get readingReceipt => 'レシートを読み取り中…';

  @override
  String get export => '書き出し';

  @override
  String get spent => '支出';

  @override
  String receiptCount(int count) {
    return '$count件のレシート';
  }

  @override
  String get taxPaid => '支払った税';

  @override
  String pctOfSpend(String pct) {
    return '支出の$pct%';
  }

  @override
  String get noRate => 'レートなし';

  @override
  String noRateBody(String currencies, String base) {
    return '$currencies の為替レートがまだありません。これらのレシートは$baseの合計に含まれていません。';
  }

  @override
  String get noReceiptsMonth => '今月のレシートはありません';

  @override
  String get noReceiptsMonthBody =>
      '「レシートを追加」をタップしてスキャンしましょう。品目・税・合計は自動で読み取られます。';

  @override
  String get byCategory => 'カテゴリ別';

  @override
  String last6Months(String base) {
    return '過去6か月 · $base';
  }

  @override
  String get topMerchants => 'よく使う店舗';

  @override
  String get ratesNotLoadedPull => '為替レートがまだ読み込まれていません。下に引いて更新してください。';

  @override
  String ratesAttributionUpdated(String time) {
    return 'レート提供: Exchange Rate API (exchangerate-api.com)。更新: $time';
  }

  @override
  String get byCurrency => '通貨別';

  @override
  String currencyRowSub(String receipts, String tax) {
    return '$receipts · 税 $tax';
  }

  @override
  String totalIn(String currency) {
    return '$currencyでの合計';
  }

  @override
  String get searchMerchants => '店舗を検索';

  @override
  String get needsCheck => '要確認';

  @override
  String get nothingHere => 'まだ何もありません';

  @override
  String get nothingHereBody => 'スキャンしたレシートが新しい順にここに表示されます。';

  @override
  String get check => '確認';

  @override
  String get receipt => 'レシート';

  @override
  String get receiptNotFound => 'レシートが見つかりません';

  @override
  String get maybeDeleted => '削除された可能性があります。';

  @override
  String get deleteReceiptTitle => 'このレシートを削除しますか？';

  @override
  String get deleteReceiptBody => 'レシートと画像がこの端末から削除されます。';

  @override
  String get keep => '残す';

  @override
  String get duplicateBody => '店舗・日付・合計が同じ別のレシートがあります。';

  @override
  String get viewOther => 'もう一方を見る';

  @override
  String get notDuplicate => '重複ではない';

  @override
  String get checkDetails => '内容を確認してください';

  @override
  String get looksRight => '問題なし';

  @override
  String get details => '詳細';

  @override
  String get merchant => '店舗';

  @override
  String get date => '日付';

  @override
  String get category => 'カテゴリ';

  @override
  String get currency => '通貨';

  @override
  String get currencyPrompt => '通貨（ISOコード、例: JPY）';

  @override
  String get payment => '支払い';

  @override
  String get paymentMethod => '支払い方法';

  @override
  String get addedBy => '追加した人';

  @override
  String itemsCount(int count) {
    return '品目 · $count';
  }

  @override
  String get add => '追加';

  @override
  String get noItems => '品目を読み取れませんでした。';

  @override
  String get totals => '合計';

  @override
  String get subtotal => '小計';

  @override
  String get taxTotal => '税合計';

  @override
  String get tip => 'チップ';

  @override
  String get discount => '割引';

  @override
  String get total => '合計';

  @override
  String readBy(String model) {
    return '$model で読み取り';
  }

  @override
  String get addItem => '品目を追加';

  @override
  String get editItem => '品目を編集';

  @override
  String get item => '品目';

  @override
  String get qty => '数量';

  @override
  String amountIn(String currency) {
    return '金額（$currency）';
  }

  @override
  String addedByBodyAccepted(String email) {
    return '$email が追加しました。合計に含まれます。';
  }

  @override
  String addedByBodyRejected(String email) {
    return '$email が追加しました。合計には含まれません。';
  }

  @override
  String get signInToRestore => 'アーカイブした画像を復元するにはログインしてください。';

  @override
  String get errRestoreImage => '画像を復元できませんでした。もう一度お試しください。';

  @override
  String get archivedLabel => 'アーカイブ済み';

  @override
  String get tapToRestore => 'タップで復元';

  @override
  String get signInToShare => '共有するにはログイン';

  @override
  String get signInToShareBody =>
      'レシートの追加に人を招待するにはアカウントが必要です。この端末のレシートはそのまま残ります。';

  @override
  String get tabReview => '確認';

  @override
  String get tabPeople => 'メンバー';

  @override
  String get tabSharedWithMe => '共有されたもの';

  @override
  String readNew(int count) {
    return '新しいレシートを$count件読み取りました。';
  }

  @override
  String get noSharedYet => '共有されたレシートはまだありません';

  @override
  String get noSharedYetBody =>
      '招待した人が追加したレシートがここに表示されます。承認したものはあなたのAPIキーで読み取られ、合計に加算されます。';

  @override
  String get pullToFetch => '下に引いて新しいレシートを取得します。';

  @override
  String get waitingToRead => '読み取り待ち';

  @override
  String get inviteSomeone => '招待する';

  @override
  String get inviteBody =>
      'アプリへのリンク付きメールが届きます。このアドレスでログインすると、あなたのアカウントにレシートを追加できます。';

  @override
  String get sendInvite => '招待を送信';

  @override
  String inviteSent(String email) {
    return '$email に招待を送りました。';
  }

  @override
  String errInvite(String error) {
    return '招待を送信できませんでした。$error';
  }

  @override
  String get peopleIntro => 'メンバーごとにレシートを自動承認するかを選べます。個々のレシートは後から変更できます。';

  @override
  String peopleCount(int count) {
    return 'メンバー · $count';
  }

  @override
  String get joined => '参加済み';

  @override
  String get invited => '招待中';

  @override
  String get removeAccess => 'アクセスを解除';

  @override
  String get autoAccept => 'レシートを自動承認';

  @override
  String get autoAcceptOn => '新しいレシートは合計に含まれます。';

  @override
  String get autoAcceptOff => '新しいレシートはあなたの承認待ちになります。届いたらメールでお知らせします。';

  @override
  String get noInvites => '招待はまだありません';

  @override
  String get noInvitesBody =>
      'レシートの追加に招待されると、相手のアカウントがここに表示されます。「レシートを追加」で「追加先」から選んでください。';

  @override
  String get canAddFor => 'レシートを追加できる相手';

  @override
  String get sentByYou => 'あなたが送信';

  @override
  String get exportIntro => 'レシート、品目、通貨別の月次合計、カテゴリのシートを含むExcelファイルです。';

  @override
  String get send => '送信';

  @override
  String get exportAndShare => '書き出して共有';

  @override
  String get exportShareNote =>
      '共有メニューが開きます。メールアプリ（Gmail、Proton、Zoho、メール）、Googleドライブ、ファイル、チャットアプリを選べます。';

  @override
  String get receiptReading => 'レシートの読み取り';

  @override
  String get money => 'お金';

  @override
  String get ratesNotLoaded => '為替レートがまだ読み込まれていません。';

  @override
  String ratesUpdatedAt(String time) {
    return '為替レート更新: $time。1時間ごとに確認します。';
  }

  @override
  String get ratesUpdated => '為替レートを更新しました。';

  @override
  String get errRates => '為替レートのサービスに接続できませんでした。';

  @override
  String get refresh => '更新';

  @override
  String get data => 'データ';

  @override
  String get categories => 'カテゴリ';

  @override
  String get exportToExcel => '書き出し';

  @override
  String get cloudArchive => 'クラウドアーカイブ';

  @override
  String get cloudArchiveSub => '古いレシート画像を端末から移動';

  @override
  String get account => 'アカウント';

  @override
  String get localModeNote => 'アカウントなしで使用中です。ログインすると招待ができます。この端末のレシートは残ります。';

  @override
  String get signedIn => 'ログイン中';

  @override
  String get setChangePassword => 'パスワードの設定・変更';

  @override
  String get setChangePasswordSub => '次回からメールアドレスとパスワードでログインできます。';

  @override
  String get signOut => 'ログアウト';

  @override
  String get deleteAccount => 'アカウントを削除';

  @override
  String get deleteAccountSub => 'アカウント、共有データ、この端末のすべてを削除します。';

  @override
  String get setPassword => 'パスワードを設定';

  @override
  String get typeAgain => 'もう一度入力';

  @override
  String get errMin8 => '8文字以上にしてください。';

  @override
  String get errMismatch => '一致しません。';

  @override
  String get passwordSaved => 'パスワードを保存しました。';

  @override
  String get deleteAccountTitle => 'アカウントを削除しますか？';

  @override
  String get deleteAccountBody =>
      'アカウント、招待、共有されたレシート、アーカイブ画像、この端末のすべてのレシートが削除されます。元に戻せません。必要なら先に書き出してください。';

  @override
  String get deleteEverything => 'すべて削除';

  @override
  String get newCategory => '新しいカテゴリ';

  @override
  String get editCategory => 'カテゴリを編集';

  @override
  String get name => '名前';

  @override
  String archiveConfirmTitle(int count) {
    return '$count枚の画像をアーカイブしますか？';
  }

  @override
  String get archiveConfirmBody =>
      '各画像はあなた専用のクラウドアーカイブにアップロードされ、保存を確認してから端末から削除されます。レシートの内容と合計は端末に残ります。画像はいつでも復元できます。';

  @override
  String get archive => 'アーカイブ';

  @override
  String archivedNofM(int n, int m) {
    return '$m枚中$n枚をアーカイブしました。';
  }

  @override
  String restoredN(int n) {
    return '$n枚の画像をこの端末に復元しました。';
  }

  @override
  String get archiveHeadline => '端末の空き容量を増やす';

  @override
  String get archiveIntro =>
      '期間を選んでレシート画像を専用クラウドに移動します。合計と品目は端末に残り、必要なときに画像を戻せます。';

  @override
  String get signInForArchive => 'アーカイブを使うにはログイン';

  @override
  String get active => '有効';

  @override
  String get paidFeature => '有料機能';

  @override
  String get archiveActive => 'アーカイブは有効です。';

  @override
  String get archiveInactive =>
      'このアカウントではまだアーカイブが有効ではありません。以前アーカイブしたものは復元できます。';

  @override
  String get last3Months => '過去3か月';

  @override
  String get olderThanYear => '1年以上前';

  @override
  String get onThisPhone => 'この端末';

  @override
  String imagesSize(int count, String size) {
    return '$count枚 · $size';
  }

  @override
  String get archiveAndRemove => 'アーカイブして端末から削除';

  @override
  String get inTheArchive => 'アーカイブ内';

  @override
  String imagesNotOnPhone(int count) {
    return 'この端末にない画像 $count枚';
  }

  @override
  String get restoreToPhone => '端末に復元';

  @override
  String get starting => '開始しています…';

  @override
  String nOfM(int n, int m) {
    return '$n / $m';
  }

  @override
  String get formatLabel => '形式';

  @override
  String get includeImages => 'レシート画像を含める（ZIP）';

  @override
  String get includeImagesSub => '各画像にはファイル内の参照番号（例: R-1A2B3C4D）が名前として付きます。';

  @override
  String get accountMapping => '勘定科目の対応';

  @override
  String accountMappingSub(String tool) {
    return 'カテゴリを $tool の勘定科目に対応させます。';
  }

  @override
  String formatNoteBank(String currency, String tool) {
    return '$currency 建ての銀行明細 CSV です。インポート後に $tool で各行を分類してください。';
  }

  @override
  String get formatNoteXero =>
      'Xero 用の請求書 CSV（Bills to pay > Import）。レシートごとに1件、元の通貨のまま出力します。';

  @override
  String get formatNoteZoho =>
      'Zoho Books 用の経費 CSV（経費 > インポート）。項目の対応付けの画面で列を確認してください。';

  @override
  String formatNoteHolded(String currency) {
    return 'Holded 用の仕訳帳 Excel（インポート > Libro diario）、$currency 建て。レシートごとに2行です。';
  }

  @override
  String get formatNoteAlegra =>
      'Alegra 用の仕入 CSV です。Alegra は経費インポートのテンプレートを公開していないため、インポート前に列を確認してください。';

  @override
  String skippedNoRate(int count) {
    return '為替レートがない $count 件のレシートを除外しました。';
  }

  @override
  String missingImages(int count) {
    return '$count 枚の画像はこの端末にないため、ZIP に含めていません。';
  }

  @override
  String get accountHint => '勘定科目のコードまたは名前';

  @override
  String get accountHintHolded => '番号と名前（例: 62900000 Otros servicios）';

  @override
  String get paymentAccount => '支払元の勘定科目';

  @override
  String get taxType => '税区分';

  @override
  String get dateFormatLabel => '日付の形式';

  @override
  String keySavedMasked(String key) {
    return '保存済みのキー: $key';
  }

  @override
  String get keyWorks => 'キーは有効です。';

  @override
  String keyRejected(String provider) {
    return '$provider がこのキーを拒否しました。確認してもう一度貼り付けてください。';
  }

  @override
  String get keyUnchecked => 'キーを保存しました。今は確認できませんでした。';

  @override
  String get testKey => 'キーをテスト';

  @override
  String get choosePhotos => '写真またはスクリーンショットを選択';

  @override
  String get importFiles => 'PDF またはファイルを読み込む';

  @override
  String readingNofM(int n, int m) {
    return '$m件中$n件目を読み取り中…';
  }

  @override
  String readCount(int count) {
    return '$count件のレシートを読み取りました。';
  }

  @override
  String needCheckCount(int count) {
    return '$count件は確認が必要です。';
  }

  @override
  String failedCount(int count) {
    return '$count件は読み取れませんでした。';
  }

  @override
  String get takeAnotherTitle => 'もう1枚撮りますか？';

  @override
  String get takeAnotherBody => '次のレシートを追加するか、「完了」をタップして読み取りを開始します。';

  @override
  String get takeAnother => 'もう1枚';

  @override
  String get done => '完了';

  @override
  String sentCountTo(int count, String email) {
    return '$email に$count件送信しました。';
  }

  @override
  String get exportSub => 'Excel、Xero、QuickBooks などの会計アプリ';

  @override
  String get needsApproval => '承認待ち';

  @override
  String get pdfPreviewNote => 'PDF です。承認すると読み取られ、「レシート」から開けます。';

  @override
  String get peopleOwnAccount =>
      '招待した人はあなたのアカウントにレシートを追加するだけです。あなたのレシートを見ることも、ほかの人を招待することもできません。';

  @override
  String get history => '履歴';

  @override
  String get historyEntered => '登録';

  @override
  String get historyApproved => '承認';

  @override
  String get historyRejected => '却下';

  @override
  String get historyEdited => '最終編集';

  @override
  String get historyYou => 'あなた';

  @override
  String get historyAuto => '自動';

  @override
  String secondaryNoInvite(String owner) {
    return 'あなたは $owner さんのアカウントに招待されたため、他の人を招待できません。招待できるのはアカウントの所有者だけです。';
  }

  @override
  String get backToSignIn => 'サインインに戻る';

  @override
  String notYouSignOut(String email) {
    return '$email ではありませんか？サインアウト';
  }

  @override
  String sentForApproval(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$email に$count件送信しました。承認待ちです。',
    );
    return '$_temp0';
  }

  @override
  String sentAccepted(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$email のレシートに$count件追加しました。',
    );
    return '$_temp0';
  }

  @override
  String get addToOwnerHint => '相手に送信されます。あなたが追加したと表示されます。';

  @override
  String get addToMineHint => 'この端末のあなたのレシートに保存されます。';

  @override
  String get invoiceNumber => '請求書番号';

  @override
  String get discountBeforeTax => '税計算前の割引';

  @override
  String get discountBeforeTaxHint => '税とサービス料が割引後の金額で計算されている場合はオンにします。';

  @override
  String get backUp => 'バックアップ';

  @override
  String get backupSubject => 'レシートのバックアップ';

  @override
  String get backupSaved => 'バックアップを作成しました。ドライブやメールなど安全な場所に保存してください。';

  @override
  String backupFailed(String error) {
    return 'バックアップを作成できませんでした。$error';
  }

  @override
  String get backupNever => 'バックアップがありません。アプリを削除するとレシートも消えます。';

  @override
  String backupLast(String date) {
    return '前回のバックアップ：$date。レシートと画像を1つのファイルに保存します。';
  }

  @override
  String get restore => '復元';

  @override
  String get restoreSub => 'バックアップからレシートを追加します。既存のものはそのままです。';

  @override
  String restoreDone(int added, int skipped) {
    return '$added件のレシートを復元しました（$skipped件は既にありました）。';
  }

  @override
  String restoreFailed(String error) {
    return '復元できませんでした。$error';
  }

  @override
  String get backupReminderTitle => 'レシートをバックアップ';

  @override
  String get backupReminderBody => 'レシートはこの端末にしかありません。バックアップがないと、削除や紛失で失われます。';

  @override
  String get storage => '保存先';

  @override
  String get whereReceiptsLive => 'レシートの保存先';

  @override
  String get storagePhone => 'この端末（無料）';

  @override
  String get storagePhoneBody => 'データは端末の外に出ません。機種変更はバックアップファイルで行います。';

  @override
  String get storageCloud => 'クラウド（有料）';

  @override
  String get storageCloudBody => 'サインインしたすべての端末でレシートと画像を同期します。月額US\$2.99から。';

  @override
  String get storageCloudSignIn => 'クラウドを使うにはサインインしてください。';

  @override
  String get cloudPlans => 'クラウドプラン';

  @override
  String get cloudChangePlan => 'ご利用中のプラン';

  @override
  String cloudTier(int gb) {
    return 'クラウド $gb GB';
  }

  @override
  String perMonth(String price) {
    return '月額 $price';
  }

  @override
  String get subscribe => '購読する';

  @override
  String get upgrade => 'アップグレード';

  @override
  String get downgrade => 'ダウングレード';

  @override
  String get currentPlan => '利用中';

  @override
  String get downgradeNote =>
      'ダウングレードは次回の更新時に適用されます。その時点で5GBを超えていても削除はされませんが、新しいアップロードは停止します。';

  @override
  String get storeUnavailable => '現在ストアを利用できません。後でもう一度お試しください。';

  @override
  String get restorePurchases => '購入を復元';

  @override
  String get manageSubscription => 'サブスクリプションを管理';

  @override
  String get manageSubscriptionSub => 'App StoreまたはGoogle Playで解約・変更できます。';

  @override
  String get cloudUsageTitle => 'クラウドの容量';

  @override
  String cloudUsage(String used, String total) {
    return '$total 中 $used 使用';
  }

  @override
  String get cloudNearlyFull =>
      'クラウドの容量がほぼいっぱいです。画像の同期を続けるには20GBにアップグレードしてください。';

  @override
  String get cloudFull => 'クラウドの容量がいっぱいです。アップグレードするか空きを作るまで、新しい画像は端末に保存されます。';

  @override
  String get cloudPickPlan => 'まず下からクラウドプランを選んでください。';

  @override
  String get cloudActive => 'クラウドが有効になりました。レシートを同期しています…';

  @override
  String get cloudSynced => 'レシートを同期しました。';

  @override
  String cloudSyncFailed(String error) {
    return '同期できませんでした。$error';
  }

  @override
  String get purchasePending => '購入処理中です。ストアで確認されるとクラウドが有効になります。';

  @override
  String purchaseFailed(String error) {
    return '購入できませんでした。$error';
  }

  @override
  String get cloudOffTitle => 'レシートをこの端末だけに保存しますか？';

  @override
  String get cloudOffBody =>
      'クラウドにしかない画像をまずこの端末にダウンロードし、その後クラウドのコピーを削除します。他の端末との同期も止まります。サブスクリプションは解約されないので、「サブスクリプションを管理」で解約してください。';

  @override
  String get cloudOffConfirm => 'クラウドのコピーを削除';

  @override
  String get cloudOffDone => 'レシートはこの端末だけに保存されます。バックアップをお忘れなく。';

  @override
  String get cloudLapsedTitle => 'クラウドプランが終了しました';

  @override
  String get cloudLapsedBody =>
      '同期は停止しました。この端末のレシートは安全です。クラウドのコピーはプラン終了の30日後に削除されます。更新するか、ファイルにバックアップしてください。';

  @override
  String get promoCode => 'プロモコード';

  @override
  String get promoCodeSub => 'クラウドのコードをお持ちの方はこちらで引き換え。';

  @override
  String get redeem => '引き換え';

  @override
  String promoRedeemed(String date) {
    return 'コードを引き換えました。$dateまでクラウドを利用できます。';
  }

  @override
  String get storageCloudBodyPromo =>
      'サインインしたすべての端末でレシートと画像を同期します。プロモコードで利用できます。';

  @override
  String get cloudNeedsCode => '下のプロモコードを引き換えるとクラウドが有効になります。';

  @override
  String get cloudByInvitation => 'このアカウントではまだクラウドが有効ではありません。';
}
