// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get accept => 'Aceptar';

  @override
  String get reject => 'Rechazar';

  @override
  String get accepted => 'Aceptado';

  @override
  String get rejected => 'Rechazado';

  @override
  String get possibleDuplicate => 'Posible duplicado';

  @override
  String get email => 'Correo electrónico';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get couldntLoad => 'No se pudo cargar';

  @override
  String get unknownMerchant => 'Comercio desconocido';

  @override
  String get other => 'Otros';

  @override
  String get period => 'Periodo';

  @override
  String get thisMonth => 'Este mes';

  @override
  String get lastMonth => 'Mes pasado';

  @override
  String get thisYear => 'Este año';

  @override
  String get lastYear => 'Año pasado';

  @override
  String get custom => 'Personalizado';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get atLeast8 => 'Al menos 8 caracteres.';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get navDashboard => 'Panel';

  @override
  String get navReceipts => 'Recibos';

  @override
  String get navSharing => 'Compartir';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get addReceipt => 'Añadir recibo';

  @override
  String get brandTagline1 => 'Cada recibo, ';

  @override
  String get brandTagline2 => 'contado.';

  @override
  String get signInTitle => 'Iniciar sesión';

  @override
  String get signInCodeTitle => 'Inicia sesión o crea una cuenta';

  @override
  String get resetTitle => 'Restablece tu contraseña';

  @override
  String get signInPasswordIntro =>
      'Usa el correo y la contraseña de tu cuenta.';

  @override
  String get signInCodeIntro =>
      'Te enviaremos un código de 6 dígitos. ¿Eres nuevo? Así se crea tu cuenta. Puedes añadir una contraseña más tarde en Ajustes.';

  @override
  String get resetIntro =>
      'Te enviaremos un código. Escríbelo junto con tu nueva contraseña.';

  @override
  String get password => 'Contraseña';

  @override
  String get codeFromEmail => 'Código del correo';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get emailMeCode => 'Envíame un código';

  @override
  String get setNewPassword => 'Guardar nueva contraseña';

  @override
  String get emailMeResetCode => 'Envíame un código de restablecimiento';

  @override
  String get forgotPassword => '¿Olvidaste la contraseña?';

  @override
  String get useEmailedCode =>
      '¿Nuevo o sin contraseña? Recibe un código por correo';

  @override
  String get sendNewCode => 'Enviar un código nuevo';

  @override
  String get usePasswordInstead => 'Iniciar sesión con contraseña';

  @override
  String get continueWithoutAccount => 'Continuar sin cuenta';

  @override
  String get withoutAccountNote =>
      'Sin cuenta, los recibos se quedan solo en este teléfono y no puedes invitar a nadie. Puedes iniciar sesión más tarde desde Ajustes y conservarlo todo.';

  @override
  String get errSendCode => 'No se pudo enviar el código. Inténtalo de nuevo.';

  @override
  String get errGeneric =>
      'Algo salió mal. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get errBadLogin =>
      'El correo y la contraseña no coinciden. Inténtalo de nuevo o usa ¿Olvidaste la contraseña?';

  @override
  String get errBadCode =>
      'El código es incorrecto o ha caducado. Pide uno nuevo.';

  @override
  String get errInvalidEmail => 'Escribe un correo electrónico válido.';

  @override
  String get errEnterPassword => 'Escribe tu contraseña.';

  @override
  String codeSentTo(String email) {
    return 'Enviamos un código a $email.';
  }

  @override
  String get errEnterCode => 'Escribe el código del correo.';

  @override
  String get errPasswordLength =>
      'Elige una contraseña de al menos 8 caracteres.';

  @override
  String get setUp => 'Configuración';

  @override
  String get byoKeyTitle => 'Usa tu propia clave de IA';

  @override
  String get byoKeyIntro =>
      'Los recibos los lee Claude, OpenAI o DeepSeek con tu propia clave de API, así solo pagas por lo que escaneas. Puedes cambiarlo más tarde en Ajustes.';

  @override
  String get baseCurrencyNote =>
      'Los totales se muestran en esta moneda. Los recibos en otras monedas conservan sus subtotales y se convierten con tipos de cambio actualizados cada hora.';

  @override
  String get startScanning => 'Empezar a escanear';

  @override
  String apiKeyLabel(String provider) {
    return 'Clave de API de $provider';
  }

  @override
  String get keySavedHint =>
      'Guardada. Pega una clave nueva para reemplazarla.';

  @override
  String get keySavedDevice => 'Clave guardada solo en este dispositivo.';

  @override
  String get keyStaysDevice =>
      'Tu clave se queda en este dispositivo, en el llavero seguro.';

  @override
  String get saveKey => 'Guardar clave';

  @override
  String get removeKey => 'Quitar clave';

  @override
  String get model => 'Modelo';

  @override
  String consentTitle(String provider) {
    return 'Enviar imágenes de recibos a $provider para leerlas';
  }

  @override
  String consentBody(String provider) {
    return 'Cada foto o PDF que añadas se envía a $provider con tu clave, solo para extraer artículos y totales. No se envía nada hasta que lo permitas.';
  }

  @override
  String get deepseekNoPdf =>
      'DeepSeek no puede leer PDF. Usa fotos o cambia a Claude u OpenAI para PDF.';

  @override
  String get baseCurrency => 'Moneda base';

  @override
  String get language => 'Idioma';

  @override
  String get systemLanguage => 'Predeterminado del sistema';

  @override
  String errReadReceipt(String error) {
    return 'No se pudo leer ese recibo. $error';
  }

  @override
  String sentTo(String email) {
    return 'Enviado a $email.';
  }

  @override
  String errSend(String error) {
    return 'No se pudo enviar. $error';
  }

  @override
  String consentDialogTitle(String provider) {
    return '¿Enviar este recibo a $provider?';
  }

  @override
  String consentDialogBody(String provider) {
    return 'Para leer artículos, impuestos y total, la imagen o PDF se envía a $provider con tu clave de API. Solo se usa para extraer este recibo. Puedes cambiar de proveedor o desactivarlo en Ajustes.';
  }

  @override
  String get notNow => 'Ahora no';

  @override
  String get allow => 'Permitir';

  @override
  String get addAReceipt => 'Añadir un recibo';

  @override
  String get addTo => 'Añadir a';

  @override
  String get myReceipts => 'Mis recibos';

  @override
  String ownersReceipts(String email) {
    return 'Recibos de $email';
  }

  @override
  String get takePhoto => 'Hacer una foto';

  @override
  String get choosePhoto => 'Elegir una foto o captura';

  @override
  String get importFile => 'Importar un PDF o archivo';

  @override
  String get readingReceipt => 'Leyendo el recibo…';

  @override
  String get export => 'Exportar';

  @override
  String get spent => 'Gastado';

  @override
  String receiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recibos',
      one: '1 recibo',
    );
    return '$_temp0';
  }

  @override
  String get taxPaid => 'Impuestos pagados';

  @override
  String pctOfSpend(String pct) {
    return '$pct% del gasto';
  }

  @override
  String get noRate => 'Sin tipo';

  @override
  String noRateBody(String currencies, String base) {
    return 'Aún no hay tipo de cambio para $currencies. Esos recibos no se incluyen en el total en $base.';
  }

  @override
  String get noReceiptsMonth => 'No hay recibos este mes';

  @override
  String get noReceiptsMonthBody =>
      'Toca Añadir recibo para escanear uno. Los artículos, impuestos y el total se leen solos.';

  @override
  String get byCategory => 'Por categoría';

  @override
  String last6Months(String base) {
    return 'Últimos 6 meses · $base';
  }

  @override
  String get topMerchants => 'Comercios principales';

  @override
  String get ratesNotLoadedPull =>
      'Los tipos de cambio aún no se han cargado. Desliza hacia abajo para actualizar.';

  @override
  String ratesAttributionUpdated(String time) {
    return 'Tipos de Exchange Rate API (exchangerate-api.com). Actualizado $time.';
  }

  @override
  String get byCurrency => 'Por moneda';

  @override
  String currencyRowSub(String receipts, String tax) {
    return '$receipts · impuestos $tax';
  }

  @override
  String totalIn(String currency) {
    return 'Total en $currency';
  }

  @override
  String get searchMerchants => 'Buscar comercios';

  @override
  String get needsCheck => 'Por revisar';

  @override
  String get nothingHere => 'Aún no hay nada';

  @override
  String get nothingHereBody =>
      'Los recibos escaneados aparecen aquí, los más recientes primero.';

  @override
  String get check => 'Revisar';

  @override
  String get receipt => 'Recibo';

  @override
  String get receiptNotFound => 'Recibo no encontrado';

  @override
  String get maybeDeleted => 'Puede que se haya eliminado.';

  @override
  String get deleteReceiptTitle => '¿Eliminar este recibo?';

  @override
  String get deleteReceiptBody =>
      'El recibo y su imagen se eliminan de este teléfono.';

  @override
  String get keep => 'Conservar';

  @override
  String get duplicateBody =>
      'Otro recibo tiene el mismo comercio, fecha y total.';

  @override
  String get viewOther => 'Ver el otro';

  @override
  String get notDuplicate => 'No es un duplicado';

  @override
  String get checkDetails => 'Revisa estos datos';

  @override
  String get looksRight => 'Está bien';

  @override
  String get details => 'Detalles';

  @override
  String get merchant => 'Comercio';

  @override
  String get date => 'Fecha';

  @override
  String get category => 'Categoría';

  @override
  String get currency => 'Moneda';

  @override
  String get currencyPrompt => 'Moneda (código ISO, p. ej. EUR)';

  @override
  String get payment => 'Pago';

  @override
  String get paymentMethod => 'Método de pago';

  @override
  String get addedBy => 'Añadido por';

  @override
  String itemsCount(int count) {
    return 'Artículos · $count';
  }

  @override
  String get add => 'Añadir';

  @override
  String get noItems => 'No se leyó ningún artículo.';

  @override
  String get totals => 'Totales';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get taxTotal => 'Total de impuestos';

  @override
  String get tip => 'Propina';

  @override
  String get discount => 'Descuento';

  @override
  String get total => 'Total';

  @override
  String readBy(String model) {
    return 'Leído por $model';
  }

  @override
  String get addItem => 'Añadir artículo';

  @override
  String get editItem => 'Editar artículo';

  @override
  String get item => 'Artículo';

  @override
  String get qty => 'Cant.';

  @override
  String amountIn(String currency) {
    return 'Importe ($currency)';
  }

  @override
  String addedByBodyAccepted(String email) {
    return 'Añadido por $email. Cuenta en tus totales.';
  }

  @override
  String addedByBodyRejected(String email) {
    return 'Añadido por $email. No cuenta en tus totales.';
  }

  @override
  String get signInToRestore =>
      'Inicia sesión para restaurar imágenes archivadas.';

  @override
  String get errRestoreImage =>
      'No se pudo restaurar la imagen. Inténtalo de nuevo.';

  @override
  String get archivedLabel => 'ARCHIVADO';

  @override
  String get tapToRestore => 'Toca para restaurar';

  @override
  String get signInToShare => 'Inicia sesión para compartir';

  @override
  String get signInToShareBody =>
      'Para invitar a otras personas necesitas una cuenta. Tus recibos en este teléfono se quedan como están.';

  @override
  String get tabReview => 'Revisión';

  @override
  String get tabPeople => 'Personas';

  @override
  String get tabSharedWithMe => 'Compartido conmigo';

  @override
  String readNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se leyeron $count recibos nuevos.',
      one: 'Se leyó 1 recibo nuevo.',
    );
    return '$_temp0';
  }

  @override
  String get noSharedYet => 'Aún no hay recibos compartidos';

  @override
  String get noSharedYetBody =>
      'Cuando las personas que invites añadan recibos, aparecerán aquí. Los aceptados se leen con tu clave de API y se suman a tus totales.';

  @override
  String get pullToFetch => 'Desliza hacia abajo para traer recibos nuevos.';

  @override
  String get waitingToRead => 'Pendiente de leer';

  @override
  String get inviteSomeone => 'Invitar a alguien';

  @override
  String get inviteBody =>
      'Recibirá un correo con un enlace a la app. Cuando inicie sesión con esta dirección, podrá añadir recibos a tu cuenta.';

  @override
  String get sendInvite => 'Enviar invitación';

  @override
  String inviteSent(String email) {
    return 'Invitación enviada a $email.';
  }

  @override
  String errInvite(String error) {
    return 'No se pudo enviar la invitación. $error';
  }

  @override
  String get peopleIntro =>
      'Elige si los recibos de cada persona se aceptan automáticamente. Siempre puedes cambiar cualquier recibo después.';

  @override
  String peopleCount(int count) {
    return 'Personas · $count';
  }

  @override
  String get joined => 'Unido';

  @override
  String get invited => 'Invitado';

  @override
  String get removeAccess => 'Quitar acceso';

  @override
  String get autoAccept => 'Aceptar sus recibos automáticamente';

  @override
  String get autoAcceptOn => 'Los recibos nuevos cuentan en tus totales.';

  @override
  String get autoAcceptOff =>
      'Cada recibo nuevo espera tu aprobación. Te enviaremos un correo cuando llegue uno.';

  @override
  String get noInvites => 'Aún no hay invitaciones';

  @override
  String get noInvitesBody =>
      'Cuando alguien te invite a añadir recibos, su cuenta aparecerá aquí. Usa Añadir recibo y elígela en \"Añadir a\".';

  @override
  String get canAddFor => 'Puedes añadir recibos para';

  @override
  String get sentByYou => 'Enviados por ti';

  @override
  String get exportIntro =>
      'Un archivo de Excel con hojas de recibos, artículos, totales mensuales por moneda y categorías.';

  @override
  String get send => 'Enviar';

  @override
  String get exportAndShare => 'Exportar y compartir';

  @override
  String get exportShareNote =>
      'Abre el menú de compartir. Elige cualquier app de correo (Gmail, Proton, Zoho, Mail), Google Drive, Archivos o una app de chat.';

  @override
  String get receiptReading => 'Lectura de recibos';

  @override
  String get money => 'Dinero';

  @override
  String get ratesNotLoaded => 'Los tipos de cambio aún no se han cargado.';

  @override
  String ratesUpdatedAt(String time) {
    return 'Tipos de cambio actualizados $time. Se comprueban cada hora.';
  }

  @override
  String get ratesUpdated => 'Tipos de cambio actualizados.';

  @override
  String get errRates =>
      'No se pudo conectar con el servicio de tipos de cambio.';

  @override
  String get refresh => 'Actualizar';

  @override
  String get data => 'Datos';

  @override
  String get categories => 'Categorías';

  @override
  String get exportToExcel => 'Exportar';

  @override
  String get cloudArchive => 'Archivo en la nube';

  @override
  String get cloudArchiveSub =>
      'Saca del teléfono las imágenes de recibos antiguos';

  @override
  String get account => 'Cuenta';

  @override
  String get localModeNote =>
      'Usas la app sin cuenta. Inicia sesión para invitar a otras personas; tus recibos en este teléfono se conservan.';

  @override
  String get signedIn => 'Sesión iniciada';

  @override
  String get setChangePassword => 'Crear o cambiar contraseña';

  @override
  String get setChangePasswordSub =>
      'La próxima vez inicia sesión con correo y contraseña.';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountSub =>
      'Elimina tu cuenta, los datos compartidos y todo lo de este teléfono.';

  @override
  String get setPassword => 'Crear una contraseña';

  @override
  String get typeAgain => 'Escríbela otra vez';

  @override
  String get errMin8 => 'Usa al menos 8 caracteres.';

  @override
  String get errMismatch => 'No coinciden.';

  @override
  String get passwordSaved => 'Contraseña guardada.';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Se eliminarán tu cuenta, tus invitaciones, los recibos compartidos contigo, las imágenes archivadas y todos los recibos de este teléfono. No se puede deshacer. Exporta antes si quieres una copia.';

  @override
  String get deleteEverything => 'Eliminar todo';

  @override
  String get newCategory => 'Nueva categoría';

  @override
  String get editCategory => 'Editar categoría';

  @override
  String get name => 'Nombre';

  @override
  String archiveConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Archivar $count imágenes?',
      one: '¿Archivar 1 imagen?',
    );
    return '$_temp0';
  }

  @override
  String get archiveConfirmBody =>
      'Cada imagen se sube a tu archivo privado en la nube y se elimina del teléfono cuando queda guardada. Los datos y totales de los recibos se quedan en el teléfono. Puedes restaurar las imágenes cuando quieras.';

  @override
  String get archive => 'Archivar';

  @override
  String archivedNofM(int n, int m) {
    return 'Se archivaron $n de $m imágenes.';
  }

  @override
  String restoredN(int n) {
    return 'Se restauraron $n imágenes en este teléfono.';
  }

  @override
  String get archiveHeadline => 'Libera espacio en tu teléfono';

  @override
  String get archiveIntro =>
      'Mueve las imágenes de recibos de un periodo a un almacenamiento privado en la nube. Los totales y artículos se quedan en el teléfono; las imágenes vuelven cuando las necesites.';

  @override
  String get signInForArchive => 'Inicia sesión para usar el archivo';

  @override
  String get active => 'Activo';

  @override
  String get paidFeature => 'Función de pago';

  @override
  String get archiveActive => 'Tu archivo está activo.';

  @override
  String get archiveInactive =>
      'El archivo aún no está activo en esta cuenta. Aun así puedes restaurar lo que hayas archivado antes.';

  @override
  String get last3Months => 'Últimos 3 meses';

  @override
  String get olderThanYear => 'Más de un año';

  @override
  String get onThisPhone => 'En este teléfono';

  @override
  String imagesSize(int count, String size) {
    return '$count imágenes · $size';
  }

  @override
  String get archiveAndRemove => 'Archivar y quitar del teléfono';

  @override
  String get inTheArchive => 'En el archivo';

  @override
  String imagesNotOnPhone(int count) {
    return '$count imágenes fuera de este teléfono';
  }

  @override
  String get restoreToPhone => 'Restaurar en el teléfono';

  @override
  String get starting => 'Empezando…';

  @override
  String nOfM(int n, int m) {
    return '$n de $m';
  }

  @override
  String get formatLabel => 'Formato';

  @override
  String get includeImages => 'Incluir imágenes de los recibos (ZIP)';

  @override
  String get includeImagesSub =>
      'Cada imagen lleva el nombre de su referencia en el archivo, por ejemplo R-1A2B3C4D.';

  @override
  String get accountMapping => 'Asignación de cuentas';

  @override
  String accountMappingSub(String tool) {
    return 'Asocia las categorías con las cuentas de $tool.';
  }

  @override
  String formatNoteBank(String currency, String tool) {
    return 'Un CSV de extracto bancario en $currency. Clasifica cada línea en $tool después de importar.';
  }

  @override
  String get formatNoteXero =>
      'Un CSV de facturas para Xero (Bills to pay > Import). Una factura por recibo, en su moneda.';

  @override
  String get formatNoteZoho =>
      'Un CSV de gastos para Zoho Books (Gastos > Importar). Revisa las columnas en el paso de asignación.';

  @override
  String formatNoteHolded(String currency) {
    return 'Un libro diario en Excel para Holded (Importar > Libro diario), en $currency. Dos líneas por recibo.';
  }

  @override
  String get formatNoteAlegra =>
      'Un CSV de compras para Alegra. Alegra no publica una plantilla para importar gastos, así que revisa las columnas antes de importar.';

  @override
  String skippedNoRate(int count) {
    return '$count recibos no tenían tipo de cambio y se dejaron fuera.';
  }

  @override
  String missingImages(int count) {
    return '$count imágenes no están en este teléfono y no se incluyeron en el ZIP.';
  }

  @override
  String get accountHint => 'Código o nombre de la cuenta';

  @override
  String get accountHintHolded =>
      'Número y nombre, p. ej. 62900000 Otros servicios';

  @override
  String get paymentAccount => 'Cuenta de pago';

  @override
  String get taxType => 'Tipo de impuesto';

  @override
  String get dateFormatLabel => 'Formato de fecha';

  @override
  String keySavedMasked(String key) {
    return 'Clave guardada: $key';
  }

  @override
  String get keyWorks => 'La clave funciona.';

  @override
  String keyRejected(String provider) {
    return '$provider rechazó esta clave. Revísala y pégala de nuevo.';
  }

  @override
  String get keyUnchecked => 'Clave guardada. No se pudo comprobar ahora.';

  @override
  String get testKey => 'Probar clave';

  @override
  String get choosePhotos => 'Elegir fotos o capturas';

  @override
  String get importFiles => 'Importar PDF o archivos';

  @override
  String readingNofM(int n, int m) {
    return 'Leyendo $n de $m…';
  }

  @override
  String readCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se leyeron $count recibos.',
      one: 'Se leyó 1 recibo.',
    );
    return '$_temp0';
  }

  @override
  String needCheckCount(int count) {
    return '$count necesitan revisión.';
  }

  @override
  String failedCount(int count) {
    return '$count no se pudieron leer.';
  }

  @override
  String get takeAnotherTitle => '¿Hacer otra foto?';

  @override
  String get takeAnotherBody =>
      'Añade el siguiente recibo o pulsa Listo para empezar a leer.';

  @override
  String get takeAnother => 'Hacer otra';

  @override
  String get done => 'Listo';

  @override
  String sentCountTo(int count, String email) {
    return 'Se enviaron $count a $email.';
  }

  @override
  String get exportSub => 'Excel, Xero, QuickBooks y otras apps contables';

  @override
  String get needsApproval => 'Necesita tu aprobación';

  @override
  String get pdfPreviewNote =>
      'Es un PDF. Apruébalo para leerlo y ábrelo desde Recibos.';

  @override
  String get peopleOwnAccount =>
      'Las personas que invitas solo añaden recibos a tu cuenta. No pueden ver tus recibos ni invitar a nadie más.';

  @override
  String get history => 'Historial';

  @override
  String get historyEntered => 'Registrado';

  @override
  String get historyApproved => 'Aprobado';

  @override
  String get historyRejected => 'Rechazado';

  @override
  String get historyEdited => 'Última edición';

  @override
  String get historyYou => 'tú';

  @override
  String get historyAuto => 'Automáticamente';

  @override
  String secondaryNoInvite(String owner) {
    return 'Te invitaron a la cuenta de $owner, así que no puedes invitar a nadie. Solo el titular de la cuenta puede hacerlo.';
  }

  @override
  String get backToSignIn => 'Volver a iniciar sesión';

  @override
  String notYouSignOut(String email) {
    return '¿No eres $email? Cerrar sesión';
  }

  @override
  String sentForApproval(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se enviaron $count a $email para su aprobación.',
      one: 'Enviado a $email para su aprobación.',
    );
    return '$_temp0';
  }

  @override
  String sentAccepted(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count a los recibos de $email.',
      one: 'Añadido a los recibos de $email.',
    );
    return '$_temp0';
  }

  @override
  String get addToOwnerHint => 'Se le envía. Lo verá como añadido por ti.';

  @override
  String get addToMineHint =>
      'Se queda en este teléfono, en tus propios recibos.';

  @override
  String get invoiceNumber => 'N.º de factura';

  @override
  String get discountBeforeTax => 'Descuento antes de impuestos';

  @override
  String get discountBeforeTaxHint =>
      'Actívalo si los impuestos y el cargo por servicio se calcularon sobre el importe con descuento.';

  @override
  String get backUp => 'Copia de seguridad';

  @override
  String get backupSubject => 'Copia de seguridad de recibos';

  @override
  String get backupSaved =>
      'Copia creada. Guarda el archivo en un lugar seguro, como Drive o el correo.';

  @override
  String backupFailed(String error) {
    return 'No se pudo crear la copia. $error';
  }

  @override
  String get backupNever => 'Sin copia. Desinstalar la app borra tus recibos.';

  @override
  String backupLast(String date) {
    return 'Última copia: $date. Guarda recibos e imágenes en un archivo.';
  }

  @override
  String get restore => 'Restaurar';

  @override
  String get restoreSub =>
      'Añade recibos desde una copia. Los que ya están se conservan.';

  @override
  String restoreDone(int added, int skipped) {
    return 'Se restauraron $added recibos ($skipped ya estaban).';
  }

  @override
  String restoreFailed(String error) {
    return 'No se pudo restaurar. $error';
  }

  @override
  String get backupReminderTitle => 'Haz una copia de tus recibos';

  @override
  String get backupReminderBody =>
      'Solo están en este teléfono. Sin copia, desinstalar la app o perder el teléfono los borra.';

  @override
  String get storage => 'Almacenamiento';

  @override
  String get whereReceiptsLive => 'Dónde se guardan tus recibos';

  @override
  String get storagePhone => 'En este teléfono (gratis)';

  @override
  String get storagePhoneBody =>
      'Nada sale de tu teléfono. Haz una copia en un archivo para cambiar de teléfono.';

  @override
  String get storageCloud => 'Nube (de pago)';

  @override
  String get storageCloudBody =>
      'Recibos e imágenes se sincronizan en cada teléfono donde inicies sesión. Desde 2,99 US\$ al mes.';

  @override
  String get storageCloudSignIn => 'Inicia sesión para usar la nube.';

  @override
  String get cloudPlans => 'Planes de nube';

  @override
  String get cloudChangePlan => 'Tu plan';

  @override
  String cloudTier(int gb) {
    return 'Nube $gb GB';
  }

  @override
  String perMonth(String price) {
    return '$price al mes';
  }

  @override
  String get subscribe => 'Suscribirse';

  @override
  String get upgrade => 'Mejorar';

  @override
  String get downgrade => 'Bajar de plan';

  @override
  String get currentPlan => 'Actual';

  @override
  String get downgradeNote =>
      'Bajar de plan empieza en la próxima renovación. Si entonces superas 5 GB, no se borra nada, pero se pausan las subidas nuevas.';

  @override
  String get storeUnavailable =>
      'La tienda no está disponible ahora. Inténtalo más tarde.';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get manageSubscription => 'Gestionar suscripción';

  @override
  String get manageSubscriptionSub =>
      'Cancélala o cámbiala en App Store o Google Play.';

  @override
  String get cloudUsageTitle => 'Almacenamiento en la nube';

  @override
  String cloudUsage(String used, String total) {
    return '$used de $total usados';
  }

  @override
  String get cloudNearlyFull =>
      'Tu nube está casi llena. Pasa a 20 GB para seguir sincronizando imágenes.';

  @override
  String get cloudFull =>
      'Tu nube está llena. Las imágenes nuevas se quedan en el teléfono hasta que mejores el plan o liberes espacio.';

  @override
  String get cloudPickPlan => 'Primero elige un plan de nube abajo.';

  @override
  String get cloudActive => 'La nube está activa. Sincronizando tus recibos…';

  @override
  String get cloudSynced => 'Recibos sincronizados.';

  @override
  String cloudSyncFailed(String error) {
    return 'No se pudo sincronizar. $error';
  }

  @override
  String get purchasePending =>
      'Compra pendiente. La nube se activará cuando la tienda la confirme.';

  @override
  String purchaseFailed(String error) {
    return 'La compra no se completó. $error';
  }

  @override
  String get cloudOffTitle => '¿Guardar los recibos solo en este teléfono?';

  @override
  String get cloudOffBody =>
      'Primero se descargan a este teléfono las imágenes que solo están en la nube. Después se borra la copia en la nube y los demás teléfonos dejan de sincronizar. Tu suscripción no se cancela: hazlo en Gestionar suscripción.';

  @override
  String get cloudOffConfirm => 'Borrar copia en la nube';

  @override
  String get cloudOffDone =>
      'Ahora los recibos se guardan solo en este teléfono. Recuerda hacer copias.';

  @override
  String get cloudLapsedTitle => 'Tu plan de nube ha terminado';

  @override
  String get cloudLapsedBody =>
      'La sincronización se ha detenido. Tus recibos en este teléfono están a salvo. La copia en la nube se borra 30 días después del fin del plan: renueva o haz una copia en un archivo.';

  @override
  String get promoCode => 'Código promocional';

  @override
  String get promoCodeSub => '¿Tienes un código para la nube? Canjéalo aquí.';

  @override
  String get redeem => 'Canjear';

  @override
  String promoRedeemed(String date) {
    return 'Código canjeado. Tienes la nube hasta el $date.';
  }

  @override
  String get storageCloudBodyPromo =>
      'Recibos e imágenes se sincronizan en cada teléfono donde inicies sesión. Disponible con código promocional.';

  @override
  String get cloudNeedsCode =>
      'Canjea un código promocional abajo para activar la nube.';

  @override
  String get cloudByInvitation => 'La nube aún no está activa en esta cuenta.';
}
