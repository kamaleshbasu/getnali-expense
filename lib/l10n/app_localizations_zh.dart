// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get accept => '接受';

  @override
  String get reject => '拒绝';

  @override
  String get accepted => '已接受';

  @override
  String get rejected => '已拒绝';

  @override
  String get possibleDuplicate => '可能重复';

  @override
  String get email => '电子邮箱';

  @override
  String get signIn => '登录';

  @override
  String get couldntLoad => '无法加载';

  @override
  String get unknownMerchant => '未知商家';

  @override
  String get other => '其他';

  @override
  String get period => '期间';

  @override
  String get thisMonth => '本月';

  @override
  String get lastMonth => '上个月';

  @override
  String get thisYear => '今年';

  @override
  String get lastYear => '去年';

  @override
  String get custom => '自定义';

  @override
  String get newPassword => '新密码';

  @override
  String get atLeast8 => '至少 8 个字符。';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get navDashboard => '概览';

  @override
  String get navReceipts => '收据';

  @override
  String get navSharing => '共享';

  @override
  String get navSettings => '设置';

  @override
  String get addReceipt => '添加收据';

  @override
  String get brandTagline1 => '每一张收据，';

  @override
  String get brandTagline2 => '都记下。';

  @override
  String get signInTitle => '登录';

  @override
  String get signInCodeTitle => '登录或创建账户';

  @override
  String get resetTitle => '重置密码';

  @override
  String get signInPasswordIntro => '使用你账户的邮箱和密码。';

  @override
  String get signInCodeIntro => '我们会向你的邮箱发送 6 位验证码。新用户将自动创建账户。之后可在“设置”中添加密码。';

  @override
  String get resetIntro => '我们会向你发送验证码。请输入验证码和新密码。';

  @override
  String get password => '密码';

  @override
  String get codeFromEmail => '邮件中的验证码';

  @override
  String get continueLabel => '继续';

  @override
  String get emailMeCode => '发送验证码';

  @override
  String get setNewPassword => '设置新密码';

  @override
  String get emailMeResetCode => '发送重置验证码';

  @override
  String get forgotPassword => '忘记密码？';

  @override
  String get useEmailedCode => '新用户或没有密码？获取邮件验证码';

  @override
  String get sendNewCode => '重新发送验证码';

  @override
  String get usePasswordInstead => '改用密码登录';

  @override
  String get continueWithoutAccount => '不登录继续使用';

  @override
  String get withoutAccountNote =>
      '不登录时，收据只保存在本机，且无法邀请他人。之后可在“设置”中登录，所有数据都会保留。';

  @override
  String get errSendCode => '无法发送验证码，请重试。';

  @override
  String get errGeneric => '出了点问题。请检查网络后重试。';

  @override
  String get errBadLogin => '邮箱和密码不匹配。请重试，或使用“忘记密码”。';

  @override
  String get errBadCode => '验证码错误或已过期，请重新获取。';

  @override
  String get errInvalidEmail => '请输入有效的邮箱地址。';

  @override
  String get errEnterPassword => '请输入密码。';

  @override
  String codeSentTo(String email) {
    return '验证码已发送至 $email。';
  }

  @override
  String get errEnterCode => '请输入邮件中的验证码。';

  @override
  String get errPasswordLength => '请设置至少 8 个字符的密码。';

  @override
  String get setUp => '设置';

  @override
  String get byoKeyTitle => '使用你自己的 AI 密钥';

  @override
  String get byoKeyIntro =>
      '收据由 Claude、OpenAI 或 DeepSeek 使用你自己的 API 密钥读取，只为实际扫描付费。之后可在“设置”中更改。';

  @override
  String get baseCurrencyNote => '合计以此币种显示。其他币种的收据保留各自小计，并按每小时更新的汇率换算。';

  @override
  String get startScanning => '开始扫描';

  @override
  String apiKeyLabel(String provider) {
    return '$provider API 密钥';
  }

  @override
  String get keySavedHint => '已保存。粘贴新密钥即可替换。';

  @override
  String get keySavedDevice => '密钥仅保存在本设备上。';

  @override
  String get keyStaysDevice => '你的密钥保存在本设备的安全钥匙串中。';

  @override
  String get saveKey => '保存密钥';

  @override
  String get removeKey => '移除密钥';

  @override
  String get model => '模型';

  @override
  String consentTitle(String provider) {
    return '将收据图片发送给 $provider 进行识别';
  }

  @override
  String consentBody(String provider) {
    return '你添加的每张照片或 PDF 都会使用你的密钥发送给 $provider，仅用于提取商品和金额。在你允许之前不会发送任何内容。';
  }

  @override
  String get deepseekNoPdf =>
      'DeepSeek 无法读取 PDF。请使用照片，或改用 Claude 或 OpenAI 处理 PDF。';

  @override
  String get baseCurrency => '基准货币';

  @override
  String get language => '语言';

  @override
  String get systemLanguage => '跟随系统';

  @override
  String errReadReceipt(String error) {
    return '无法读取该收据。$error';
  }

  @override
  String sentTo(String email) {
    return '已发送给 $email。';
  }

  @override
  String errSend(String error) {
    return '发送失败。$error';
  }

  @override
  String consentDialogTitle(String provider) {
    return '将此收据发送给 $provider？';
  }

  @override
  String consentDialogBody(String provider) {
    return '为了读取商品、税额和合计，图片或 PDF 会使用你的 API 密钥发送给 $provider，仅用于提取此收据。可在“设置”中更换服务商或关闭此功能。';
  }

  @override
  String get notNow => '暂不';

  @override
  String get allow => '允许';

  @override
  String get addAReceipt => '添加收据';

  @override
  String get addTo => '添加到';

  @override
  String get myReceipts => '我的收据';

  @override
  String ownersReceipts(String email) {
    return '$email 的收据';
  }

  @override
  String get takePhoto => '拍照';

  @override
  String get choosePhoto => '选择照片或截图';

  @override
  String get importFile => '导入 PDF 或文件';

  @override
  String get readingReceipt => '正在读取收据…';

  @override
  String get export => '导出';

  @override
  String get spent => '支出';

  @override
  String receiptCount(int count) {
    return '$count 张收据';
  }

  @override
  String get taxPaid => '已付税额';

  @override
  String pctOfSpend(String pct) {
    return '占支出 $pct%';
  }

  @override
  String get noRate => '无汇率';

  @override
  String noRateBody(String currencies, String base) {
    return '$currencies 暂无汇率，这些收据未计入 $base 合计。';
  }

  @override
  String get noReceiptsMonth => '本月暂无收据';

  @override
  String get noReceiptsMonthBody => '点按“添加收据”进行扫描，商品、税额和合计会自动识别。';

  @override
  String get byCategory => '按类别';

  @override
  String last6Months(String base) {
    return '近 6 个月 · $base';
  }

  @override
  String get topMerchants => '主要商家';

  @override
  String get ratesNotLoadedPull => '汇率尚未加载，下拉刷新。';

  @override
  String ratesAttributionUpdated(String time) {
    return '汇率来自 Exchange Rate API (exchangerate-api.com)，更新于 $time。';
  }

  @override
  String get byCurrency => '按币种';

  @override
  String currencyRowSub(String receipts, String tax) {
    return '$receipts · 税 $tax';
  }

  @override
  String totalIn(String currency) {
    return '$currency 合计';
  }

  @override
  String get searchMerchants => '搜索商家';

  @override
  String get needsCheck => '需核对';

  @override
  String get nothingHere => '暂无内容';

  @override
  String get nothingHereBody => '扫描的收据会显示在这里，最新的在前。';

  @override
  String get check => '核对';

  @override
  String get receipt => '收据';

  @override
  String get receiptNotFound => '未找到收据';

  @override
  String get maybeDeleted => '可能已被删除。';

  @override
  String get deleteReceiptTitle => '删除此收据？';

  @override
  String get deleteReceiptBody => '收据及其图片将从本机删除。';

  @override
  String get keep => '保留';

  @override
  String get duplicateBody => '另一张收据的商家、日期和合计相同。';

  @override
  String get viewOther => '查看另一张';

  @override
  String get notDuplicate => '不是重复';

  @override
  String get checkDetails => '请核对以下信息';

  @override
  String get looksRight => '没问题';

  @override
  String get details => '详情';

  @override
  String get merchant => '商家';

  @override
  String get date => '日期';

  @override
  String get category => '类别';

  @override
  String get currency => '币种';

  @override
  String get currencyPrompt => '币种（ISO 代码，如 CNY）';

  @override
  String get payment => '支付方式';

  @override
  String get paymentMethod => '支付方式';

  @override
  String get addedBy => '添加人';

  @override
  String itemsCount(int count) {
    return '商品 · $count';
  }

  @override
  String get add => '添加';

  @override
  String get noItems => '未识别到商品。';

  @override
  String get totals => '合计';

  @override
  String get subtotal => '小计';

  @override
  String get taxTotal => '税额合计';

  @override
  String get tip => '小费';

  @override
  String get discount => '折扣';

  @override
  String get total => '合计';

  @override
  String readBy(String model) {
    return '由 $model 识别';
  }

  @override
  String get addItem => '添加商品';

  @override
  String get editItem => '编辑商品';

  @override
  String get item => '商品';

  @override
  String get qty => '数量';

  @override
  String amountIn(String currency) {
    return '金额（$currency）';
  }

  @override
  String addedByBodyAccepted(String email) {
    return '由 $email 添加，已计入你的合计。';
  }

  @override
  String addedByBodyRejected(String email) {
    return '由 $email 添加，未计入你的合计。';
  }

  @override
  String get signInToRestore => '登录后才能恢复已归档的图片。';

  @override
  String get errRestoreImage => '无法恢复图片，请重试。';

  @override
  String get archivedLabel => '已归档';

  @override
  String get tapToRestore => '点按恢复';

  @override
  String get signInToShare => '登录后才能共享';

  @override
  String get signInToShareBody => '邀请他人添加收据需要账户。本机上的收据保持不变。';

  @override
  String get tabReview => '审核';

  @override
  String get tabPeople => '成员';

  @override
  String get tabSharedWithMe => '与我共享';

  @override
  String readNew(int count) {
    return '已识别 $count 张新收据。';
  }

  @override
  String get noSharedYet => '暂无共享收据';

  @override
  String get noSharedYetBody => '你邀请的人添加的收据会显示在这里。已接受的收据会用你的 API 密钥识别并计入合计。';

  @override
  String get pullToFetch => '下拉获取新收据。';

  @override
  String get waitingToRead => '等待识别';

  @override
  String get inviteSomeone => '邀请他人';

  @override
  String get inviteBody => '对方会收到包含应用链接的邮件。用此邮箱登录后，即可向你的账户添加收据。';

  @override
  String get sendInvite => '发送邀请';

  @override
  String inviteSent(String email) {
    return '邀请已发送至 $email。';
  }

  @override
  String errInvite(String error) {
    return '邀请发送失败。$error';
  }

  @override
  String get peopleIntro => '选择是否自动接受每个人的收据。之后仍可单独更改任意收据。';

  @override
  String peopleCount(int count) {
    return '成员 · $count';
  }

  @override
  String get joined => '已加入';

  @override
  String get invited => '已邀请';

  @override
  String get removeAccess => '移除权限';

  @override
  String get autoAccept => '自动接受其收据';

  @override
  String get autoAcceptOn => '新收据会计入你的合计。';

  @override
  String get autoAcceptOff => '每张新收据都需等待你批准。有新收据时我们会发邮件通知你。';

  @override
  String get noInvites => '暂无邀请';

  @override
  String get noInvitesBody => '有人邀请你添加收据后，对方账户会显示在这里。点按“添加收据”，并在“添加到”中选择。';

  @override
  String get canAddFor => '你可以为以下用户添加收据';

  @override
  String get sentByYou => '你发送的';

  @override
  String get exportIntro => '一个 Excel 文件，包含收据、商品、按币种的月度合计和类别工作表。';

  @override
  String get send => '发送';

  @override
  String get exportAndShare => '导出并分享';

  @override
  String get exportShareNote =>
      '打开分享菜单。可选择任意邮件应用（Gmail、Proton、Zoho、邮件）、Google 云端硬盘、文件或聊天应用。';

  @override
  String get receiptReading => '收据识别';

  @override
  String get money => '金额';

  @override
  String get ratesNotLoaded => '汇率尚未加载。';

  @override
  String ratesUpdatedAt(String time) {
    return '汇率更新于 $time，每小时检查一次。';
  }

  @override
  String get ratesUpdated => '汇率已更新。';

  @override
  String get errRates => '无法连接汇率服务。';

  @override
  String get refresh => '刷新';

  @override
  String get data => '数据';

  @override
  String get categories => '类别';

  @override
  String get exportToExcel => '导出';

  @override
  String get cloudArchive => '云端归档';

  @override
  String get cloudArchiveSub => '将旧收据图片移出手机';

  @override
  String get account => '账户';

  @override
  String get localModeNote => '你正在不登录使用。登录后可邀请他人，本机收据会保留。';

  @override
  String get signedIn => '已登录';

  @override
  String get setChangePassword => '设置或修改密码';

  @override
  String get setChangePasswordSub => '下次可用邮箱和密码登录。';

  @override
  String get signOut => '退出登录';

  @override
  String get deleteAccount => '删除账户';

  @override
  String get deleteAccountSub => '删除你的账户、共享数据和本机上的所有内容。';

  @override
  String get setPassword => '设置密码';

  @override
  String get typeAgain => '再次输入';

  @override
  String get errMin8 => '请至少使用 8 个字符。';

  @override
  String get errMismatch => '两次输入不一致。';

  @override
  String get passwordSaved => '密码已保存。';

  @override
  String get deleteAccountTitle => '删除你的账户？';

  @override
  String get deleteAccountBody =>
      '这将删除你的账户、邀请、与你共享的收据、已归档图片以及本机上的所有收据，且无法撤销。如需备份，请先导出。';

  @override
  String get deleteEverything => '全部删除';

  @override
  String get newCategory => '新建类别';

  @override
  String get editCategory => '编辑类别';

  @override
  String get name => '名称';

  @override
  String archiveConfirmTitle(int count) {
    return '归档 $count 张图片？';
  }

  @override
  String get archiveConfirmBody =>
      '每张图片会上传到你的私有云端归档，安全保存后再从本机删除。收据信息和合计仍保留在手机上，图片可随时恢复。';

  @override
  String get archive => '归档';

  @override
  String archivedNofM(int n, int m) {
    return '已归档 $n/$m 张图片。';
  }

  @override
  String restoredN(int n) {
    return '已将 $n 张图片恢复到本机。';
  }

  @override
  String get archiveHeadline => '释放手机空间';

  @override
  String get archiveIntro => '将某段时间的收据图片移至私有云存储。合计和商品仍保留在手机上，需要时可取回图片。';

  @override
  String get signInForArchive => '登录后才能使用归档';

  @override
  String get active => '已启用';

  @override
  String get paidFeature => '付费功能';

  @override
  String get archiveActive => '你的归档已启用。';

  @override
  String get archiveInactive => '此账户尚未启用归档，但仍可恢复之前归档的内容。';

  @override
  String get last3Months => '近 3 个月';

  @override
  String get olderThanYear => '一年以前';

  @override
  String get onThisPhone => '本机';

  @override
  String imagesSize(int count, String size) {
    return '$count 张图片 · $size';
  }

  @override
  String get archiveAndRemove => '归档并从手机移除';

  @override
  String get inTheArchive => '已归档';

  @override
  String imagesNotOnPhone(int count) {
    return '$count 张图片不在本机';
  }

  @override
  String get restoreToPhone => '恢复到手机';

  @override
  String get starting => '正在开始…';

  @override
  String nOfM(int n, int m) {
    return '$n/$m';
  }

  @override
  String get formatLabel => '格式';

  @override
  String get includeImages => '包含收据图片（ZIP）';

  @override
  String get includeImagesSub => '每张图片以文件中的参考号命名，例如 R-1A2B3C4D。';

  @override
  String get accountMapping => '科目映射';

  @override
  String accountMappingSub(String tool) {
    return '将分类对应到 $tool 中的科目。';
  }

  @override
  String formatNoteBank(String currency, String tool) {
    return '以 $currency 计价的银行流水 CSV。导入后在 $tool 中为每一行分类。';
  }

  @override
  String get formatNoteXero =>
      '用于 Xero 的账单 CSV（Bills to pay > Import）。每张收据一张账单，保留原币种。';

  @override
  String get formatNoteZoho => '用于 Zoho Books 的费用 CSV（费用 > 导入）。请在字段映射步骤核对各列。';

  @override
  String formatNoteHolded(String currency) {
    return '用于 Holded 的日记账 Excel（导入 > Libro diario），以 $currency 计价。每张收据两行。';
  }

  @override
  String get formatNoteAlegra =>
      '用于 Alegra 的采购 CSV。Alegra 没有公开的费用导入模板，导入前请核对各列。';

  @override
  String skippedNoRate(int count) {
    return '$count 张收据缺少汇率，已排除。';
  }

  @override
  String missingImages(int count) {
    return '$count 张图片不在本机，未包含在 ZIP 中。';
  }

  @override
  String get accountHint => '科目代码或名称';

  @override
  String get accountHintHolded => '编号加名称，例如 62900000 Otros servicios';

  @override
  String get paymentAccount => '付款账户';

  @override
  String get taxType => '税种';

  @override
  String get dateFormatLabel => '日期格式';

  @override
  String keySavedMasked(String key) {
    return '已保存的密钥：$key';
  }

  @override
  String get keyWorks => '密钥可用。';

  @override
  String keyRejected(String provider) {
    return '$provider 拒绝了此密钥。请检查后重新粘贴。';
  }

  @override
  String get keyUnchecked => '密钥已保存，但暂时无法验证。';

  @override
  String get testKey => '测试密钥';

  @override
  String get choosePhotos => '选择照片或截图';

  @override
  String get importFiles => '导入 PDF 或文件';

  @override
  String readingNofM(int n, int m) {
    return '正在识别第 $n/$m 个…';
  }

  @override
  String readCount(int count) {
    return '已识别 $count 张收据。';
  }

  @override
  String needCheckCount(int count) {
    return '$count 张需要核对。';
  }

  @override
  String failedCount(int count) {
    return '$count 个无法识别。';
  }

  @override
  String get takeAnotherTitle => '再拍一张？';

  @override
  String get takeAnotherBody => '添加下一张收据，或点按“完成”开始识别。';

  @override
  String get takeAnother => '再拍一张';

  @override
  String get done => '完成';

  @override
  String sentCountTo(int count, String email) {
    return '已向 $email 发送 $count 个。';
  }

  @override
  String get exportSub => 'Excel、Xero、QuickBooks 等记账应用';

  @override
  String get needsApproval => '需要你的批准';

  @override
  String get pdfPreviewNote => '这是 PDF。批准后会被读取，然后可在“收据”中打开。';

  @override
  String get peopleOwnAccount => '你邀请的人只能向你的账户添加收据。他们看不到你的收据，也不能再邀请其他人。';

  @override
  String get history => '记录';

  @override
  String get historyEntered => '录入';

  @override
  String get historyApproved => '已批准';

  @override
  String get historyRejected => '已拒绝';

  @override
  String get historyEdited => '最后编辑';

  @override
  String get historyYou => '你';

  @override
  String get historyAuto => '自动';

  @override
  String secondaryNoInvite(String owner) {
    return '你是受邀加入 $owner 的账户的，因此不能邀请他人。只有账户所有者可以邀请。';
  }

  @override
  String get backToSignIn => '返回登录';

  @override
  String notYouSignOut(String email) {
    return '不是 $email？退出登录';
  }

  @override
  String sentForApproval(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已向 $email 发送 $count 个，等待批准。',
    );
    return '$_temp0';
  }

  @override
  String sentAccepted(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个添加到 $email 的收据。',
    );
    return '$_temp0';
  }

  @override
  String get addToOwnerHint => '发送给对方，显示为由你添加。';

  @override
  String get addToMineHint => '保存在此手机上你自己的收据中。';

  @override
  String get invoiceNumber => '发票号';

  @override
  String get discountBeforeTax => '税前折扣';

  @override
  String get discountBeforeTaxHint => '如果税费和服务费是按折后金额计算的，请打开。';

  @override
  String get backUp => '备份';

  @override
  String get backupSubject => '收据备份';

  @override
  String get backupSaved => '备份已创建。请把文件保存在安全的地方，例如云盘或邮件。';

  @override
  String backupFailed(String error) {
    return '无法创建备份。$error';
  }

  @override
  String get backupNever => '从未备份。卸载应用会删除你的收据。';

  @override
  String backupLast(String date) {
    return '上次备份：$date。将收据和图片保存为一个文件。';
  }

  @override
  String get restore => '恢复';

  @override
  String get restoreSub => '从备份文件添加收据。已有的保持不变。';

  @override
  String restoreDone(int added, int skipped) {
    return '已恢复 $added 张收据（$skipped 张已存在）。';
  }

  @override
  String restoreFailed(String error) {
    return '无法恢复。$error';
  }

  @override
  String get backupReminderTitle => '备份你的收据';

  @override
  String get backupReminderBody => '收据只保存在此手机上。没有备份时，卸载或丢失手机会删除它们。';

  @override
  String get storage => '存储';

  @override
  String get whereReceiptsLive => '收据保存位置';

  @override
  String get storagePhone => '仅此手机（免费）';

  @override
  String get storagePhoneBody => '数据不会离开手机。换手机时请用备份文件。';

  @override
  String get storageCloud => '云端（付费）';

  @override
  String get storageCloudBody => '收据和图片会同步到你登录的每部手机。每月 US\$2.99 起。';

  @override
  String get storageCloudSignIn => '登录后才能使用云端。';

  @override
  String get cloudPlans => '云端套餐';

  @override
  String get cloudChangePlan => '你的套餐';

  @override
  String cloudTier(int gb) {
    return '云端 $gb GB';
  }

  @override
  String perMonth(String price) {
    return '每月 $price';
  }

  @override
  String get subscribe => '订阅';

  @override
  String get upgrade => '升级';

  @override
  String get downgrade => '降级';

  @override
  String get currentPlan => '当前';

  @override
  String get downgradeNote => '降级在下次续订时生效。届时若超过 5 GB，不会删除任何内容，但新的上传会暂停。';

  @override
  String get storeUnavailable => '商店暂时不可用，请稍后再试。';

  @override
  String get restorePurchases => '恢复购买';

  @override
  String get manageSubscription => '管理订阅';

  @override
  String get manageSubscriptionSub => '在 App Store 或 Google Play 中取消或更改。';

  @override
  String get cloudUsageTitle => '云端存储';

  @override
  String cloudUsage(String used, String total) {
    return '已用 $used / $total';
  }

  @override
  String get cloudNearlyFull => '云端存储快满了。升级到 20 GB 以继续同步图片。';

  @override
  String get cloudFull => '云端存储已满。在升级或释放空间前，新图片只保存在手机上。';

  @override
  String get cloudPickPlan => '请先在下方选择云端套餐。';

  @override
  String get cloudActive => '云端已启用，正在同步收据…';

  @override
  String get cloudSynced => '收据已同步。';

  @override
  String cloudSyncFailed(String error) {
    return '无法同步。$error';
  }

  @override
  String get purchasePending => '购买处理中。商店确认后将启用云端。';

  @override
  String purchaseFailed(String error) {
    return '购买未完成。$error';
  }

  @override
  String get cloudOffTitle => '仅在此手机上保存收据？';

  @override
  String get cloudOffBody =>
      '仅在云端的图片会先下载到此手机，然后删除云端副本，其他手机将停止同步。订阅不会自动取消，请在“管理订阅”中取消。';

  @override
  String get cloudOffConfirm => '删除云端副本';

  @override
  String get cloudOffDone => '收据现在只保存在此手机上。记得备份。';

  @override
  String get cloudLapsedTitle => '你的云端套餐已结束';

  @override
  String get cloudLapsedBody =>
      '同步已停止。此手机上的收据是安全的。套餐结束 30 天后会删除云端副本：请续订或备份到文件。';

  @override
  String get promoCode => '优惠码';

  @override
  String get promoCodeSub => '有云端兑换码？在这里兑换。';

  @override
  String get redeem => '兑换';

  @override
  String promoRedeemed(String date) {
    return '兑换成功。云端可用至 $date。';
  }

  @override
  String get storageCloudBodyPromo => '收据和图片会同步到你登录的每部手机。凭优惠码使用。';

  @override
  String get cloudNeedsCode => '在下方兑换优惠码即可启用云端。';

  @override
  String get cloudByInvitation => '此账户尚未启用云端。';
}
