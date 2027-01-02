// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Atrás';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonDone => 'Hecho';

  @override
  String get commonMenu => 'Menú';

  @override
  String get commonCloseMenu => 'Cerrar menú';

  @override
  String get commonShowPassword => 'Mostrar contraseña';

  @override
  String get commonHidePassword => 'Ocultar contraseña';

  @override
  String get commonSelectedNotes => 'Notas seleccionadas';

  @override
  String get commonPlay => 'Reproducir';

  @override
  String get commonPause => 'Pausar';

  @override
  String commonPlayItem(String name) {
    return 'Reproducir $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Pausar $name';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, habilitado';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, deshabilitado';
  }

  @override
  String get formOffline =>
      'Estás sin conexión. Conéctate a internet para continuar.';

  @override
  String get linkInvalid => 'Enlace no válido';

  @override
  String get linkCantOpen => 'No se ha podido abrir el enlace';

  @override
  String get densityDefault => 'Por defecto';

  @override
  String get densityCompact => 'Compacto';

  @override
  String get noteFontSans => 'Sans';

  @override
  String get noteFontSerif => 'Serif';

  @override
  String get noteFontMono => 'Mono';

  @override
  String get textSizeSmall => 'Pequeño';

  @override
  String get textSizeDefault => 'Por defecto';

  @override
  String get textSizeLarge => 'Grande';

  @override
  String get errorOffline => 'Sin conexión a internet.';

  @override
  String get errorTimeout => 'El servidor ha tardado demasiado en responder.';

  @override
  String get errorCertificate => 'El certificado del servidor no es válido.';

  @override
  String get errorCancelled => 'La petición se ha cancelado.';

  @override
  String get errorSignInAgain => 'Vuelve a iniciar sesión para continuar.';

  @override
  String get errorForbidden => 'No tienes permiso para hacer eso.';

  @override
  String get errorNotFound => 'No se ha podido encontrar el elemento.';

  @override
  String get errorIncompatible =>
      'Esta aplicación y tu servidor son incompatibles. Actualízalos para continuar.';

  @override
  String get errorCheckInput => 'Comprueba la información que has introducido.';

  @override
  String get errorGeneric => 'Algo ha ido mal. Inténtalo de nuevo.';

  @override
  String get errorServer =>
      'Ha habido un problema en el servidor. Inténtalo de nuevo más tarde.';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonSaving => 'Guardando…';

  @override
  String get commonUndo => 'Deshacer';

  @override
  String get fieldName => 'Nombre';

  @override
  String get fieldNameHint => 'Tu nombre';

  @override
  String get fieldEmail => 'Correo electrónico';

  @override
  String get fieldEmailHint => 'tu@ejemplo.com';

  @override
  String get fieldPassword => 'Contraseña';

  @override
  String get fieldCurrentPassword => 'Contraseña actual';

  @override
  String get fieldNewPassword => 'Contraseña nueva';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Al menos $count caracteres.',
      many: 'Al menos $count caracteres.',
      one: 'Al menos 1 carácter.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Introduce tu nombre.';

  @override
  String get authEnterEmail => 'Introduce tu dirección de correo electrónico.';

  @override
  String get authEnterValidEmail =>
      'Introduce una dirección de correo electrónico válida.';

  @override
  String get authEnterPassword => 'Introduce tu contraseña.';

  @override
  String get authEnterCurrentPassword => 'Introduce tu contraseña actual.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usa al menos $count caracteres.',
      many: 'Usa al menos $count caracteres.',
      one: 'Usa al menos 1 carácter.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials =>
      'Correo electrónico o contraseña incorrectos.';

  @override
  String get authPasswordless =>
      'Esta cuenta no tiene contraseña. Inicia sesión con tu proveedor.';

  @override
  String get authPendingApproval =>
      'Tu cuenta está pendiente de aprobación por un administrador.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'El inicio de sesión con correo electrónico y contraseña está deshabilitado. Inicia sesión con $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'El registro con correo electrónico y contraseña está deshabilitado. Regístrate con $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'El inicio de sesión con correo electrónico y contraseña está deshabilitado en este servidor.';

  @override
  String get authPasswordSignUpOffHere =>
      'El registro con correo electrónico y contraseña está deshabilitado en este servidor.';

  @override
  String get authRegistrationClosed =>
      'Este servidor no acepta cuentas nuevas.';

  @override
  String get authEmailTaken =>
      'Ya existe una cuenta con este correo electrónico.';

  @override
  String get authLastAdmin =>
      'Eres el único administrador de este servidor. Nombra antes a otro administrador.';

  @override
  String get authWrongCurrentPassword => 'La contraseña actual es incorrecta.';

  @override
  String get authSamePassword =>
      'La nueva contraseña debe ser diferente de la actual.';

  @override
  String get authUnreachable =>
      'No se ha podido establecer conexión con tu servidor. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get authProviderNotSetUp =>
      'El inicio de sesión con un proveedor no está habilitado en este servidor.';

  @override
  String get authProviderFailed =>
      'No se ha podido iniciar sesión con tu proveedor. Inténtalo de nuevo.';

  @override
  String authProviderFailedWith(String detail) {
    return 'No se ha podido iniciar sesión con tu proveedor: $detail';
  }

  @override
  String get authSignIn => 'Iniciar sesión';

  @override
  String get authSigningIn => 'Iniciando sesión…';

  @override
  String authContinueWith(String provider) {
    return 'Continuar con $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return 'Abriendo $provider…';
  }

  @override
  String get authWelcomeBack => 'Bienvenido de nuevo';

  @override
  String get authSignInToAnchor => 'Inicia sesión para continuar a Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Inicia sesión en $server';
  }

  @override
  String get authOfflineSignIn =>
      'Estás sin conexión. Conéctate a internet para iniciar sesión.';

  @override
  String get authNewToAnchor => '¿Nuevo en Anchor?';

  @override
  String get authCreateAnAccount => 'Crear una cuenta';

  @override
  String get authOr => 'o';

  @override
  String get authCreateAccount => 'Crear cuenta';

  @override
  String get authCreatingAccount => 'Creando cuenta…';

  @override
  String get authCreateYourAccount => 'Crea tu cuenta';

  @override
  String get authApprovalNeeded =>
      'Las cuentas nuevas necesitan aprobación por parte de un administrador antes de iniciar sesión.';

  @override
  String get authRegisterSubtitle => 'Empieza a apuntar tus ideas.';

  @override
  String get authAlreadyHaveAccount => '¿Ya tienes una cuenta?';

  @override
  String authWelcomeName(String name) {
    return 'Bienvenido a Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Esperando aprobación';

  @override
  String get authWaitingMessage =>
      'Un administrador debe aprobar tu cuenta para que puedas iniciar sesión.';

  @override
  String get authBackToSignIn => 'Volver al inicio de sesión';

  @override
  String get authTwoFactorTitle => 'Comprueba tu aplicación de autenticación';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Introduce el código de 6 dígitos para $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Introduce el código de 6 dígitos de tu aplicación de autenticación.';

  @override
  String get authTwoFactorCodeLabel => 'Código de autenticación';

  @override
  String get authVerify => 'Verificar';

  @override
  String get authVerifying => 'Verificando…';

  @override
  String get authUseRecoveryCode => 'Usar un código de recuperación';

  @override
  String get authUseAuthenticatorCode => 'Usar un código de autenticación';

  @override
  String get authRecoveryTitle => 'Usar un código de recuperación';

  @override
  String get authRecoverySubtitle =>
      'Introduce uno de los códigos que guardaste cuando habilitaste la autenticación de doble factor. Cada código funciona una sola vez.';

  @override
  String get fieldRecoveryCode => 'Código de recuperación';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Introduce el código de 6 dígitos.';

  @override
  String get authEnterRecoveryCode => 'Introduce un código de recuperación.';

  @override
  String get authCodeIncorrect =>
      'El código no ha funcionado. Verifícalo e inténtalo de nuevo.';

  @override
  String get authRecoveryCodeIncorrect =>
      'El código de recuperación no ha funcionado. Verifícalo e inténtalo de nuevo.';

  @override
  String get authTwoFactorUnavailable =>
      'La autenticación de doble factor está habilitada en tu cuenta, pero el servidor no puede comprobar los códigos en este momento. Pregunta a un administrador.';

  @override
  String get twoFactorRequiredByAdmin =>
      'El administrador requiere la autenticación de doble factor, así que debe permanecer habilitada.';

  @override
  String get twoFactorSetupEnded =>
      'Esa configuración ha terminado. Empieza de nuevo.';

  @override
  String get authCodeExpired =>
      'El inicio de sesión ha tardado demasiado. Inicia sesión de nuevo.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other:
          'Demasiados códigos incorrectos. Inténtalo de nuevo en $minutes minutos.',
      many:
          'Demasiados códigos incorrectos. Inténtalo de nuevo en $minutes minutos.',
      one: 'Demasiados códigos incorrectos. Inténtalo de nuevo en 1 minuto.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeOffline =>
      'Estás sin conexión. Conéctate a internet para verificar tu código.';

  @override
  String get twoFactorTitle => 'Autenticación de doble factor';

  @override
  String get twoFactorHelp =>
      'Pide un código a una aplicación de autenticación cada vez que inicies sesión con tu contraseña.';

  @override
  String get twoFactorApp => 'Aplicación de autenticación';

  @override
  String get twoFactorOn => 'Habilitado';

  @override
  String get twoFactorOff => 'Deshabilitado';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Habilitado el $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Nunca usado';

  @override
  String get twoFactorLastUsedToday => 'Usado hoy por última vez';

  @override
  String get twoFactorLastUsedYesterday => 'Usado ayer por última vez';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Usado por última vez el $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Códigos de recuperación';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Usa uno si pierdes acceso a tu aplicación de autenticación.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return '$count de $total restante(s)';
  }

  @override
  String get twoFactorRequiredNotice =>
      'El administrador requiere la autenticación de doble factor. Habilítala para seguir iniciando sesión.';

  @override
  String get twoFactorSetUp => 'Configurar';

  @override
  String get twoFactorReplace => 'Reemplazar aplicación de autenticación';

  @override
  String get twoFactorNewCodes => 'Obtener nuevos códigos de recuperación';

  @override
  String get twoFactorTurnOff => 'Deshabilitar doble factor';

  @override
  String get twoFactorLoadFailed =>
      'No se ha podido cargar tu configuración de autenticación de doble factor.';

  @override
  String get twoFactorOffline =>
      'Estás sin conexión. Conéctate a internet para cambiar la autenticación de doble factor.';

  @override
  String get twoFactorUnavailable =>
      'La autenticación de doble factor no está disponible en este servidor.';

  @override
  String get twoFactorTurnOnTitle => 'Habilitar doble factor';

  @override
  String get twoFactorPasswordHint => 'Introduce tu contraseña para continuar.';

  @override
  String get twoFactorReplaceTitle => 'Reemplazar aplicación de autenticación';

  @override
  String get twoFactorReplaceHint =>
      'Introduce tu contraseña y un código de tu aplicación actual. La aplicación antigua dejará de funcionar cuando la nueva esté configurada.';

  @override
  String get twoFactorTurnOffTitle => 'Deshabilitar doble factor';

  @override
  String get twoFactorTurnOffText =>
      'Iniciarás sesión solo con tu contraseña. Tus códigos de recuperación dejarán de funcionar.';

  @override
  String get twoFactorNewCodesTitle => 'Nuevos códigos de recuperación';

  @override
  String get twoFactorNewCodesText =>
      'Tus códigos antiguos dejarán de funcionar en cuanto obtengas otros nuevos.';

  @override
  String get twoFactorContinue => 'Continuar';

  @override
  String get twoFactorChecking => 'Comprobando…';

  @override
  String get twoFactorTurningOff => 'Deshabilitando…';

  @override
  String get twoFactorGettingCodes => 'Obteniendo códigos…';

  @override
  String get twoFactorTurnedOff =>
      'Autenticación de doble factor deshabilitada';

  @override
  String get twoFactorSetupTitle => 'Configurar autenticador';

  @override
  String get twoFactorSetupText =>
      'Tu aplicación de autenticación mostrará un código nuevo cada 30 segundos.';

  @override
  String get twoFactorEnrollText =>
      'El administrador lo requiere para seguir usando Anchor. Solo lleva un minuto.';

  @override
  String get twoFactorSetupLoadFailed =>
      'No se ha podido iniciar la configuración.';

  @override
  String get twoFactorAddToApp =>
      'Añade Anchor a tu aplicación de autenticación';

  @override
  String get twoFactorOpenApp => 'Abrir aplicación de autenticación';

  @override
  String get twoFactorNoApp =>
      'No se ha abierto ninguna aplicación de autenticación. Introduce la clave en tu aplicación.';

  @override
  String get twoFactorOrEnterKey => 'O introduce esta clave en la aplicación';

  @override
  String get twoFactorCopyKey => 'Copiar clave';

  @override
  String get twoFactorKeyCopied => 'Clave copiada';

  @override
  String get twoFactorEnterCode =>
      'Después introduce el código de 6 dígitos que se muestra';

  @override
  String get twoFactorSignsOutOthers =>
      'Al habilitarlo se cerrará la sesión en todos tus demás dispositivos.';

  @override
  String get twoFactorTurnOn => 'Habilitar';

  @override
  String get twoFactorTurningOn => 'Habilitando…';

  @override
  String get twoFactorCodesTitle => 'Guarda tus códigos de recuperación';

  @override
  String get twoFactorCodesIntro =>
      'Si pierdes tu dispositivo, cada uno de estos códigos te permite acceder una sola vez.';

  @override
  String get twoFactorCodesReplaced =>
      'Estos códigos sustituyen a los anteriores. Cada uno te permite acceder una sola vez.';

  @override
  String get twoFactorCodesShownOnce => 'No se volverán a mostrar.';

  @override
  String get twoFactorCodesCopied => 'Códigos copiados';

  @override
  String get twoFactorCodesShare => 'Compartir';

  @override
  String get twoFactorCodesSaved =>
      'He guardado estos códigos en un lugar seguro';

  @override
  String get twoFactorCodesFileTitle => 'Códigos de recuperación de Anchor';

  @override
  String get twoFactorCodesFileHint =>
      'Cada código funciona una sola vez. Guárdalos en un lugar seguro.';

  @override
  String get authProviderEmailUnverified =>
      'Tu proveedor de inicio de sesión no ha verificado esta dirección de correo electrónico, por lo que no puede iniciar sesión en la cuenta que la utiliza. Verifícala o inicia sesión con tu correo y contraseña.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Esta dirección de correo electrónico ya está vinculada a otra cuenta en tu proveedor de inicio de sesión.';

  @override
  String get deleteAccountTitle => 'Eliminar cuenta';

  @override
  String get deleteAccountWarning => 'Esta acción no se puede deshacer.';

  @override
  String get deleteAccountMessage =>
      'Tu cuenta, tus notas, tus etiquetas, tus adjuntos y tus recordatorios se eliminarán permanentemente de este servidor. Las notas que has compartido no estarán disponibles para otras personas.';

  @override
  String get deleteAccountExport =>
      'Para mantener una copia de tus notas, expórtalas primero desde la configuración en la web.';

  @override
  String get deleteAccountPasswordHelp =>
      'Introduce tu contraseña para confirmar.';

  @override
  String get deleteAccountConfirm => 'Eliminar cuenta';

  @override
  String get deleteAccountDeleting => 'Eliminando…';

  @override
  String get deleteAccountDone => 'Cuenta eliminada';

  @override
  String get deleteAccountOffline =>
      'Estás sin conexión. Conéctate a internet para eliminar tu cuenta.';

  @override
  String get deleteAccountDialogTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountDialogMessage =>
      'Tu cuenta y tus notas se eliminarán permanentemente de este servidor.';

  @override
  String get passwordTitle => 'Contraseña';

  @override
  String get passwordChange => 'Cambiar contraseña';

  @override
  String get passwordChanging => 'Cambiando…';

  @override
  String get passwordChanged =>
      'Contraseña cambiada. Se ha cerrado sesión en tus otros dispositivos.';

  @override
  String get passwordOffline =>
      'Estás sin conexión. Conéctate a internet para cambiar tu contraseña.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileSaved => 'Perfil guardado';

  @override
  String get profileOffline =>
      'Estás sin conexión. Conéctate a internet para cambiar tu perfil.';

  @override
  String get profilePhoto => 'Foto de perfil';

  @override
  String get profilePhotoVisible =>
      'Las personas con las que compartes notas pueden verla.';

  @override
  String get profileTakePhoto => 'Hacer foto';

  @override
  String get profileChoosePhoto => 'Elegir foto';

  @override
  String get profileRemovePhoto => 'Eliminar foto';

  @override
  String get profilePhotoUpdated => 'Foto actualizada';

  @override
  String get profilePhotoUpdateFailed => 'No se ha podido actualizar tu foto';

  @override
  String get profilePhotoRemoved => 'Foto eliminada';

  @override
  String get profilePhotoRemoveFailed => 'No se ha podido eliminar tu foto';

  @override
  String get profileEmailAdminOnly =>
      'Solo un administrador puede cambiar tu dirección de correo electrónico.';

  @override
  String get profileChangePhoto => 'Cambiar foto de perfil';

  @override
  String get commonContinue => 'Continuar';

  @override
  String commonExpandedItem(String label) {
    return '$label, desplegado';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, contraído';
  }

  @override
  String get serverTitle => 'Servidor';

  @override
  String get serverWelcome => 'Bienvenido a Anchor';

  @override
  String get serverSubtitle =>
      'Introduce la dirección de tu servidor para empezar.';

  @override
  String get serverAddress => 'Dirección del servidor';

  @override
  String get serverAddressHint => 'notas.ejemplo.com';

  @override
  String get serverConnecting => 'Conectando…';

  @override
  String get serverAdvanced => 'Avanzado';

  @override
  String get serverSelfSigned => 'Permitir certificados autofirmados';

  @override
  String get serverSelfSignedWarning =>
      'Úsalo solo con un servidor que gestiones tú. Anchor no puede verificar su identidad.';

  @override
  String get serverCustomHeaders => 'Cabeceras personalizadas';

  @override
  String get serverCustomHeadersHint =>
      'Enviadas en cada petición. Para un proxy delante de tu servidor, como Cloudflare Access.';

  @override
  String get serverAddHeader => 'Añadir cabecera';

  @override
  String get serverRemoveHeader => 'Eliminar cabecera';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Eliminar $name';
  }

  @override
  String get serverHeaderRemoved => 'Cabecera eliminada';

  @override
  String get serverHeaderNameLabel => 'Nombre de la cabecera';

  @override
  String get serverHeaderValueLabel => 'Valor de la cabecera';

  @override
  String get serverShowHeaderValue => 'Mostrar valor';

  @override
  String get serverHideHeaderValue => 'Ocultar valor';

  @override
  String get serverHeaderNameHint => 'Nombre';

  @override
  String get serverHeaderValueHint => 'Valor';

  @override
  String serverHeaderLimit(int max) {
    return 'Hasta $max cabeceras.';
  }

  @override
  String get serverHeaderMissingName => 'Introduce el nombre de una cabecera.';

  @override
  String get serverHeaderInvalidName =>
      'Introduce un nombre de cabecera válido.';

  @override
  String get serverHeaderInvalidValue =>
      'Introduce un valor de cabecera válido.';

  @override
  String get serverHeaderReserved => 'Anchor establece esta cabecera.';

  @override
  String get serverHeaderDuplicate => 'Esta cabecera ya está añadida.';

  @override
  String get serverSelfHosted => 'Anchor requiere un servidor autoalojado.';

  @override
  String get serverEnterAddress => 'Introduce una dirección de servidor.';

  @override
  String get serverEnterValidAddress =>
      'Introduce una dirección de servidor válida.';

  @override
  String get serverConnectFailed =>
      'No se ha podido establecer conexión con el servidor. Inténtalo de nuevo.';

  @override
  String serverNotAnchor(String host) {
    return '$host no es un servidor de Anchor. Verifica la dirección.';
  }

  @override
  String serverUntrusted(String host) {
    return 'No se ha podido verificar el certificado de $host. Si es autofirmado, habilita Permitir certificados autofirmados en Avanzado.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return 'No se ha podido establecer conexión con $host. Verifica la dirección, o añade http:// si tu servidor no usa https.';
  }

  @override
  String serverUnreachable(String host) {
    return 'No se ha podido establecer conexión con $host. Verifica la dirección y tu conexión.';
  }

  @override
  String get serverConnectAnyway => 'Conectar de todas formas';

  @override
  String serverLinkLabel(String host) {
    return 'Servidor $host. Cambiar servidor';
  }

  @override
  String get commonMore => 'Más';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonSelect => 'Seleccionar';

  @override
  String get commonSelectAll => 'Seleccionar todo';

  @override
  String get commonDeselectAll => 'Deseleccionar todo';

  @override
  String get commonStopSelecting => 'Dejar de seleccionar';

  @override
  String commonSelectedCount(int count) {
    return '$count seleccionado(s)';
  }

  @override
  String get settingsTitle => 'Configuración';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Perfil';
  }

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsDensity => 'Densidad';

  @override
  String get settingsDensityHelp =>
      'Compacto muestra más notas en la pantalla.';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeAutomatic => 'Automático';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsFont => 'Fuente';

  @override
  String get settingsTextSize => 'Tamaño del texto';

  @override
  String get settingsMoveChecked => 'Mover los elementos marcados abajo';

  @override
  String get settingsMoveCheckedHelp =>
      'Los elementos marcados se mueven debajo de los que están sin marcar.';

  @override
  String get settingsPreviewTitle => 'Fin de semana en Lisboa';

  @override
  String get settingsPreviewText =>
      'Viaja ligero. Las colinas son empinadas y los tranvías se llenan antes de las nueve.';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsPassword => 'Contraseña';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Tu contraseña está gestionada por $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Tu contraseña está gestionada por tu proveedor de inicio de sesión.';

  @override
  String get settingsSignOut => 'Cerrar sesión';

  @override
  String get settingsDeleteAccount => 'Eliminar cuenta';

  @override
  String get settingsSigningOut => 'Cerrando sesión…';

  @override
  String get settingsSignOutTitle => '¿Cerrar sesión?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count cambios aún no se han sincronizado. Permanecen en este dispositivo y se sincronizarán cuando vuelvas a iniciar sesión.',
      many:
          '$count cambios aún no se han sincronizado. Permanecen en este dispositivo y se sincronizarán cuando vuelvas a iniciar sesión.',
      one:
          '1 cambio aún no se ha sincronizado. Permanece en este dispositivo y se sincronizará cuando vuelvas a iniciar sesión.',
      zero:
          'Tus notas permanecen en este dispositivo y se volverán a sincronizar cuando inicies sesión.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Ayuda';

  @override
  String get settingsLogs => 'Registros';

  @override
  String get settingsLogsHelp =>
      'Detalles de actividad para la solución de problemas';

  @override
  String get settingsGitHub => 'GitHub';

  @override
  String get settingsGitHubHelp => 'Código fuente, lanzamientos y errores';

  @override
  String get settingsDiscord => 'Discord';

  @override
  String get settingsDiscordHelp => 'Haz preguntas y comparte ideas';

  @override
  String get settingsSupport => 'Apoyar a Anchor';

  @override
  String get settingsSupportHelp => 'Invita a un café al desarrollador';

  @override
  String get settingsOffline =>
      'Sin conexión. Los cambios se guardan en este dispositivo.';

  @override
  String settingsSyncPaused(String reason) {
    return 'La sincronización está pausada. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return 'No se puede establecer conexión con $host';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Conectado a $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Conectado a $host · Servidor $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Tus pensamientos, seguros.';

  @override
  String get logsTitle => 'Registros';

  @override
  String get logsMenuHelp =>
      'Copiar y Guardar también incluyen sesiones anteriores.';

  @override
  String get logsCopyAll => 'Copiar todo';

  @override
  String get logsSaveToFile => 'Guardar en un archivo';

  @override
  String get logsClear => 'Limpiar registros';

  @override
  String get logsCopiedAll =>
      'Registros copiados, incluidas las sesiones anteriores';

  @override
  String get logsCopiedNewest =>
      'Registros más recientes copiados. Guárdalos en un archivo para obtenerlos todos.';

  @override
  String get logsClearTitle => '¿Limpiar registros?';

  @override
  String get logsClearMessage =>
      'Todos los registros de este dispositivo se eliminarán. Esta acción no se puede deshacer.';

  @override
  String get logsCleared => 'Registros borrados';

  @override
  String get logsSaveDialog => 'Guardar registros';

  @override
  String logsSaved(String name) {
    return 'Se ha guardado $name';
  }

  @override
  String get logsSaveFailed => 'No se han podido guardar los registros';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registros copiados',
      many: '$count registros copiados',
      one: '1 registro copiado',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Seleccionar registros';

  @override
  String get logsSearch => 'Buscar registros';

  @override
  String get logsSelected => 'Registros seleccionados';

  @override
  String get logsLevel => 'Nivel de registro';

  @override
  String get logsAll => 'Todos';

  @override
  String get logsErrors => 'Errores';

  @override
  String get logsWarnings => 'Avisos';

  @override
  String get logsInfo => 'Información';

  @override
  String get logsDebug => 'Depuración';

  @override
  String get logsSessionNote =>
      'Mostrando solo esta sesión. Copiar y Guardar también incluyen sesiones anteriores.';

  @override
  String get logsNoMatches => 'No se han encontrado registros coincidentes';

  @override
  String get logsNoMatchesHelp =>
      'Prueba otra palabra o muestra todos los niveles.';

  @override
  String get logsEmpty => 'No hay registros aún';

  @override
  String get logsEmptyHelp => 'La actividad de esta sesión aparece aquí.';

  @override
  String get logLevelError => 'Error';

  @override
  String get logLevelWarning => 'Aviso';

  @override
  String get logLevelInfo => 'Información';

  @override
  String get logLevelDebug => 'Depuración';

  @override
  String get commonToday => 'Hoy';

  @override
  String get commonTomorrow => 'Mañana';

  @override
  String get commonNotNow => 'Ahora no';

  @override
  String get commonLater => 'Más tarde';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpenSettings => 'Abrir la configuración';

  @override
  String get reminderTitle => 'Recordatorio';

  @override
  String get reminderSheetSubtitle =>
      'Recibirás una notificación en este dispositivo.';

  @override
  String reminderDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String reminderWithRepeat(String when, String repeat) {
    return '$when · $repeat';
  }

  @override
  String reminderSpoken(String when) {
    return 'Recordatorio: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Recordatorio pendiente: $when';
  }

  @override
  String get reminderLaterToday => 'A lo largo del día';

  @override
  String get reminderNextWeek => 'La semana que viene';

  @override
  String get reminderNone => 'Sin recordatorio';

  @override
  String get reminderPickTime => 'Selecciona una fecha y una hora';

  @override
  String get reminderTimePassed => 'Esta hora ya ha pasado';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count minutos',
      many: 'En $count minutos',
      one: 'En 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count horas',
      many: 'En $count horas',
      one: 'En 1 hora',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En $count días',
      many: 'En $count días',
      one: 'En 1 día',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Se repite cada día';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Se repite cada $weekday';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Se repite cada mes el día $day';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Se repite cada mes el día $day o el último día';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Se repite cada año el $date';
  }

  @override
  String get repeatOnce => 'Una vez';

  @override
  String get repeatDaily => 'Diario';

  @override
  String get repeatWeekly => 'Semanal';

  @override
  String get repeatMonthly => 'Mensual';

  @override
  String get repeatYearly => 'Anual';

  @override
  String get reminderWhen => 'Cuándo';

  @override
  String get reminderPickDate => 'Selecciona una fecha';

  @override
  String get reminderDate => 'Fecha';

  @override
  String get reminderTime => 'Hora';

  @override
  String get reminderRepeat => 'Repetir';

  @override
  String get reminderRemove => 'Eliminar';

  @override
  String get reminderSetFailed => 'No se ha podido establecer el recordatorio';

  @override
  String get reminderNotifyTitle => '¿Permitir notificaciones?';

  @override
  String get reminderNotifyMessage =>
      'Anchor necesita permiso para enviar notificaciones y que tus recordatorios suenen en este dispositivo.';

  @override
  String get reminderExactTitle => '¿Permitir alarmas exactas?';

  @override
  String get reminderExactMessage =>
      'Es posible que Android retrase los recordatorios para ahorrar batería. Permite las alarmas exactas para que suenen a tiempo.';

  @override
  String get reminderNotificationsOff =>
      'Las notificaciones están deshabilitadas. Habilítalas en la configuración de tu dispositivo.';

  @override
  String get monthPrevious => 'Mes anterior';

  @override
  String get monthNext => 'Mes siguiente';

  @override
  String get reminderChannelName => 'Recordatorios';

  @override
  String get reminderChannelDescription =>
      'Recordatorios que estableces en tus notas';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      many: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Etiquetas';

  @override
  String get tagNotesTitle => 'Etiquetar notas';

  @override
  String get tagSaveFailed => 'No se ha podido guardar la etiqueta';

  @override
  String get tagUpdateFailed => 'No se han podido actualizar las etiquetas';

  @override
  String tagNameTaken(String name) {
    return 'Ya existe una etiqueta llamada “$name”.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Crear “$name”';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, añadida';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, no añadida';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, añadida a algunas notas';
  }

  @override
  String get tagSearchOrCreate => 'Busca o crea una etiqueta';

  @override
  String get tagsEmpty =>
      'No hay etiquetas aún. Escribe un nombre para crear una.';

  @override
  String tagSheetLabel(String name) {
    return 'Etiqueta $name';
  }

  @override
  String get tagColor => 'Color';

  @override
  String get tagRename => 'Renombrar etiqueta';

  @override
  String get tagDelete => 'Eliminar etiqueta';

  @override
  String tagDeleteTitle(String name) {
    return '¿Eliminar etiqueta “$name”?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La etiqueta se eliminará de $count notas. Tus notas no se eliminarán.',
      many:
          'La etiqueta se eliminará de $count notas. Tus notas no se eliminarán.',
      one: 'La etiqueta se eliminará de 1 nota. Tus notas no se eliminarán.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused => 'Esta etiqueta no está en ninguna nota.';

  @override
  String tagDeleted(String name) {
    return 'Etiqueta “$name” eliminada';
  }

  @override
  String get tagNew => 'Nueva etiqueta';

  @override
  String get tagNamePreview => 'nombre de la etiqueta';

  @override
  String get tagNameHint => 'Nombre de la etiqueta';

  @override
  String get tagCreate => 'Crear etiqueta';

  @override
  String get tagRenameAction => 'Renombrar';

  @override
  String get colorRed => 'Rojo';

  @override
  String get colorPink => 'Rosa';

  @override
  String get colorPurple => 'Morado';

  @override
  String get colorDeepPurple => 'Morado oscuro';

  @override
  String get colorIndigo => 'Índigo';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorLightBlue => 'Azul claro';

  @override
  String get colorCyan => 'Cian';

  @override
  String get colorTeal => 'Verde azulado';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorLightGreen => 'Verde claro';

  @override
  String get colorLime => 'Lima';

  @override
  String get colorAmber => 'Ámbar';

  @override
  String get colorOrange => 'Naranja';

  @override
  String get colorDeepOrange => 'Naranja oscuro';

  @override
  String get colorBrown => 'Marrón';

  @override
  String get colorBlueGrey => 'Azul grisáceo';

  @override
  String get colorYellow => 'Amarillo';

  @override
  String get syncSignedOutLead => 'Se ha cerrado la sesión.';

  @override
  String get syncSignedOutText =>
      'Vuelve a iniciar sesión para sincronizar tus notas.';

  @override
  String get syncSignInAgainTitle => 'Inicia sesión de nuevo';

  @override
  String get syncSignInAgainMessage =>
      'Tus notas se quedan en este dispositivo y se sincronizan cuando inicias sesión.';

  @override
  String get syncServerOutdatedLead => 'Actualiza tu servidor.';

  @override
  String get syncServerOutdatedText =>
      'Es demasiado antiguo para sincronizarse con esta aplicación.';

  @override
  String get syncServerOutdatedTitle => 'Actualiza tu servidor';

  @override
  String get syncServerOutdatedMessage =>
      'Tu servidor de Anchor es demasiado antiguo para sincronizar con esta aplicación. Actualiza el servidor para continuar.';

  @override
  String get syncAppOutdatedLead => 'Actualiza Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Esta aplicación es demasiado antigua para sincronizarse con tu servidor.';

  @override
  String get syncAppOutdatedTitle => 'Actualiza Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Esta aplicación es demasiado antigua para sincronizarse con tu servidor de Anchor. Actualiza la aplicación para continuar.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Mientras tanto, tus notas se quedan en este dispositivo.';
  }

  @override
  String get reminderAdd => 'Añadir un recordatorio';

  @override
  String get commonYesterday => 'Ayer';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      many: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count palabras',
      many: '$count palabras',
      one: '1 palabra',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectTitle => 'Seleccionar notas';

  @override
  String get noteUntitled => 'Sin título';

  @override
  String namesTwo(String first, String second) {
    return '$first y $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second y $count más',
      many: '$first, $second y $count más',
      one: '$first, $second y $count más',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Solo tú puedes ver esta nota.';

  @override
  String get shareLoadFailed =>
      'No se han podido cargar las personas con acceso.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Compartida con $count personas.',
      many: 'Compartida con $count personas.',
      one: 'Compartida con 1 persona.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Compartida con $count personas. Conéctate para ver quién tiene acceso.',
      many:
          'Compartida con $count personas. Conéctate para ver quién tiene acceso.',
      one: 'Compartida con 1 persona. Conéctate para ver quién tiene acceso.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Compartida con $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Compartida con $count personas',
      many: 'Compartida con $count personas',
      one: 'Compartida con 1 persona',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Puede ver';

  @override
  String get shareCanEdit => 'Puede editar';

  @override
  String dayTodayAt(String time) {
    return 'Hoy a las $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'Ayer a las $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date a las $time';
  }

  @override
  String get editedToday => 'Editada hoy';

  @override
  String get editedYesterday => 'Editada ayer';

  @override
  String editedOn(String date) {
    return 'Editada el $date';
  }

  @override
  String get editedJustNow => 'Editada ahora';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editada hace $count min',
      many: 'Editada hace $count min',
      one: 'Editada hace 1 min',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Editada hoy a las $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Editada ayer a las $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Editada el $date a las $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aquí las notas se eliminan después de $count días.',
      many: 'Aquí las notas se eliminan después de $count días.',
      one: 'Aquí las notas se eliminan después de 1 día.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las notas que eliminas permanecen aquí durante $count días.',
      many: 'Las notas que eliminas permanecen aquí durante $count días.',
      one: 'Las notas que eliminas permanecen aquí durante 1 día.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count días',
      many: 'Quedan $count días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Se eliminará el $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminará después de $count días.',
      many: 'Se eliminará después de $count días.',
      one: 'Se eliminará después de 1 día.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se guarda una versión cada vez que cambia la nota y se conserva durante $count días.',
      many:
          'Se guarda una versión cada vez que cambia la nota y se conserva durante $count días.',
      one:
          'Se guarda una versión cada vez que cambia la nota y se conserva durante 1 día.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las ediciones con más de $count días se eliminan.',
      many: 'Las ediciones con más de $count días se eliminan.',
      one: 'Las ediciones con más de 1 día se eliminan.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Versión anterior';

  @override
  String get historyNotSaved => 'No guardada';

  @override
  String get historyBeforeRestore => 'Antes de restaurar';

  @override
  String get historySomeone => 'Alguien';

  @override
  String get historyYou => 'Tú';

  @override
  String get navNotes => 'Notas';

  @override
  String get navArchive => 'Archivo';

  @override
  String get navTrash => 'Papelera';

  @override
  String drawerAccount(String name) {
    return '$name, Configuración';
  }

  @override
  String shareNowCanView(String person) {
    return '$person ahora puede ver';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person ahora puede editar';
  }

  @override
  String get revisionComparedCurrent => 'Comparada con la versión actual';

  @override
  String revisionComparedTodayAt(String time) {
    return 'Comparada con hoy a las $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'Comparada con ayer a las $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'Comparada con el $date a las $time';
  }

  @override
  String get listArchiveLine => 'No se muestran en Notas';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se elimina después de $count días',
      many: 'Se elimina después de $count días',
      one: 'Se elimina después de 1 día',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved =>
      'Sin conexión · los cambios se guardan en este dispositivo';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sin conexión · $count cambios por sincronizar',
      many: 'Sin conexión · $count cambios por sincronizar',
      one: 'Sin conexión · 1 cambio por sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'No se ha podido sincronizar';

  @override
  String listTitleMenu(String title) {
    return '$title, abrir menú';
  }

  @override
  String get searchNotes => 'Buscar notas';

  @override
  String get searchArchive => 'Buscar en el archivo';

  @override
  String get searchTrash => 'Buscar en la papelera';

  @override
  String get actionTag => 'Etiquetar';

  @override
  String get actionPin => 'Fijar';

  @override
  String get actionUnpin => 'Desfijar';

  @override
  String get actionShare => 'Compartir';

  @override
  String get actionHistory => 'Historial de versiones';

  @override
  String get actionMakeCopy => 'Hacer una copia';

  @override
  String get noteCopyMade => 'Copia creada';

  @override
  String get noteCopyFailed => 'No se ha podido hacer una copia';

  @override
  String get actionUncheckAll => 'Desmarcar todo';

  @override
  String get actionDeleteChecked => 'Eliminar elementos marcados';

  @override
  String get actionArchive => 'Archivar';

  @override
  String get actionUnarchive => 'Desarchivar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionRemove => 'Eliminar';

  @override
  String get actionRestore => 'Restaurar';

  @override
  String get actionDeletePermanently => 'Eliminar permanentemente';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas fijadas',
      many: '$count notas fijadas',
      one: 'Nota fijada',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas desfijadas',
      many: '$count notas desfijadas',
      one: 'Nota desfijada',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas archivadas',
      many: '$count notas archivadas',
      one: 'Nota archivada',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas desarchivadas',
      many: '$count notas desarchivadas',
      one: 'Nota desarchivada',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos desmarcados',
      many: '$count elementos desmarcados',
      one: 'Elemento desmarcado',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos marcados eliminados',
      many: '$count elementos marcados eliminados',
      one: 'Elemento marcado eliminado',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas restauradas',
      many: '$count notas restauradas',
      one: 'Nota restaurada',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas eliminadas permanentemente',
      many: '$count notas eliminadas permanentemente',
      one: 'Nota eliminada permanentemente',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas movidas a la papelera',
      many: '$count notas movidas a la papelera',
      one: 'Nota movida a la papelera',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas eliminadas de tus notas',
      many: '$count notas eliminadas de tus notas',
      one: 'Nota eliminada de tus notas',
    );
    return '$_temp0';
  }

  @override
  String notesTrashedMixed(String moved, String removed) {
    return '$moved $removed';
  }

  @override
  String notesMovedToTrashPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas movidas a la papelera.',
      many: '$count notas movidas a la papelera.',
      one: '1 nota movida a la papelera.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eliminadas de tus notas.',
      many: '$count eliminadas de tus notas.',
      one: '1 eliminada de tus notas.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle => '¿Eliminar esta nota de tus notas?';

  @override
  String get notesRemoveSharedMessage =>
      'Para volver a verla, su propietario tendrá que volver a compartirla contigo.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count notas?',
      many: '¿Eliminar $count notas?',
      one: '¿Eliminar 1 nota?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notas compartidas contigo se eliminarán de tus notas. Para volver a verlas, sus propietarios tendrán que volver a compartirlas contigo.',
      many:
          '$count notas compartidas contigo se eliminarán de tus notas. Para volver a verlas, sus propietarios tendrán que volver a compartirlas contigo.',
      one:
          'Una nota compartida contigo se eliminará de tus notas. Para volver a verla, su propietario tendrá que volver a compartirla contigo.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle =>
      '¿Eliminar esta nota permanentemente?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count notas permanentemente?',
      many: '¿Eliminar $count notas permanentemente?',
      one: '¿Eliminar 1 nota permanentemente?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Esta acción no se puede deshacer. Las personas con las que las compartiste también perderán el acceso.',
      many:
          'Esta acción no se puede deshacer. Las personas con las que las compartiste también perderán el acceso.',
      one:
          'Esta acción no se puede deshacer. Las personas con las que la compartiste también perderán el acceso.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Vaciar papelera';

  @override
  String get trashNothing => 'Nada que eliminar';

  @override
  String get trashEmptyTitle => '¿Vaciar papelera?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notas se eliminarán permanentemente. Esta acción no se puede deshacer.',
      many:
          '$count notas se eliminarán permanentemente. Esta acción no se puede deshacer.',
      one:
          '1 nota se eliminará permanentemente. Esta acción no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Papelera vaciada';

  @override
  String get listViewOptions => 'Opciones de vista';

  @override
  String searchTag(String tag) {
    return 'Buscar #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Sin resultados para “$query”';
  }

  @override
  String get searchNoResultsHelp =>
      'Comprueba la ortografía o prueba con otras palabras.';

  @override
  String get archiveEmptyTitle => 'No hay notas archivadas';

  @override
  String get archiveEmptyHelp =>
      'Archiva las notas que quieras conservar pero no necesites ver cada día.';

  @override
  String get trashEmptyStateTitle => 'La papelera está vacía';

  @override
  String tagEmptyTitle(String tag) {
    return 'No hay notas con la etiqueta #$tag';
  }

  @override
  String get tagEmptyHelp =>
      'Las notas nuevas que crees aquí tendrán esta etiqueta.';

  @override
  String get notesLoading => 'Cargando notas';

  @override
  String get notesEmptyTitle => 'Aún no hay notas';

  @override
  String get notesEmptyHelp => 'Toca Nueva nota para escribir la primera.';

  @override
  String get notesLoadFailedTitle => 'No se han podido cargar tus notas';

  @override
  String get notesLoadFailedHelp =>
      'Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get notesLoadPausedHelp =>
      'Tus notas aparecerán aquí en cuanto se sincronicen.';

  @override
  String get noteNew => 'Nueva nota';

  @override
  String get cardNotSynced => 'Aún no sincronizada';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imágenes',
      many: '$count imágenes',
      one: '1 imagen',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Compartida por $name';
  }

  @override
  String get actionSharing => 'Compartiendo';

  @override
  String get actionMoveToTrash => 'Mover a la papelera';

  @override
  String get actionRemoveFromMine => 'Eliminar de mis notas';

  @override
  String get readOnlyInTrash => 'En la papelera.';

  @override
  String get readOnlyViewOnly => 'Solo lectura.';

  @override
  String get readOnlyOwnerEdits => 'Solo el propietario puede editarla.';

  @override
  String readOnlySharedBy(String name) {
    return 'Compartida por $name.';
  }

  @override
  String get noteArchived => 'Archivada';

  @override
  String get tagAdd => 'Añadir etiqueta';

  @override
  String tagRemoveNamed(String tag) {
    return 'Eliminar $tag';
  }

  @override
  String get starterList => 'Lista';

  @override
  String get starterAttachment => 'Imagen o audio';

  @override
  String get attachmentPictureDeleted => 'Imagen eliminada';

  @override
  String get attachmentVoiceDeleted => 'Nota de voz eliminada';

  @override
  String get attachmentAddLabel => 'Añadir imagen o audio';

  @override
  String get attachmentAdd => 'Añadir';

  @override
  String get pullOffline =>
      'Estás sin conexión. Tus cambios se guardan en este dispositivo.';

  @override
  String get pullSyncing => 'Sincronizando…';

  @override
  String get pullUpToDate => 'Actualizado';

  @override
  String get pullFailed =>
      'No se ha podido sincronizar. Tus cambios se guardan en este dispositivo.';

  @override
  String get searchClear => 'Limpiar búsqueda';

  @override
  String get lineText => 'Texto';

  @override
  String get lineH1 => 'Título 1';

  @override
  String get lineH2 => 'Título 2';

  @override
  String get lineH3 => 'Título 3';

  @override
  String get lineChecklist => 'Lista de verificación';

  @override
  String get lineBullet => 'Lista con viñetas';

  @override
  String get lineNumbered => 'Lista numerada';

  @override
  String get lineQuote => 'Cita';

  @override
  String get lineCode => 'Bloque de código';

  @override
  String get editorLink => 'Enlace';

  @override
  String get slashWordsChecklist =>
      'todo to-do task checkbox list tarea tareas casilla lista verificacion';

  @override
  String get slashWordsH1 => 'h1 title titulo encabezado';

  @override
  String get slashWordsH2 => 'h2 subtitle subheading subtitulo encabezado';

  @override
  String get slashWordsH3 => 'h3 subheading subtitulo encabezado';

  @override
  String get slashWordsBullet => 'unordered ul dashes vinetas lista guiones';

  @override
  String get slashWordsNumbered => 'ordered ol numerada numeros lista';

  @override
  String get slashWordsQuote => 'blockquote citation cita';

  @override
  String get slashWordsCode => 'pre snippet codigo bloque';

  @override
  String get slashWordsText =>
      'paragraph plain normal body parrafo texto plano';

  @override
  String get slashWordsLink => 'url web address enlace direccion';

  @override
  String get slashWordsAttachment =>
      'image img photo file voice recording attachment imagen foto archivo voz grabacion adjunto';

  @override
  String get barFormatting => 'Formato';

  @override
  String get barList => 'Lista';

  @override
  String get barSelected => 'Texto seleccionado';

  @override
  String get barStyles => 'Estilos de texto';

  @override
  String get barColors => 'Colores de resaltado';

  @override
  String get barLineStyles => 'Estilos de línea';

  @override
  String get toolOutdent => 'Reducir sangría';

  @override
  String get toolIndent => 'Aumentar sangría';

  @override
  String get toolBold => 'Negrita';

  @override
  String get toolItalic => 'Cursiva';

  @override
  String get toolUnderline => 'Subrayado';

  @override
  String get toolStrikethrough => 'Tachado';

  @override
  String get toolInlineCode => 'Código en línea';

  @override
  String get toolClearFormatting => 'Limpiar formato';

  @override
  String get toolHighlight => 'Resaltar';

  @override
  String get toolRemoveHighlight => 'Eliminar resaltado';

  @override
  String get toolRedo => 'Rehacer';

  @override
  String get toolHideKeyboard => 'Ocultar teclado';

  @override
  String get editorEmptyItem => 'Elemento vacío';

  @override
  String get editorLinkCopied => 'Enlace copiado';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos marcados',
      many: '$count elementos marcados',
      one: '1 elemento marcado',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Añadir enlace';

  @override
  String get linkEdit => 'Editar enlace';

  @override
  String get linkTextHint => 'Texto';

  @override
  String get commonOpen => 'Abrir';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonRemove => 'Eliminar';

  @override
  String get editorSlashHint => 'Escribe / para más';

  @override
  String get editorPlaceholder => 'Empieza a escribir';

  @override
  String get editorEmbedPicture => 'Imagen';

  @override
  String get editorEmbedVideo => 'Video';

  @override
  String get editorEmbedUnsupported => 'Contenido no compatible';

  @override
  String get commonTryAgain => 'Inténtalo de nuevo';

  @override
  String get historyCurrent => 'Versión actual';

  @override
  String get historySavedOnPhone => 'Guardada en este dispositivo';

  @override
  String get historyNoChanges => 'Sin cambios';

  @override
  String get historyEmptyTitle => 'Aún no hay versiones anteriores';

  @override
  String get historyFetchFailed =>
      'No se han podido comprobar las versiones de tus otros dispositivos.';

  @override
  String get historyOffline =>
      'Conéctate a internet para ver las versiones de tus otros dispositivos.';

  @override
  String diffAdded(int count) {
    return '$count añadida(s)';
  }

  @override
  String diffRemoved(int count) {
    return '$count eliminada(s)';
  }

  @override
  String diffChanged(int count) {
    return '$count modificada(s)';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas añadidas',
      many: '$count líneas añadidas',
      one: '1 línea añadida',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas eliminadas',
      many: '$count líneas eliminadas',
      one: '1 línea eliminada',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas modificadas',
      many: '$count líneas modificadas',
      one: '1 línea modificada',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count líneas sin cambios',
      many: 'Mostrar $count líneas sin cambios',
      one: 'Mostrar 1 línea sin cambios',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas sin cambios',
      many: '$count líneas sin cambios',
      one: '1 línea sin cambios',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Añadida:';

  @override
  String get diffRemovedMark => 'Eliminada:';

  @override
  String get diffChangedMark => 'Modificada:';

  @override
  String get diffCheckedMark => 'Marcado:';

  @override
  String get diffUncheckedMark => 'Sin marcar:';

  @override
  String get diffRemovedTitle => 'Título eliminado:';

  @override
  String get diffAddedTitle => 'Título añadido:';

  @override
  String get revisionNotSavedLead => 'No guardada.';

  @override
  String get revisionNotSavedText =>
      'Esta edición no se ha guardado porque la nota cambió antes en otro dispositivo. Restáurala o copia lo que necesites.';

  @override
  String get revisionAlreadyMatches => 'La nota ya coincide con esta versión';

  @override
  String get revisionRestoreFailed => 'No se ha podido restaurar esta versión';

  @override
  String get revisionRestoring => 'Restaurando…';

  @override
  String get revisionBackToList => 'Volver a la lista de versiones';

  @override
  String get revisionNewer => 'Versión más reciente';

  @override
  String get revisionOlder => 'Versión anterior';

  @override
  String revisionPosition(int index, int count) {
    return '$index de $count';
  }

  @override
  String get revisionGone => 'Esta versión ya no está disponible.';

  @override
  String get revisionSameAsNext => 'Mismo texto que la versión siguiente.';

  @override
  String get revisionSameAsCurrent => 'Mismo texto que la versión actual.';

  @override
  String get revisionEmpty => 'Esta versión está vacía.';

  @override
  String shareFailed(String name) {
    return 'No se ha podido compartir con $name';
  }

  @override
  String shareAccessFor(String name) {
    return 'Acceso de $name';
  }

  @override
  String shareRevoked(String name) {
    return '$name ya no tiene acceso';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'No se ha podido eliminar el acceso de $name';
  }

  @override
  String shareChangeFailed(String name) {
    return 'No se ha podido cambiar el acceso de $name';
  }

  @override
  String get shareSubtitle =>
      'Las personas que añadas verán esta nota en su lista.';

  @override
  String get shareOffline => 'Conéctate a internet para compartir esta nota.';

  @override
  String get shareSearchHint =>
      'Añade personas por nombre o correo electrónico';

  @override
  String get shareNoMatches =>
      'No se ha encontrado a nadie. Solo se pueden añadir personas con una cuenta en este servidor.';

  @override
  String get shareRecent => 'Compartido recientemente con';

  @override
  String get sharePeople => 'Personas';

  @override
  String shareAddPerson(String name) {
    return 'Añadir a $name';
  }

  @override
  String get shareWithAccess => 'Personas con acceso';

  @override
  String shareYou(String name) {
    return '$name (tú)';
  }

  @override
  String get shareOwner => 'Propietario';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Cambiar acceso de $name';
  }

  @override
  String get commonOffline => 'Sin conexión';

  @override
  String commonDeleteItem(String name) {
    return 'Eliminar $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index de $count';
  }

  @override
  String get addToNote => 'Añadir a la nota';

  @override
  String get addAudioFormats => 'Anchor admite audio MP3, WAV, M4A, OGG y AAC';

  @override
  String get addPhotoUnsupported =>
      'No se ha podido añadir esta foto. Prueba con una JPEG o PNG.';

  @override
  String get addMicDenied =>
      'Permite el acceso al micrófono en la configuración para grabar';

  @override
  String get addTakePhoto => 'Hacer foto';

  @override
  String get addChoosePhoto => 'Elegir foto';

  @override
  String get addRecordAudio => 'Grabar audio';

  @override
  String get addAudioFile => 'Archivo de audio';

  @override
  String get recordingTitle => 'Grabación';

  @override
  String get recordingHelp =>
      'Habla con normalidad. La grabación permanece en este dispositivo hasta que se suba.';

  @override
  String get recordingReviewTitle => 'Tu grabación';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segundos. Escúchalo y luego consérvalo o vuelve a grabar.',
      many: '$count segundos. Escúchalo y luego consérvalo o vuelve a grabar.',
      one: '1 segundo. Escúchalo y luego consérvalo o vuelve a grabar.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Se ha detenido al alcanzar la duración máxima. Escúchala y luego consérvala o vuelve a grabar.';

  @override
  String recordingElapsed(String time) {
    return 'Grabando, $time';
  }

  @override
  String get recordingStop => 'Detener';

  @override
  String get recordingDiscard => 'Descartar';

  @override
  String get recordingAgain => 'De nuevo';

  @override
  String get voiceOffline =>
      'Esta nota de voz se reproducirá cuando vuelvas a tener conexión';

  @override
  String get voiceNote => 'Nota de voz';

  @override
  String get voiceLoadFailed => 'No se ha podido cargar';

  @override
  String get attachmentUploading => 'Subiendo…';

  @override
  String get attachmentUploadFailed => 'No se ha podido subir';

  @override
  String voicePosition(String name) {
    return 'Posición en $name';
  }

  @override
  String get pictureAllowPhotos =>
      'Permite el acceso a la galería en la configuración para guardar imágenes';

  @override
  String get pictureSaved => 'Guardada en la galería';

  @override
  String get pictureSaveFailed => 'No se ha podido guardar la imagen';

  @override
  String get pictureOffline =>
      'Esta imagen se mostrará cuando vuelvas a tener conexión';

  @override
  String get pictureLoadFailed => 'No se ha podido cargar esta imagen';

  @override
  String get pictureSaveToPhotos => 'Guardar en la galería';

  @override
  String attachmentRetry(String name) {
    return 'Inténtalo de nuevo, $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, abrir';
  }

  @override
  String get groupPinned => 'Fijadas';

  @override
  String get groupOthers => 'Otras';

  @override
  String get groupArchived => 'Archivadas';

  @override
  String get noteBackground => 'Fondo';

  @override
  String get notePattern => 'Patrón';

  @override
  String get noteColorDefault => 'Por defecto';

  @override
  String get patternDots => 'Puntos';

  @override
  String get patternGrid => 'Cuadrícula';

  @override
  String get patternLines => 'Líneas';

  @override
  String get patternWaves => 'Olas';

  @override
  String get patternGroceries => 'Alimentación';

  @override
  String get patternMusic => 'Música';

  @override
  String get patternTravel => 'Viajes';

  @override
  String get patternCode => 'Código';

  @override
  String get viewLayout => 'Disposición';

  @override
  String get viewMasonry => 'Mosaico';

  @override
  String get viewGrid => 'Cuadrícula';

  @override
  String get viewList => 'Lista';

  @override
  String get viewSortBy => 'Ordenar por';

  @override
  String get viewDateEdited => 'Fecha de edición';

  @override
  String get viewDateCreated => 'Fecha de creación';

  @override
  String get viewTitle => 'Título';

  @override
  String get viewAtoZ => 'De la A a la Z';

  @override
  String get viewZtoA => 'De la Z a la A';

  @override
  String get viewNewestFirst => 'Más recientes primero';

  @override
  String get viewOldestFirst => 'Más antiguas primero';

  @override
  String get noteUnsynced => 'Cambios no sincronizados aún';

  @override
  String get noteOnThisPhone => 'En este dispositivo';

  @override
  String get noteGone => 'Esta nota ya no está disponible';

  @override
  String get reminderRemoved => 'Recordatorio eliminado';

  @override
  String get versionRestored => 'Versión restaurada';

  @override
  String get attachmentPictureAdded => 'Imagen añadida';

  @override
  String get attachmentVoiceAdded => 'Nota de voz añadida';

  @override
  String get attachmentPictureAddedOffline =>
      'Imagen añadida. Se subirá cuando vuelvas a tener conexión.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Nota de voz añadida. Se subirá cuando vuelvas a tener conexión.';

  @override
  String get attachmentPictureAddFailed => 'No se ha podido añadir la imagen';

  @override
  String get attachmentVoiceAddFailed =>
      'No se ha podido añadir la nota de voz';

  @override
  String get attachmentAudioAdded => 'Archivo de audio añadido';

  @override
  String get attachmentAudioAddedOffline =>
      'Archivo de audio añadido. Se subirá cuando vuelvas a tener conexión a internet.';

  @override
  String get attachmentAudioAddFailed =>
      'No se ha podido añadir el archivo de audio';

  @override
  String get attachmentTooBig =>
      'No se pueden añadir archivos de más de 50 MB.';

  @override
  String get attachmentAudioDeleted => 'Archivo de audio eliminado';

  @override
  String get audioFileOffline =>
      'Este archivo de audio se reproducirá cuando vuelvas a tener conexión';

  @override
  String get noteTitleHint => 'Título';

  @override
  String get viewOrder => 'Orden';

  @override
  String get editorDragHint => 'Arrastrar para reordenar';

  @override
  String get slashMenuLabel => 'Insertar';

  @override
  String get slashNoResults => 'Sin resultados';

  @override
  String get noteColor => 'Color';

  @override
  String cardChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completados',
      many: '$count completados',
      one: '1 completado',
    );
    return '$_temp0';
  }

  @override
  String cardAllChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los $count completados',
      many: 'Los $count completados',
      one: 'Todo completado (1)',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetTitle => 'Nueva nota';

  @override
  String shareTag(String name) {
    return 'Etiqueta $name';
  }

  @override
  String get shareSignIn =>
      'Inicia sesión en Anchor para guardar lo que compartes.';

  @override
  String get shareOpenApp => 'Abrir Anchor';

  @override
  String get shareNothing => 'No hay nada aquí que Anchor pueda guardar.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se han podido añadir $count archivos.',
      many: 'No se han podido añadir $count archivos.',
      one: 'No se ha podido añadir 1 archivo.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'No se pueden añadir $count archivos. Anchor admite imágenes y audio.',
      many:
          'No se pueden añadir $count archivos. Anchor admite imágenes y audio.',
      one: 'No se puede añadir 1 archivo. Anchor admite imágenes y audio.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos superan los 50 MB, así que no se pueden añadir.',
      many: '$count archivos superan los 50 MB, así que no se pueden añadir.',
      one: '1 archivo supera los 50 MB, así que no se puede añadir.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Solo se añaden los primeros 20 archivos.';

  @override
  String shareRemoveItem(String name) {
    return 'Eliminar $name';
  }

  @override
  String get widgetNotesName => 'Notas';

  @override
  String get widgetNotesDescription =>
      'Tus notas como tarjetas: todas, las fijadas o una etiqueta.';

  @override
  String get widgetNoteName => 'Nota';

  @override
  String get widgetNoteDescription =>
      'Una nota en tu pantalla de inicio, con una lista de verificación que puedes ir marcando.';

  @override
  String get widgetCaptureName => 'Captura rápida';

  @override
  String get widgetCaptureDescription =>
      'Escribe una nota, inicia una lista de verificación, haz una foto o graba una nota de voz con un solo toque.';

  @override
  String get widgetRemindersName => 'Recordatorios';

  @override
  String get widgetRemindersDescription =>
      'Tus próximos recordatorios, cada uno en el color de su nota.';

  @override
  String get widgetCaptureNote => 'Nota';

  @override
  String get widgetCapturePhoto => 'Foto';

  @override
  String get widgetCaptureVoice => 'Voz';

  @override
  String widgetItemsLeft(int count) {
    return '$count restante(s)';
  }

  @override
  String widgetItemsChecked(int count) {
    return '$count marcado(s)';
  }

  @override
  String widgetMore(int count) {
    return '$count más';
  }

  @override
  String get widgetSignedOut => 'Inicia sesión para ver tus notas';

  @override
  String get widgetEmpty => 'No hay notas aún';

  @override
  String get widgetEmptyHint => 'Toca + para escribir tu primera nota.';

  @override
  String get widgetNoteGone => 'Esta nota no está disponible';

  @override
  String get widgetPickAnotherIos => 'Mantén pulsado para elegir otra nota.';

  @override
  String get widgetPickAnother => 'Toca para elegir otra nota.';

  @override
  String get widgetViewOnly => 'Solo lectura';

  @override
  String get widgetNoReminders => 'No hay recordatorios próximos';

  @override
  String get widgetAddItem => 'Añadir un elemento';

  @override
  String get widgetShow => 'Mostrar';

  @override
  String get widgetShowAll => 'Todas las notas';

  @override
  String get widgetShowPinned => 'Notas fijadas';

  @override
  String get widgetShowTag => 'Notas con una etiqueta';

  @override
  String get widgetTag => 'Etiqueta';

  @override
  String get widgetChooseNotes => 'Elige lo que muestra el widget';

  @override
  String get widgetChooseNote => 'Elegir una nota';

  @override
  String get widgetTickItem => 'Marcar un elemento';

  @override
  String get widgetNewChecklist => 'Nueva lista de verificación';

  @override
  String get widgetRecordVoiceNote => 'Grabar una nota de voz';

  @override
  String get widgetSetupNoteHint => 'Se muestra en tu pantalla de inicio.';

  @override
  String get widgetSetupNotesTitle => 'Widget de Notas';

  @override
  String get widgetShowAllHint => 'En el mismo orden que tu lista';

  @override
  String get widgetShowPinnedHint => 'Solo las notas que has fijado';

  @override
  String get widgetShowTagHint => 'Solo las notas con esa etiqueta';

  @override
  String get widgetNoTags => 'No tienes etiquetas aún.';

  @override
  String get widgetNotLoaded => 'Tus notas se mostrarán aquí';

  @override
  String get widgetNoPinned => 'No hay notas fijadas';

  @override
  String get widgetNoPinnedHint => 'Fija una nota para verla aquí.';

  @override
  String get widgetNoTagged => 'No hay notas con esta etiqueta';

  @override
  String get widgetChecked => 'Marcado';

  @override
  String get widgetNotChecked => 'Sin marcar';

  @override
  String get nativeCameraUse =>
      'Anchor usa tu cámara para hacer fotos para tus notas y para tu foto de perfil.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor usa tu micrófono para grabar notas de voz.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor usa tu galería para añadir imágenes a las notas y elegir tu foto de perfil.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor guarda imágenes de tus notas en tu galería.';

  @override
  String get nativeMusicUse =>
      'Anchor usa tu biblioteca de música para añadir archivos de audio a las notas.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor se conecta a tu servidor cuando está en tu red local.';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageName => 'Español';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
