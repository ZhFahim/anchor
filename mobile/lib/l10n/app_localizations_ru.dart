// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonClose => 'Закрыть';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonMenu => 'Меню';

  @override
  String get commonCloseMenu => 'Закрыть меню';

  @override
  String get commonShowPassword => 'Показать пароль';

  @override
  String get commonHidePassword => 'Скрыть пароль';

  @override
  String get commonSelectedNotes => 'Выбранные заметки';

  @override
  String get commonPlay => 'Воспроизвести';

  @override
  String get commonPause => 'Пауза';

  @override
  String commonPlayItem(String name) {
    return 'Воспроизвести $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Приостановить $name';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, включено';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, выключено';
  }

  @override
  String get formOffline =>
      'Нет подключения к интернету. Подключитесь, чтобы продолжить.';

  @override
  String get linkInvalid => 'Недопустимая ссылка';

  @override
  String get linkCantOpen => 'Не удалось открыть ссылку';

  @override
  String get densityDefault => 'По умолчанию';

  @override
  String get densityCompact => 'Компактная';

  @override
  String get noteFontSans => 'Без засечек';

  @override
  String get noteFontSerif => 'С засечками';

  @override
  String get noteFontMono => 'Моноширинный';

  @override
  String get textSizeSmall => 'Мелкий';

  @override
  String get textSizeDefault => 'По умолчанию';

  @override
  String get textSizeLarge => 'Крупный';

  @override
  String get errorOffline => 'Нет подключения к интернету.';

  @override
  String get errorTimeout => 'Сервер слишком долго не отвечает.';

  @override
  String get errorCertificate => 'Сертификат сервера не является доверенным.';

  @override
  String get errorCancelled => 'Запрос отменён.';

  @override
  String get errorSignInAgain => 'Войдите снова, чтобы продолжить.';

  @override
  String get errorForbidden => 'У вас нет разрешения на это действие.';

  @override
  String get errorNotFound => 'Элемент не найден.';

  @override
  String get errorIncompatible =>
      'Приложение и сервер несовместимы. Обновите их, чтобы продолжить.';

  @override
  String get errorCheckInput => 'Проверьте введённые данные.';

  @override
  String get errorGeneric => 'Что-то пошло не так. Попробуйте снова.';

  @override
  String get errorServer =>
      'На сервере произошла ошибка. Повторите попытку позже.';

  @override
  String get commonSave => 'Сохранить';

  @override
  String get commonSaving => 'Сохранение…';

  @override
  String get commonUndo => 'Отменить';

  @override
  String get fieldName => 'Имя';

  @override
  String get fieldNameHint => 'Ваше имя';

  @override
  String get fieldEmail => 'Электронная почта';

  @override
  String get fieldEmailHint => 'you@example.com';

  @override
  String get fieldPassword => 'Пароль';

  @override
  String get fieldCurrentPassword => 'Текущий пароль';

  @override
  String get fieldNewPassword => 'Новый пароль';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не менее $count символов.',
      many: 'Не менее $count символов.',
      few: 'Не менее $count символов.',
      one: 'Не менее $count символа.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Введите имя.';

  @override
  String get authEnterEmail => 'Введите адрес электронной почты.';

  @override
  String get authEnterValidEmail =>
      'Введите корректный адрес электронной почты.';

  @override
  String get authEnterPassword => 'Введите пароль.';

  @override
  String get authEnterCurrentPassword => 'Введите текущий пароль.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Используйте не менее $count символов.',
      many: 'Используйте не менее $count символов.',
      few: 'Используйте не менее $count символов.',
      one: 'Используйте не менее $count символа.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials =>
      'Неверный адрес электронной почты или пароль.';

  @override
  String get authPasswordless =>
      'Для этой учётной записи пароль не используется. Войдите через поставщика услуг.';

  @override
  String get authPendingApproval =>
      'Ваша учётная запись ожидает одобрения администратора.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'Вход по электронной почте и паролю отключён. Войдите через $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'Регистрация по электронной почте и паролю отключена. Зарегистрируйтесь через $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'На этом сервере вход по электронной почте и паролю отключён.';

  @override
  String get authPasswordSignUpOffHere =>
      'На этом сервере регистрация по электронной почте и паролю отключена.';

  @override
  String get authRegistrationClosed =>
      'Этот сервер не принимает новые учётные записи.';

  @override
  String get authEmailTaken => 'Учётная запись с таким адресом уже существует.';

  @override
  String get authLastAdmin =>
      'Вы — единственный администратор на этом сервере. Сначала назначьте другого администратора.';

  @override
  String get authWrongCurrentPassword => 'Неверный текущий пароль.';

  @override
  String get authSamePassword => 'Новый пароль должен отличаться от текущего.';

  @override
  String get authUnreachable =>
      'Не удалось связаться с сервером. Проверьте подключение и повторите попытку.';

  @override
  String get authProviderNotSetUp =>
      'Вход через поставщика услуг на этом сервере не настроен.';

  @override
  String get authProviderFailed =>
      'Не удалось войти через поставщика. Повторите попытку.';

  @override
  String authProviderFailedWith(String detail) {
    return 'Не удалось войти через поставщика услуг: $detail';
  }

  @override
  String get authSignIn => 'Войти';

  @override
  String get authSigningIn => 'Вход…';

  @override
  String authContinueWith(String provider) {
    return 'Продолжить через $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return 'Открывается $provider…';
  }

  @override
  String get authWelcomeBack => 'С возвращением';

  @override
  String get authSignInToAnchor => 'Войдите, чтобы продолжить работу с Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Войти на $server';
  }

  @override
  String get authOfflineSignIn =>
      'Нет подключения к интернету. Подключитесь, чтобы войти.';

  @override
  String get authNewToAnchor => 'Впервые в Anchor?';

  @override
  String get authCreateAnAccount => 'Создать учётную запись';

  @override
  String get authOr => 'или';

  @override
  String get authCreateAccount => 'Создать учётную запись';

  @override
  String get authCreatingAccount => 'Создание учётной записи…';

  @override
  String get authCreateYourAccount => 'Создайте учётную запись';

  @override
  String get authApprovalNeeded =>
      'Перед входом новые учётные записи должны быть одобрены администратором.';

  @override
  String get authRegisterSubtitle => 'Начните записывать свои мысли.';

  @override
  String get authAlreadyHaveAccount => 'Уже есть учётная запись?';

  @override
  String authWelcomeName(String name) {
    return 'Добро пожаловать в Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Ожидание одобрения';

  @override
  String get authWaitingMessage =>
      'Администратор должен одобрить вашу учётную запись, прежде чем вы сможете войти.';

  @override
  String get authBackToSignIn => 'Вернуться ко входу';

  @override
  String get authTwoFactorTitle => 'Откройте приложение-аутентификатор';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Введите шестизначный код для $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Введите шестизначный код из приложения-аутентификатора.';

  @override
  String get authTwoFactorCodeLabel => 'Код из приложения';

  @override
  String get authVerify => 'Проверить';

  @override
  String get authVerifying => 'Проверка…';

  @override
  String get authUseRecoveryCode => 'Использовать резервный код';

  @override
  String get authUseAuthenticatorCode => 'Использовать код из приложения';

  @override
  String get authRecoveryTitle => 'Вход по резервному коду';

  @override
  String get authRecoverySubtitle =>
      'Введите один из кодов, сохранённых при включении двухфакторной аутентификации. Каждый код можно использовать только один раз.';

  @override
  String get fieldRecoveryCode => 'Резервный код';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Введите шестизначный код.';

  @override
  String get authEnterRecoveryCode => 'Введите резервный код.';

  @override
  String get authCodeIncorrect =>
      'Неверный код. Проверьте его и повторите попытку.';

  @override
  String get authRecoveryCodeIncorrect =>
      'Неверный код восстановления. Проверьте его и повторите попытку.';

  @override
  String get authTwoFactorUnavailable =>
      'Для вашей учётной записи включена двухфакторная аутентификация, но сервер сейчас не может проверить код. Обратитесь к администратору.';

  @override
  String get twoFactorRequiredByAdmin =>
      'Администратор требует двухфакторную аутентификацию. Отключить её нельзя.';

  @override
  String get twoFactorSetupEnded => 'Сеанс настройки завершён. Начните заново.';

  @override
  String get authCodeExpired => 'Время для входа истекло. Войдите снова.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минуты',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минуту',
    );
    return 'Слишком много неверных кодов. Повторите попытку через $_temp0.';
  }

  @override
  String get authCodeOffline =>
      'Нет подключения к интернету. Подключитесь, чтобы проверить код.';

  @override
  String get twoFactorTitle => 'Двухфакторная аутентификация';

  @override
  String get twoFactorHelp =>
      'При каждом входе с паролем запрашивать код из приложения-аутентификатора.';

  @override
  String get twoFactorApp => 'Приложение-аутентификатор';

  @override
  String get twoFactorOn => 'Вкл.';

  @override
  String get twoFactorOff => 'Выкл.';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Дата включения: $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Ещё не использовалось';

  @override
  String get twoFactorLastUsedToday => 'Последнее использование: сегодня';

  @override
  String get twoFactorLastUsedYesterday => 'Последнее использование: вчера';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Последнее использование: $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Резервные коды';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Если вы потеряете доступ к приложению-аутентификатору, используйте один из этих кодов.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return 'Осталось: $count из $total';
  }

  @override
  String get twoFactorRequiredNotice =>
      'Администратор требует двухфакторную аутентификацию. Включите её, чтобы сохранить доступ к учётной записи.';

  @override
  String get twoFactorSetUp => 'Настроить';

  @override
  String get twoFactorReplace => 'Сменить приложение-аутентификатор';

  @override
  String get twoFactorNewCodes => 'Получить новые резервные коды';

  @override
  String get twoFactorTurnOff => 'Отключить двухфакторную аутентификацию';

  @override
  String get twoFactorLoadFailed =>
      'Не удалось загрузить настройки двухфакторной аутентификации.';

  @override
  String get twoFactorOffline =>
      'Чтобы изменить настройки двухфакторной аутентификации, подключитесь к интернету.';

  @override
  String get twoFactorUnavailable =>
      'На этом сервере двухфакторная аутентификация недоступна.';

  @override
  String get twoFactorTurnOnTitle => 'Включение двухфакторной аутентификации';

  @override
  String get twoFactorPasswordHint => 'Введите пароль, чтобы продолжить.';

  @override
  String get twoFactorReplaceTitle => 'Смена приложения-аутентификатора';

  @override
  String get twoFactorReplaceHint =>
      'Введите пароль и код из текущего приложения. После подключения нового приложения коды из старого перестанут действовать.';

  @override
  String get twoFactorTurnOffTitle => 'Отключение двухфакторной аутентификации';

  @override
  String get twoFactorTurnOffText =>
      'Для входа понадобится только пароль. Коды восстановления перестанут действовать.';

  @override
  String get twoFactorNewCodesTitle => 'Новые резервные коды';

  @override
  String get twoFactorNewCodesText =>
      'Как только вы получите новые коды, старые перестанут действовать.';

  @override
  String get twoFactorContinue => 'Продолжить';

  @override
  String get twoFactorChecking => 'Проверка…';

  @override
  String get twoFactorTurningOff => 'Отключение…';

  @override
  String get twoFactorGettingCodes => 'Получение кодов…';

  @override
  String get twoFactorTurnedOff => 'Двухфакторная аутентификация отключена';

  @override
  String get twoFactorSetupTitle => 'Настройка приложения-аутентификатора';

  @override
  String get twoFactorSetupText =>
      'Приложение будет показывать новый код каждые 30 секунд.';

  @override
  String get twoFactorEnrollText =>
      'Администратор требует настроить двухфакторную аутентификацию для работы с Anchor. Это займёт около минуты.';

  @override
  String get twoFactorSetupLoadFailed => 'Не удалось начать настройку.';

  @override
  String get twoFactorAddToApp => 'Добавьте Anchor в приложение-аутентификатор';

  @override
  String get twoFactorOpenApp => 'Открыть приложение-аутентификатор';

  @override
  String get twoFactorNoApp =>
      'Не удалось открыть приложение-аутентификатор. Введите ключ в приложении вручную.';

  @override
  String get twoFactorOrEnterKey => 'Или введите этот ключ в приложении';

  @override
  String get twoFactorCopyKey => 'Копировать ключ';

  @override
  String get twoFactorKeyCopied => 'Ключ скопирован';

  @override
  String get twoFactorEnterCode =>
      'Затем введите шестизначный код из приложения';

  @override
  String get twoFactorSignsOutOthers =>
      'После включения вы выйдете из учётной записи на всех остальных устройствах.';

  @override
  String get twoFactorTurnOn => 'Включить';

  @override
  String get twoFactorTurningOn => 'Включение…';

  @override
  String get twoFactorCodesTitle => 'Сохраните резервные коды';

  @override
  String get twoFactorCodesIntro =>
      'Если вы потеряете телефон, каждый из этих кодов позволит вам войти один раз.';

  @override
  String get twoFactorCodesReplaced =>
      'Эти коды заменяют старые. Каждый код можно использовать только один раз.';

  @override
  String get twoFactorCodesShownOnce => 'Эти коды больше не будут показаны.';

  @override
  String get twoFactorCodesCopied => 'Коды скопированы';

  @override
  String get twoFactorCodesShare => 'Поделиться';

  @override
  String get twoFactorCodesSaved => 'Коды сохранены в надёжном месте';

  @override
  String get twoFactorCodesFileTitle => 'Резервные коды Anchor';

  @override
  String get twoFactorCodesFileHint =>
      'Каждый код действует один раз. Храните коды в надёжном месте.';

  @override
  String get authProviderEmailUnverified =>
      'Сервис входа не подтвердил этот адрес электронной почты. Подтвердите адрес в сервисе или войдите с помощью почты и пароля.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Этот адрес электронной почты уже связан с другой учётной записью в сервисе входа.';

  @override
  String get deleteAccountTitle => 'Удалить учётную запись';

  @override
  String get deleteAccountWarning => 'Это действие нельзя отменить.';

  @override
  String get deleteAccountMessage =>
      'Ваша учётная запись, заметки, теги, вложения и напоминания будут безвозвратно удалены с этого сервера. Заметки, которыми вы поделились, станут недоступны другим людям.';

  @override
  String get deleteAccountExport =>
      'Чтобы сохранить копию заметок, сначала экспортируйте их через настройки в веб-приложении.';

  @override
  String get deleteAccountPasswordHelp => 'Введите пароль для подтверждения.';

  @override
  String get deleteAccountConfirm => 'Удалить учётную запись';

  @override
  String get deleteAccountDeleting => 'Удаление…';

  @override
  String get deleteAccountDone => 'Учётная запись удалена';

  @override
  String get deleteAccountOffline =>
      'Нет подключения к интернету. Подключитесь, чтобы удалить учётную запись.';

  @override
  String get deleteAccountDialogTitle => 'Удалить учётную запись?';

  @override
  String get deleteAccountDialogMessage =>
      'Ваша учётная запись и заметки будут безвозвратно удалены с этого сервера.';

  @override
  String get passwordTitle => 'Пароль';

  @override
  String get passwordChange => 'Изменить пароль';

  @override
  String get passwordChanging => 'Изменение…';

  @override
  String get passwordChanged =>
      'Пароль изменён. На остальных устройствах выполнен выход.';

  @override
  String get passwordOffline =>
      'Нет подключения к интернету. Подключитесь, чтобы изменить пароль.';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileSaved => 'Профиль сохранён';

  @override
  String get profileOffline =>
      'Нет подключения к интернету. Подключитесь, чтобы изменить профиль.';

  @override
  String get profilePhoto => 'Фото профиля';

  @override
  String get profilePhotoVisible =>
      'Его увидят люди, с которыми вы делитесь заметками.';

  @override
  String get profileTakePhoto => 'Сделать фото';

  @override
  String get profileChoosePhoto => 'Выбрать фото';

  @override
  String get profileRemovePhoto => 'Удалить фото';

  @override
  String get profilePhotoUpdated => 'Фото обновлено';

  @override
  String get profilePhotoUpdateFailed => 'Не удалось обновить фото';

  @override
  String get profilePhotoRemoved => 'Фото удалено';

  @override
  String get profilePhotoRemoveFailed => 'Не удалось удалить фото';

  @override
  String get profileEmailAdminOnly =>
      'Изменить адрес электронной почты может только администратор.';

  @override
  String get profileChangePhoto => 'Изменить фото профиля';

  @override
  String get commonContinue => 'Продолжить';

  @override
  String commonExpandedItem(String label) {
    return '$label, развёрнуто';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, свёрнуто';
  }

  @override
  String get serverTitle => 'Сервер';

  @override
  String get serverWelcome => 'Добро пожаловать в Anchor';

  @override
  String get serverSubtitle => 'Введите адрес сервера, чтобы начать.';

  @override
  String get serverAddress => 'Адрес сервера';

  @override
  String get serverAddressHint => 'notes.example.com';

  @override
  String get serverConnecting => 'Подключение…';

  @override
  String get serverAdvanced => 'Дополнительно';

  @override
  String get serverSelfSigned => 'Разрешить самоподписанные сертификаты';

  @override
  String get serverSelfSignedWarning =>
      'Используйте только с сервером, которым вы управляете. Anchor не может проверить его подлинность.';

  @override
  String get serverCustomHeaders => 'Пользовательские заголовки';

  @override
  String get serverCustomHeadersHint =>
      'Отправляются с каждым запросом. Для прокси перед сервером, например Cloudflare Access.';

  @override
  String get serverAddHeader => 'Добавить заголовок';

  @override
  String get serverRemoveHeader => 'Удалить заголовок';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Удалить $name';
  }

  @override
  String get serverHeaderRemoved => 'Заголовок удалён';

  @override
  String get serverHeaderNameLabel => 'Имя заголовка';

  @override
  String get serverHeaderValueLabel => 'Значение заголовка';

  @override
  String get serverShowHeaderValue => 'Показать значение';

  @override
  String get serverHideHeaderValue => 'Скрыть значение';

  @override
  String get serverHeaderNameHint => 'Имя';

  @override
  String get serverHeaderValueHint => 'Значение';

  @override
  String serverHeaderLimit(int max) {
    return 'Не более $max заголовков.';
  }

  @override
  String get serverHeaderMissingName => 'Введите имя заголовка.';

  @override
  String get serverHeaderInvalidName => 'Введите корректное имя заголовка.';

  @override
  String get serverHeaderInvalidValue =>
      'Введите корректное значение заголовка.';

  @override
  String get serverHeaderReserved =>
      'Anchor устанавливает этот заголовок самостоятельно.';

  @override
  String get serverHeaderDuplicate => 'Этот заголовок уже добавлен.';

  @override
  String get serverSelfHosted => 'Для Anchor необходим собственный сервер.';

  @override
  String get serverEnterAddress => 'Введите адрес сервера.';

  @override
  String get serverEnterValidAddress => 'Введите корректный адрес сервера.';

  @override
  String get serverConnectFailed =>
      'Не удалось подключиться к серверу. Повторите попытку.';

  @override
  String serverNotAnchor(String host) {
    return '$host не является сервером Anchor. Проверьте адрес.';
  }

  @override
  String serverUntrusted(String host) {
    return 'Не удалось проверить сертификат $host. Если он самоподписанный, включите соответствующее разрешение в дополнительных настройках.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return 'Не удалось связаться с $host. Проверьте адрес или добавьте http://, если сервер не использует https.';
  }

  @override
  String serverUnreachable(String host) {
    return 'Не удалось связаться с $host. Проверьте адрес и подключение.';
  }

  @override
  String get serverConnectAnyway => 'Всё равно подключиться';

  @override
  String serverLinkLabel(String host) {
    return 'Сервер $host. Изменить сервер';
  }

  @override
  String get commonMore => 'Ещё';

  @override
  String get commonCopy => 'Копировать';

  @override
  String get commonSelect => 'Выбрать';

  @override
  String get commonSelectAll => 'Выбрать всё';

  @override
  String get commonDeselectAll => 'Снять выделение';

  @override
  String get commonStopSelecting => 'Завершить выбор';

  @override
  String commonSelectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get settingsTitle => 'Настройки';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Профиль';
  }

  @override
  String get settingsAppearance => 'Внешний вид';

  @override
  String get settingsDensity => 'Плотность';

  @override
  String get settingsDensityHelp =>
      'В компактном режиме на экране помещается больше заметок.';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeAutomatic => 'Как в системе';

  @override
  String get settingsEditor => 'Редактор';

  @override
  String get settingsFont => 'Шрифт';

  @override
  String get settingsTextSize => 'Размер текста';

  @override
  String get settingsMoveChecked => 'Перемещать отмеченные пункты вниз';

  @override
  String get settingsMoveCheckedHelp =>
      'Отмеченные пункты перемещаются ниже неотмеченных.';

  @override
  String get settingsPreviewTitle => 'Выходные в Лиссабоне';

  @override
  String get settingsPreviewText =>
      'Берите только необходимое. Здесь крутые холмы, а трамваи забиты уже к девяти.';

  @override
  String get settingsAccount => 'Учётная запись';

  @override
  String get settingsPassword => 'Пароль';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Вашим паролем управляет $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Вашим паролем управляет поставщик услуг входа.';

  @override
  String get settingsSignOut => 'Выйти';

  @override
  String get settingsDeleteAccount => 'Удалить учётную запись';

  @override
  String get settingsSigningOut => 'Выход…';

  @override
  String get settingsSignOutTitle => 'Выйти из учётной записи?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Не синхронизировано $count изменений. Они останутся на телефоне и синхронизируются после входа.',
      many:
          'Не синхронизировано $count изменений. Они останутся на телефоне и синхронизируются после входа.',
      few:
          'Не синхронизировано $count изменения. Они останутся на телефоне и синхронизируются после входа.',
      one:
          'Не синхронизировано $count изменение. Оно останется на телефоне и синхронизируется после входа.',
      zero:
          'Заметки останутся на этом телефоне и синхронизируются после входа.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Помощь';

  @override
  String get settingsLogs => 'Журналы';

  @override
  String get settingsLogsHelp => 'Сведения о работе для устранения неполадок';

  @override
  String get settingsGitHub => 'GitHub';

  @override
  String get settingsGitHubHelp =>
      'Исходный код, выпуски и сообщения об ошибках';

  @override
  String get settingsDiscord => 'Discord';

  @override
  String get settingsDiscordHelp => 'Задавайте вопросы и делитесь идеями';

  @override
  String get settingsSupport => 'Поддержать Anchor';

  @override
  String get settingsSupportHelp => 'Угостить разработчика кофе';

  @override
  String get settingsOffline =>
      'Нет сети. Изменения сохраняются на этом телефоне.';

  @override
  String settingsSyncPaused(String reason) {
    return 'Синхронизация приостановлена. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return 'Нет связи с $host';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Подключено к $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Подключено к $host · Сервер $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Ваши мысли под защитой.';

  @override
  String get logsTitle => 'Журналы';

  @override
  String get logsMenuHelp =>
      'При копировании и сохранении включаются и предыдущие сеансы.';

  @override
  String get logsCopyAll => 'Копировать всё';

  @override
  String get logsSaveToFile => 'Сохранить в файл';

  @override
  String get logsClear => 'Очистить журналы';

  @override
  String get logsCopiedAll => 'Журналы скопированы, включая предыдущие сеансы';

  @override
  String get logsCopiedNewest =>
      'Скопированы последние записи. Сохраните файл, чтобы получить все записи.';

  @override
  String get logsClearTitle => 'Очистить журналы?';

  @override
  String get logsClearMessage =>
      'Все журналы на этом телефоне будут удалены. Это действие нельзя отменить.';

  @override
  String get logsCleared => 'Журналы очищены';

  @override
  String get logsSaveDialog => 'Сохранить журналы';

  @override
  String logsSaved(String name) {
    return 'Сохранено: $name';
  }

  @override
  String get logsSaveFailed => 'Не удалось сохранить журналы';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скопировано: $count записей',
      many: 'Скопировано: $count записей',
      few: 'Скопировано: $count записи',
      one: 'Скопировано: $count запись',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Выберите записи журнала';

  @override
  String get logsSearch => 'Поиск по журналам';

  @override
  String get logsSelected => 'Выбранные записи';

  @override
  String get logsLevel => 'Уровень журнала';

  @override
  String get logsAll => 'Все';

  @override
  String get logsErrors => 'Ошибки';

  @override
  String get logsWarnings => 'Предупреждения';

  @override
  String get logsInfo => 'Информация';

  @override
  String get logsDebug => 'Отладка';

  @override
  String get logsSessionNote =>
      'Показан только текущий сеанс. При копировании и сохранении включаются и предыдущие сеансы.';

  @override
  String get logsNoMatches => 'Совпадений не найдено';

  @override
  String get logsNoMatchesHelp =>
      'Попробуйте другое слово или покажите все уровни.';

  @override
  String get logsEmpty => 'Записей пока нет';

  @override
  String get logsEmptyHelp => 'Здесь появятся записи текущего сеанса.';

  @override
  String get logLevelError => 'Ошибка';

  @override
  String get logLevelWarning => 'Предупреждение';

  @override
  String get logLevelInfo => 'Информация';

  @override
  String get logLevelDebug => 'Отладка';

  @override
  String get commonToday => 'Сегодня';

  @override
  String get commonTomorrow => 'Завтра';

  @override
  String get commonNotNow => 'Не сейчас';

  @override
  String get commonLater => 'Позже';

  @override
  String get commonOk => 'ОК';

  @override
  String get commonOpenSettings => 'Открыть настройки';

  @override
  String get reminderTitle => 'Напоминание';

  @override
  String get reminderSheetSubtitle => 'Вы получите уведомление на телефоне.';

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
    return 'Напоминание: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Просроченное напоминание: $when';
  }

  @override
  String get reminderLaterToday => 'Позже сегодня';

  @override
  String get reminderNextWeek => 'На следующей неделе';

  @override
  String get reminderNone => 'Без напоминания';

  @override
  String get reminderPickTime => 'Выбрать дату и время';

  @override
  String get reminderTimePassed => 'Это время уже прошло';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Через $count минут',
      many: 'Через $count минут',
      few: 'Через $count минуты',
      one: 'Через $count минуту',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Через $count часов',
      many: 'Через $count часов',
      few: 'Через $count часа',
      one: 'Через $count час',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Через $count дней',
      many: 'Через $count дней',
      few: 'Через $count дня',
      one: 'Через $count день',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Повторяется каждый день';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Повторяется каждую неделю: $weekday';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Повторяется каждый месяц, $day-го числа';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Повторяется каждый месяц, $day-го числа или в последний день месяца';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Повторяется ежегодно: $date';
  }

  @override
  String get repeatOnce => 'Один раз';

  @override
  String get repeatDaily => 'Каждый день';

  @override
  String get repeatWeekly => 'Каждую неделю';

  @override
  String get repeatMonthly => 'Каждый месяц';

  @override
  String get repeatYearly => 'Каждый год';

  @override
  String get reminderWhen => 'Когда';

  @override
  String get reminderPickDate => 'Выбрать дату';

  @override
  String get reminderDate => 'Дата';

  @override
  String get reminderTime => 'Время';

  @override
  String get reminderRepeat => 'Повторять';

  @override
  String get reminderRemove => 'Удалить';

  @override
  String get reminderSetFailed => 'Не удалось установить напоминание';

  @override
  String get reminderNotifyTitle => 'Разрешить уведомления?';

  @override
  String get reminderNotifyMessage =>
      'Разрешите Anchor отправлять уведомления, чтобы получать напоминания на телефоне.';

  @override
  String get reminderExactTitle => 'Разрешить напоминания?';

  @override
  String get reminderExactMessage =>
      'Android может задерживать напоминания для экономии заряда. Разрешите точные напоминания, чтобы получать их вовремя.';

  @override
  String get reminderNotificationsOff =>
      'Уведомления отключены. Включите их в настройках телефона.';

  @override
  String get monthPrevious => 'Предыдущий месяц';

  @override
  String get monthNext => 'Следующий месяц';

  @override
  String get reminderChannelName => 'Напоминания';

  @override
  String get reminderChannelDescription =>
      'Напоминания, установленные для заметок';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметок',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Теги';

  @override
  String get tagNotesTitle => 'Теги заметок';

  @override
  String get tagSaveFailed => 'Не удалось сохранить тег';

  @override
  String get tagUpdateFailed => 'Не удалось обновить теги';

  @override
  String tagNameTaken(String name) {
    return 'Тег «$name» уже существует.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Создать «$name»';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, добавлена';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, не добавлена';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, добавлена к некоторым заметкам';
  }

  @override
  String get tagSearchOrCreate => 'Найти или создать тег';

  @override
  String get tagsEmpty =>
      'Тегов пока нет. Введите название, чтобы создать тег.';

  @override
  String tagSheetLabel(String name) {
    return 'Тег $name';
  }

  @override
  String get tagColor => 'Цвет';

  @override
  String get tagRename => 'Переименовать тег';

  @override
  String get tagDelete => 'Удалить тег';

  @override
  String tagDeleteTitle(String name) {
    return 'Удалить тег «$name»?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Тег будет убран из $count заметок. Сами заметки не будут удалены.',
      many: 'Тег будет убран из $count заметок. Сами заметки не будут удалены.',
      few: 'Тег будет убран из $count заметок. Сами заметки не будут удалены.',
      one: 'Тег будет убран из $count заметки. Сами заметки не будут удалены.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused => 'Этот тег не используется в заметках.';

  @override
  String tagDeleted(String name) {
    return 'Тег «$name» удалён';
  }

  @override
  String get tagNew => 'Новый тег';

  @override
  String get tagNamePreview => 'название тега';

  @override
  String get tagNameHint => 'Название тега';

  @override
  String get tagCreate => 'Создать тег';

  @override
  String get tagRenameAction => 'Переименовать';

  @override
  String get colorRed => 'Красный';

  @override
  String get colorPink => 'Розовый';

  @override
  String get colorPurple => 'Фиолетовый';

  @override
  String get colorDeepPurple => 'Тёмно-фиолетовый';

  @override
  String get colorIndigo => 'Индиго';

  @override
  String get colorBlue => 'Синий';

  @override
  String get colorLightBlue => 'Голубой';

  @override
  String get colorCyan => 'Бирюзовый';

  @override
  String get colorTeal => 'Сине-зелёный';

  @override
  String get colorGreen => 'Зелёный';

  @override
  String get colorLightGreen => 'Светло-зелёный';

  @override
  String get colorLime => 'Лаймовый';

  @override
  String get colorAmber => 'Янтарный';

  @override
  String get colorOrange => 'Оранжевый';

  @override
  String get colorDeepOrange => 'Тёмно-оранжевый';

  @override
  String get colorBrown => 'Коричневый';

  @override
  String get colorBlueGrey => 'Серо-синий';

  @override
  String get colorYellow => 'Жёлтый';

  @override
  String get syncSignedOutLead => 'Выполнен выход.';

  @override
  String get syncSignedOutText =>
      'Войдите снова, чтобы синхронизировать заметки.';

  @override
  String get syncSignInAgainTitle => 'Войти снова';

  @override
  String get syncSignInAgainMessage =>
      'Заметки останутся на этом телефоне и синхронизируются после входа.';

  @override
  String get syncServerOutdatedLead => 'Обновите сервер.';

  @override
  String get syncServerOutdatedText =>
      'Он устарел для синхронизации с этим приложением.';

  @override
  String get syncServerOutdatedTitle => 'Обновите сервер';

  @override
  String get syncServerOutdatedMessage =>
      'Сервер Anchor устарел для синхронизации с этим приложением. Обновите сервер, чтобы продолжить.';

  @override
  String get syncAppOutdatedLead => 'Обновите Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Приложение устарело для синхронизации с сервером.';

  @override
  String get syncAppOutdatedTitle => 'Обновите Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Приложение устарело для синхронизации с сервером Anchor. Обновите приложение, чтобы продолжить.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Пока что заметки останутся на этом телефоне.';
  }

  @override
  String get reminderAdd => 'Добавить напоминание';

  @override
  String get commonYesterday => 'Вчера';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count человек',
      many: '$count человек',
      few: '$count человека',
      one: '$count человек',
    );
    return '$_temp0';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count слов',
      many: '$count слов',
      few: '$count слова',
      one: '$count слово',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectTitle => 'Выберите заметки';

  @override
  String get noteUntitled => 'Без названия';

  @override
  String namesTwo(String first, String second) {
    return '$first и $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second и ещё $count человека',
      many: '$first, $second и ещё $count человек',
      few: '$first, $second и ещё $count человека',
      one: '$first, $second и ещё $count человек',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Эту заметку видите только вы.';

  @override
  String get shareLoadFailed =>
      'Не удалось загрузить список пользователей с доступом.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Доступ предоставлен $count людям.',
      many: 'Доступ предоставлен $count людям.',
      few: 'Доступ предоставлен $count людям.',
      one: 'Доступ предоставлен $count человеку.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Доступ предоставлен $count людям. Подключитесь к сети, чтобы узнать, у кого есть доступ.',
      many:
          'Доступ предоставлен $count людям. Подключитесь к сети, чтобы узнать, у кого есть доступ.',
      few:
          'Доступ предоставлен $count людям. Подключитесь к сети, чтобы узнать, у кого есть доступ.',
      one:
          'Доступ предоставлен $count человеку. Подключитесь к сети, чтобы узнать, у кого есть доступ.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Доступ предоставлен: $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Доступ предоставлен $count пользователям',
      many: 'Доступ предоставлен $count пользователям',
      few: 'Доступ предоставлен $count пользователям',
      one: 'Доступ предоставлен $count пользователю',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Может просматривать';

  @override
  String get shareCanEdit => 'Может редактировать';

  @override
  String dayTodayAt(String time) {
    return 'Сегодня в $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'Вчера в $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date в $time';
  }

  @override
  String get editedToday => 'Изменено сегодня';

  @override
  String get editedYesterday => 'Изменено вчера';

  @override
  String editedOn(String date) {
    return 'Изменено: $date';
  }

  @override
  String get editedJustNow => 'Изменено только что';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменено $count минут назад',
      many: 'Изменено $count минут назад',
      few: 'Изменено $count минуты назад',
      one: 'Изменено $count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Изменено сегодня в $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Изменено вчера в $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Изменено $date в $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Заметки здесь удаляются через $count дней.',
      many: 'Заметки здесь удаляются через $count дней.',
      few: 'Заметки здесь удаляются через $count дня.',
      one: 'Заметки здесь удаляются через $count день.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалённые заметки хранятся здесь $count дней.',
      many: 'Удалённые заметки хранятся здесь $count дней.',
      few: 'Удалённые заметки хранятся здесь $count дня.',
      one: 'Удалённые заметки хранятся здесь $count день.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Будет удалено $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Будет удалено через $count дней.',
      many: 'Будет удалено через $count дней.',
      few: 'Будет удалено через $count дня.',
      one: 'Будет удалено через $count день.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Версия сохраняется при каждом изменении заметки и хранится $count дней.',
      many:
          'Версия сохраняется при каждом изменении заметки и хранится $count дней.',
      few:
          'Версия сохраняется при каждом изменении заметки и хранится $count дня.',
      one:
          'Версия сохраняется при каждом изменении заметки и хранится $count день.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменения старше чем $count дней удаляются.',
      many: 'Изменения старше чем $count дней удаляются.',
      few: 'Изменения старше чем $count дня удаляются.',
      one: 'Изменения старше чем $count день удаляются.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Предыдущая версия';

  @override
  String get historyNotSaved => 'Не сохранено';

  @override
  String get historyBeforeRestore => 'До восстановления';

  @override
  String get historySomeone => 'Кто-то';

  @override
  String get historyYou => 'Вы';

  @override
  String get navNotes => 'Заметки';

  @override
  String get navArchive => 'Архив';

  @override
  String get navTrash => 'Корзина';

  @override
  String drawerAccount(String name) {
    return '$name, настройки';
  }

  @override
  String shareNowCanView(String person) {
    return '$person теперь может просматривать';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person теперь может редактировать';
  }

  @override
  String get revisionComparedCurrent => 'В сравнении с текущей версией';

  @override
  String revisionComparedTodayAt(String time) {
    return 'В сравнении с версией за сегодня в $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'В сравнении с версией за вчера в $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'В сравнении с версией за $date в $time';
  }

  @override
  String get listArchiveLine => 'Скрыто из заметок';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удаляется через $count дней',
      many: 'Удаляется через $count дней',
      few: 'Удаляется через $count дня',
      one: 'Удаляется через $count день',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved => 'Нет сети · изменения сохраняются на телефоне';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нет сети · ожидают синхронизации: $count изменений',
      many: 'Нет сети · ожидают синхронизации: $count изменений',
      few: 'Нет сети · ожидают синхронизации: $count изменения',
      one: 'Нет сети · ожидают синхронизации: $count изменение',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'Не удалось синхронизировать';

  @override
  String listTitleMenu(String title) {
    return '$title, открыть меню';
  }

  @override
  String get searchNotes => 'Поиск заметок';

  @override
  String get searchArchive => 'Поиск в архиве';

  @override
  String get searchTrash => 'Поиск в корзине';

  @override
  String get actionTag => 'Тег';

  @override
  String get actionPin => 'Закрепить';

  @override
  String get actionUnpin => 'Открепить';

  @override
  String get actionShare => 'Поделиться';

  @override
  String get actionHistory => 'История версий';

  @override
  String get actionMakeCopy => 'Создать копию';

  @override
  String get noteCopyMade => 'Копия создана';

  @override
  String get noteCopyFailed => 'Не удалось создать копию';

  @override
  String get actionUncheckAll => 'Снять все отметки';

  @override
  String get actionDeleteChecked => 'Удалить отмеченные пункты';

  @override
  String get actionArchive => 'В архив';

  @override
  String get actionUnarchive => 'Извлечь из архива';

  @override
  String get actionDelete => 'Удалить';

  @override
  String get actionRemove => 'Убрать';

  @override
  String get actionRestore => 'Восстановить';

  @override
  String get actionDeletePermanently => 'Удалить навсегда';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закреплено: $count заметок',
      many: 'Закреплено: $count заметок',
      few: 'Закреплено: $count заметки',
      one: 'Закреплено: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Откреплено: $count заметок',
      many: 'Откреплено: $count заметок',
      few: 'Откреплено: $count заметки',
      one: 'Откреплено: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Архивировано: $count заметок',
      many: 'Архивировано: $count заметок',
      few: 'Архивировано: $count заметки',
      one: 'Архивировано: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Извлечено из архива: $count заметок',
      many: 'Извлечено из архива: $count заметок',
      few: 'Извлечено из архива: $count заметки',
      one: 'Извлечено из архива: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сняты отметки: $count пунктов',
      many: 'Сняты отметки: $count пунктов',
      few: 'Сняты отметки: $count пункта',
      one: 'Сняты отметки: $count пункт',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено отмеченных пунктов: $count пунктов',
      many: 'Удалено отмеченных пунктов: $count пунктов',
      few: 'Удалено отмеченных пунктов: $count пункта',
      one: 'Удалено отмеченных пунктов: $count пункт',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Восстановлено: $count заметок',
      many: 'Восстановлено: $count заметок',
      few: 'Восстановлено: $count заметки',
      one: 'Восстановлено: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено навсегда: $count заметок',
      many: 'Удалено навсегда: $count заметок',
      few: 'Удалено навсегда: $count заметки',
      one: 'Удалено навсегда: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перемещено в корзину: $count заметок',
      many: 'Перемещено в корзину: $count заметок',
      few: 'Перемещено в корзину: $count заметки',
      one: 'Перемещено в корзину: $count заметка',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Убрано из ваших заметок: $count заметок',
      many: 'Убрано из ваших заметок: $count заметок',
      few: 'Убрано из ваших заметок: $count заметки',
      one: 'Убрано из ваших заметок: $count заметка',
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
      other: 'В корзину перемещено: $count заметок.',
      many: 'В корзину перемещено: $count заметок.',
      few: 'В корзину перемещено: $count заметки.',
      one: 'В корзину перемещено: $count заметка.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Убрано из ваших заметок: $count заметок.',
      many: 'Убрано из ваших заметок: $count заметок.',
      few: 'Убрано из ваших заметок: $count заметки.',
      one: 'Убрано из ваших заметок: $count заметка.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle => 'Убрать заметку из ваших заметок?';

  @override
  String get notesRemoveSharedMessage =>
      'Чтобы снова её увидеть, владелец должен повторно предоставить вам доступ.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count заметок?',
      many: 'Удалить $count заметок?',
      few: 'Удалить $count заметки?',
      one: 'Удалить $count заметку?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Из ваших заметок будут убраны $count заметок, которыми с вами поделились. Чтобы увидеть их снова, попросите владельцев повторно предоставить доступ.',
      many:
          'Из ваших заметок будут убраны $count заметок, которыми с вами поделились. Чтобы увидеть их снова, попросите владельцев повторно предоставить доступ.',
      few:
          'Из ваших заметок будут убраны $count заметки, которыми с вами поделились. Чтобы увидеть их снова, попросите владельцев повторно предоставить доступ.',
      one:
          'Из ваших заметок будет убрана $count заметка, которой с вами поделились. Чтобы увидеть её снова, попросите владельца повторно предоставить доступ.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle => 'Удалить заметку навсегда?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить навсегда $count заметок?',
      many: 'Удалить навсегда $count заметок?',
      few: 'Удалить навсегда $count заметки?',
      one: 'Удалить навсегда $count заметку?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Это действие нельзя отменить. Люди, с которыми вы поделились заметками, тоже потеряют доступ.',
      many:
          'Это действие нельзя отменить. Люди, с которыми вы поделились заметками, тоже потеряют доступ.',
      few:
          'Это действие нельзя отменить. Люди, с которыми вы поделились заметками, тоже потеряют доступ.',
      one:
          'Это действие нельзя отменить. Люди, с которыми вы поделились заметкой, тоже потеряют доступ.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Очистить корзину';

  @override
  String get trashNothing => 'Нечего удалять';

  @override
  String get trashEmptyTitle => 'Очистить корзину?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Будет удалено навсегда: $count заметок. Это действие нельзя отменить.',
      many:
          'Будет удалено навсегда: $count заметок. Это действие нельзя отменить.',
      few:
          'Будет удалено навсегда: $count заметки. Это действие нельзя отменить.',
      one:
          'Будет удалено навсегда: $count заметка. Это действие нельзя отменить.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Корзина очищена';

  @override
  String get listViewOptions => 'Параметры отображения';

  @override
  String searchTag(String tag) {
    return 'Поиск #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Нет результатов по запросу «$query»';
  }

  @override
  String get searchNoResultsHelp =>
      'Проверьте написание или попробуйте другие слова.';

  @override
  String get archiveEmptyTitle => 'Нет заметок в архиве';

  @override
  String get archiveEmptyHelp =>
      'Архивируйте заметки, которые хотите сохранить, но не хотите видеть каждый день.';

  @override
  String get trashEmptyStateTitle => 'Корзина пуста';

  @override
  String tagEmptyTitle(String tag) {
    return 'Нет заметок с тегом #$tag';
  }

  @override
  String get tagEmptyHelp =>
      'Новые заметки, созданные здесь, получат этот тег.';

  @override
  String get notesLoading => 'Загрузка заметок';

  @override
  String get notesEmptyTitle => 'Заметок пока нет';

  @override
  String get notesEmptyHelp =>
      'Нажмите «Новая заметка», чтобы создать первую заметку.';

  @override
  String get notesLoadFailedTitle => 'Не удалось загрузить заметки';

  @override
  String get notesLoadFailedHelp =>
      'Проверьте подключение и повторите попытку.';

  @override
  String get notesLoadPausedHelp =>
      'Заметки появятся здесь после синхронизации.';

  @override
  String get noteNew => 'Новая заметка';

  @override
  String get cardNotSynced => 'Ещё не синхронизировано';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count изображений',
      many: '$count изображений',
      few: '$count изображения',
      one: '$count изображение',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Заметкой делится $name';
  }

  @override
  String get actionSharing => 'Общий доступ';

  @override
  String get actionMoveToTrash => 'В корзину';

  @override
  String get actionRemoveFromMine => 'Убрать из моих заметок';

  @override
  String get readOnlyInTrash => 'В корзине.';

  @override
  String get readOnlyViewOnly => 'Только просмотр.';

  @override
  String get readOnlyOwnerEdits => 'Редактировать может только владелец.';

  @override
  String readOnlySharedBy(String name) {
    return 'Поделился: $name.';
  }

  @override
  String get noteArchived => 'В архиве';

  @override
  String get tagAdd => 'Добавить тег';

  @override
  String tagRemoveNamed(String tag) {
    return 'Убрать $tag';
  }

  @override
  String get starterList => 'Список';

  @override
  String get starterAttachment => 'Изображение или аудио';

  @override
  String get attachmentPictureDeleted => 'Изображение удалено';

  @override
  String get attachmentVoiceDeleted => 'Голосовая заметка удалена';

  @override
  String get attachmentAddLabel => 'Добавить изображение или аудио';

  @override
  String get attachmentAdd => 'Добавить';

  @override
  String get pullOffline =>
      'Нет подключения к интернету. Изменения сохраняются на этом телефоне.';

  @override
  String get pullSyncing => 'Синхронизация…';

  @override
  String get pullUpToDate => 'Всё синхронизировано';

  @override
  String get pullFailed =>
      'Не удалось синхронизировать. Изменения сохраняются на этом телефоне.';

  @override
  String get searchClear => 'Очистить поиск';

  @override
  String get lineText => 'Текст';

  @override
  String get lineH1 => 'Заголовок 1';

  @override
  String get lineH2 => 'Заголовок 2';

  @override
  String get lineH3 => 'Заголовок 3';

  @override
  String get lineChecklist => 'Список задач';

  @override
  String get lineBullet => 'Маркированный список';

  @override
  String get lineNumbered => 'Нумерованный список';

  @override
  String get lineQuote => 'Цитата';

  @override
  String get lineCode => 'Блок кода';

  @override
  String get editorLink => 'Ссылка';

  @override
  String get slashWordsChecklist =>
      'todo to-do task checkbox list задача список флажок';

  @override
  String get slashWordsH1 => 'h1 title заголовок';

  @override
  String get slashWordsH2 => 'h2 subtitle subheading подзаголовок';

  @override
  String get slashWordsH3 => 'h3 subheading подзаголовок';

  @override
  String get slashWordsBullet => 'unordered ul dashes маркированный список';

  @override
  String get slashWordsNumbered => 'ordered ol нумерованный список';

  @override
  String get slashWordsQuote => 'blockquote citation цитата';

  @override
  String get slashWordsCode => 'pre snippet код';

  @override
  String get slashWordsText => 'paragraph plain normal body текст абзац';

  @override
  String get slashWordsLink => 'url web address ссылка адрес';

  @override
  String get slashWordsAttachment =>
      'image img photo file voice recording attachment изображение фото файл аудио запись вложение';

  @override
  String get barFormatting => 'Форматирование';

  @override
  String get barList => 'Список';

  @override
  String get barSelected => 'Выделенный текст';

  @override
  String get barStyles => 'Стили текста';

  @override
  String get barColors => 'Цвета выделения';

  @override
  String get barLineStyles => 'Стили строк';

  @override
  String get toolOutdent => 'Уменьшить отступ';

  @override
  String get toolIndent => 'Увеличить отступ';

  @override
  String get toolBold => 'Полужирный';

  @override
  String get toolItalic => 'Курсив';

  @override
  String get toolUnderline => 'Подчёркивание';

  @override
  String get toolStrikethrough => 'Зачёркивание';

  @override
  String get toolInlineCode => 'Встроенный код';

  @override
  String get toolClearFormatting => 'Очистить форматирование';

  @override
  String get toolHighlight => 'Выделить цветом';

  @override
  String get toolRemoveHighlight => 'Убрать выделение';

  @override
  String get toolRedo => 'Повторить';

  @override
  String get toolHideKeyboard => 'Скрыть клавиатуру';

  @override
  String get editorEmptyItem => 'Пустой пункт';

  @override
  String get editorLinkCopied => 'Ссылка скопирована';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отмеченных пунктов',
      many: '$count отмеченных пунктов',
      few: '$count отмеченных пункта',
      one: '$count отмеченный пункт',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Добавить ссылку';

  @override
  String get linkEdit => 'Изменить ссылку';

  @override
  String get linkTextHint => 'Текст';

  @override
  String get commonOpen => 'Открыть';

  @override
  String get commonEdit => 'Изменить';

  @override
  String get commonRemove => 'Убрать';

  @override
  String get editorSlashHint => 'Введите / для дополнительных действий';

  @override
  String get editorPlaceholder => 'Начните писать';

  @override
  String get editorEmbedPicture => 'Изображение';

  @override
  String get editorEmbedVideo => 'Видео';

  @override
  String get editorEmbedUnsupported => 'Неподдерживаемое содержимое';

  @override
  String get commonTryAgain => 'Повторить';

  @override
  String get historyCurrent => 'Текущая версия';

  @override
  String get historySavedOnPhone => 'Сохранено на этом телефоне';

  @override
  String get historyNoChanges => 'Нет изменений';

  @override
  String get historyEmptyTitle => 'Предыдущих версий пока нет';

  @override
  String get historyFetchFailed =>
      'Не удалось проверить версии с других устройств.';

  @override
  String get historyOffline =>
      'Подключитесь к интернету, чтобы увидеть версии с других устройств.';

  @override
  String diffAdded(int count) {
    return 'Добавлено: $count';
  }

  @override
  String diffRemoved(int count) {
    return 'Удалено: $count';
  }

  @override
  String diffChanged(int count) {
    return 'Изменено: $count';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено: $count строк',
      many: 'Добавлено: $count строк',
      few: 'Добавлено: $count строки',
      one: 'Добавлено: $count строка',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено: $count строк',
      many: 'Удалено: $count строк',
      few: 'Удалено: $count строки',
      one: 'Удалено: $count строка',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменено: $count строк',
      many: 'Изменено: $count строк',
      few: 'Изменено: $count строки',
      one: 'Изменено: $count строка',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать $count неизменённых строк',
      many: 'Показать $count неизменённых строк',
      few: 'Показать $count неизменённые строки',
      one: 'Показать $count неизменённую строку',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count неизменённых строк',
      many: '$count неизменённых строк',
      few: '$count неизменённые строки',
      one: '$count неизменённая строка',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Добавлено:';

  @override
  String get diffRemovedMark => 'Удалено:';

  @override
  String get diffChangedMark => 'Изменено:';

  @override
  String get diffCheckedMark => 'Отмечено:';

  @override
  String get diffUncheckedMark => 'Не отмечено:';

  @override
  String get diffRemovedTitle => 'Удалённый заголовок:';

  @override
  String get diffAddedTitle => 'Добавленный заголовок:';

  @override
  String get revisionNotSavedLead => 'Не сохранено.';

  @override
  String get revisionNotSavedText =>
      'Изменение не сохранено, поскольку заметка была изменена на другом устройстве раньше. Восстановите эту версию или скопируйте нужное.';

  @override
  String get revisionAlreadyMatches => 'Заметка уже соответствует этой версии';

  @override
  String get revisionRestoreFailed => 'Не удалось восстановить эту версию';

  @override
  String get revisionRestoring => 'Восстановление…';

  @override
  String get revisionBackToList => 'Вернуться к списку версий';

  @override
  String get revisionNewer => 'Более новая версия';

  @override
  String get revisionOlder => 'Более старая версия';

  @override
  String revisionPosition(int index, int count) {
    return '$index из $count';
  }

  @override
  String get revisionGone => 'Эта версия больше недоступна.';

  @override
  String get revisionSameAsNext => 'Текст совпадает со следующей версией.';

  @override
  String get revisionSameAsCurrent => 'Текст совпадает с текущей версией.';

  @override
  String get revisionEmpty => 'Эта версия пуста.';

  @override
  String shareFailed(String name) {
    return 'Не удалось предоставить доступ: $name';
  }

  @override
  String shareAccessFor(String name) {
    return 'Доступ для $name';
  }

  @override
  String shareRevoked(String name) {
    return 'Доступ отозван: $name';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'Не удалось отозвать доступ: $name';
  }

  @override
  String shareChangeFailed(String name) {
    return 'Не удалось изменить права доступа: $name';
  }

  @override
  String get shareSubtitle =>
      'Добавленные люди увидят эту заметку в своём списке.';

  @override
  String get shareOffline =>
      'Подключитесь к интернету, чтобы поделиться заметкой.';

  @override
  String get shareSearchHint => 'Добавить людей по имени или адресу почты';

  @override
  String get shareNoMatches =>
      'Никого не найдено. Можно добавить только пользователей с учётной записью на этом сервере.';

  @override
  String get shareRecent => 'С кем вы недавно делились';

  @override
  String get sharePeople => 'Люди';

  @override
  String shareAddPerson(String name) {
    return 'Добавить $name';
  }

  @override
  String get shareWithAccess => 'Люди с доступом';

  @override
  String shareYou(String name) {
    return '$name (вы)';
  }

  @override
  String get shareOwner => 'Владелец';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Изменить доступ для $name';
  }

  @override
  String get commonOffline => 'Нет сети';

  @override
  String commonDeleteItem(String name) {
    return 'Удалить $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index из $count';
  }

  @override
  String get addToNote => 'Добавить в заметку';

  @override
  String get addAudioFormats =>
      'Anchor поддерживает аудиоформаты MP3, WAV, M4A, OGG и AAC';

  @override
  String get addPhotoUnsupported =>
      'Не удалось добавить фото. Попробуйте JPEG или PNG.';

  @override
  String get addMicDenied =>
      'Разрешите доступ к микрофону в настройках, чтобы записывать аудио';

  @override
  String get addTakePhoto => 'Сделать фото';

  @override
  String get addChoosePhoto => 'Выбрать фото';

  @override
  String get addRecordAudio => 'Записать аудио';

  @override
  String get addAudioFile => 'Аудиофайл';

  @override
  String get recordingTitle => 'Запись';

  @override
  String get recordingHelp =>
      'Говорите обычным голосом. До загрузки запись хранится на этом телефоне.';

  @override
  String get recordingReviewTitle => 'Ваша запись';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count секунд. Прослушайте запись, затем сохраните её или запишите заново.',
      many:
          '$count секунд. Прослушайте запись, затем сохраните её или запишите заново.',
      few:
          '$count секунды. Прослушайте запись, затем сохраните её или запишите заново.',
      one:
          '$count секунда. Прослушайте запись, затем сохраните её или запишите заново.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Достигнута максимальная длительность. Прослушайте запись, затем сохраните её или запишите заново.';

  @override
  String recordingElapsed(String time) {
    return 'Запись, $time';
  }

  @override
  String get recordingStop => 'Остановить';

  @override
  String get recordingDiscard => 'Отменить';

  @override
  String get recordingAgain => 'Ещё раз';

  @override
  String get voiceOffline =>
      'Голосовую заметку можно будет прослушать после подключения к сети';

  @override
  String get voiceNote => 'Голосовая заметка';

  @override
  String get voiceLoadFailed => 'Не удалось загрузить';

  @override
  String get attachmentUploading => 'Загрузка…';

  @override
  String get attachmentUploadFailed => 'Не удалось загрузить';

  @override
  String voicePosition(String name) {
    return 'Позиция в $name';
  }

  @override
  String get pictureAllowPhotos =>
      'Разрешите доступ к фотографиям в настройках, чтобы сохранять изображения';

  @override
  String get pictureSaved => 'Сохранено в фото';

  @override
  String get pictureSaveFailed => 'Не удалось сохранить изображение';

  @override
  String get pictureOffline => 'Изображение появится после подключения к сети';

  @override
  String get pictureLoadFailed => 'Не удалось загрузить изображение';

  @override
  String get pictureSaveToPhotos => 'Сохранить в фото';

  @override
  String attachmentRetry(String name) {
    return 'Повторить: $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, открыть';
  }

  @override
  String get groupPinned => 'Закреплённые';

  @override
  String get groupOthers => 'Остальные';

  @override
  String get groupArchived => 'В архиве';

  @override
  String get noteBackground => 'Фон';

  @override
  String get notePattern => 'Узор';

  @override
  String get noteColorDefault => 'По умолчанию';

  @override
  String get patternDots => 'Точки';

  @override
  String get patternGrid => 'Сетка';

  @override
  String get patternLines => 'Линии';

  @override
  String get patternWaves => 'Волны';

  @override
  String get patternGroceries => 'Продукты';

  @override
  String get patternMusic => 'Музыка';

  @override
  String get patternTravel => 'Путешествия';

  @override
  String get patternCode => 'Код';

  @override
  String get viewLayout => 'Расположение';

  @override
  String get viewMasonry => 'Плитка';

  @override
  String get viewGrid => 'Сетка';

  @override
  String get viewList => 'Список';

  @override
  String get viewSortBy => 'Сортировка';

  @override
  String get viewDateEdited => 'Дате изменения';

  @override
  String get viewDateCreated => 'Дата создания';

  @override
  String get viewTitle => 'Названию';

  @override
  String get viewAtoZ => 'От А до Я';

  @override
  String get viewZtoA => 'От Я до А';

  @override
  String get viewNewestFirst => 'Сначала новые';

  @override
  String get viewOldestFirst => 'Сначала старые';

  @override
  String get noteUnsynced => 'Изменения ещё не синхронизированы';

  @override
  String get noteOnThisPhone => 'На этом телефоне';

  @override
  String get noteGone => 'Заметка больше недоступна';

  @override
  String get reminderRemoved => 'Напоминание удалено';

  @override
  String get versionRestored => 'Версия восстановлена';

  @override
  String get attachmentPictureAdded => 'Изображение добавлено';

  @override
  String get attachmentVoiceAdded => 'Голосовая заметка добавлена';

  @override
  String get attachmentPictureAddedOffline =>
      'Изображение добавлено. Оно загрузится после подключения к сети.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Голосовая заметка добавлена. Она загрузится после подключения к сети.';

  @override
  String get attachmentPictureAddFailed => 'Не удалось добавить изображение';

  @override
  String get attachmentVoiceAddFailed =>
      'Не удалось добавить голосовую заметку';

  @override
  String get attachmentAudioAdded => 'Аудиофайл добавлен';

  @override
  String get attachmentAudioAddedOffline =>
      'Аудиофайл добавлен. Он загрузится после подключения к сети.';

  @override
  String get attachmentAudioAddFailed => 'Не удалось добавить аудиофайл';

  @override
  String get attachmentTooBig => 'Нельзя добавить файл размером более 50 МБ.';

  @override
  String get attachmentAudioDeleted => 'Аудиофайл удалён';

  @override
  String get audioFileOffline =>
      'Аудиофайл можно будет прослушать после подключения к сети';

  @override
  String get noteTitleHint => 'Заголовок';

  @override
  String get viewOrder => 'Порядок';

  @override
  String get editorDragHint => 'Перетащите, чтобы изменить порядок';

  @override
  String get slashMenuLabel => 'Вставить';

  @override
  String get slashNoResults => 'Ничего не найдено';

  @override
  String get noteColor => 'Цвет';

  @override
  String cardChecked(int count) {
    return 'Выполнено: $count';
  }

  @override
  String cardAllChecked(int count) {
    return 'Выполнено всё: $count';
  }

  @override
  String get shareSheetTitle => 'Новая заметка';

  @override
  String shareTag(String name) {
    return 'Тег $name';
  }

  @override
  String get shareSignIn =>
      'Войдите в Anchor, чтобы сохранить то, чем вы делитесь.';

  @override
  String get shareOpenApp => 'Открыть Anchor';

  @override
  String get shareNothing => 'Здесь нет ничего, что Anchor может сохранить.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось добавить: $count файлов.',
      many: 'Не удалось добавить: $count файлов.',
      few: 'Не удалось добавить: $count файла.',
      one: 'Не удалось добавить: $count файл.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Нельзя добавить: $count файлов. Anchor поддерживает изображения и аудио.',
      many:
          'Нельзя добавить: $count файлов. Anchor поддерживает изображения и аудио.',
      few:
          'Нельзя добавить: $count файла. Anchor поддерживает изображения и аудио.',
      one:
          'Нельзя добавить: $count файл. Anchor поддерживает изображения и аудио.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Размер превышает 50 МБ, поэтому нельзя добавить: $count файлов.',
      many: 'Размер превышает 50 МБ, поэтому нельзя добавить: $count файлов.',
      few: 'Размер превышает 50 МБ, поэтому нельзя добавить: $count файла.',
      one: 'Размер превышает 50 МБ, поэтому нельзя добавить: $count файл.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Добавляются только первые 20 файлов.';

  @override
  String shareRemoveItem(String name) {
    return 'Удалить $name';
  }

  @override
  String get widgetNotesName => 'Заметки';

  @override
  String get widgetNotesDescription =>
      'Заметки в виде карточек: все, закреплённые или с выбранным тегом.';

  @override
  String get widgetNoteName => 'Заметка';

  @override
  String get widgetNoteDescription =>
      'Одна заметка на главном экране. Задачи можно отмечать прямо в виджете.';

  @override
  String get widgetCaptureName => 'Быстрое создание';

  @override
  String get widgetCaptureDescription =>
      'Создавайте заметки и списки задач, фотографируйте или записывайте голосовые заметки одним касанием.';

  @override
  String get widgetRemindersName => 'Напоминания';

  @override
  String get widgetRemindersDescription =>
      'Ближайшие напоминания в цветах соответствующих заметок.';

  @override
  String get widgetCaptureNote => 'Заметка';

  @override
  String get widgetCapturePhoto => 'Фото';

  @override
  String get widgetCaptureVoice => 'Голос';

  @override
  String widgetItemsLeft(int count) {
    return 'Осталось: $count';
  }

  @override
  String widgetItemsChecked(int count) {
    return 'Отмечено: $count';
  }

  @override
  String widgetMore(int count) {
    return 'Ещё: $count';
  }

  @override
  String get widgetSignedOut => 'Войдите, чтобы увидеть свои заметки';

  @override
  String get widgetEmpty => 'Заметок пока нет';

  @override
  String get widgetEmptyHint => 'Нажмите +, чтобы создать первую заметку.';

  @override
  String get widgetNoteGone => 'Эта заметка недоступна';

  @override
  String get widgetPickAnotherIos =>
      'Нажмите и удерживайте, чтобы выбрать другую заметку.';

  @override
  String get widgetPickAnother => 'Нажмите, чтобы выбрать другую заметку.';

  @override
  String get widgetViewOnly => 'Только просмотр';

  @override
  String get widgetNoReminders => 'Нет предстоящих напоминаний';

  @override
  String get widgetAddItem => 'Добавить пункт';

  @override
  String get widgetShow => 'Показывать';

  @override
  String get widgetShowAll => 'Все заметки';

  @override
  String get widgetShowPinned => 'Закреплённые заметки';

  @override
  String get widgetShowTag => 'Заметки с тегом';

  @override
  String get widgetTag => 'Тег';

  @override
  String get widgetChooseNotes => 'Выберите, что показывать в виджете';

  @override
  String get widgetChooseNote => 'Выберите заметку';

  @override
  String get widgetTickItem => 'Отметить пункт как выполненный';

  @override
  String get widgetNewChecklist => 'Новый список задач';

  @override
  String get widgetRecordVoiceNote => 'Записать голосовую заметку';

  @override
  String get widgetSetupNoteHint => 'Она появится на главном экране.';

  @override
  String get widgetSetupNotesTitle => 'Виджет «Заметки»';

  @override
  String get widgetShowAllHint => 'В том же порядке, что и в вашем списке';

  @override
  String get widgetShowPinnedHint => 'Только закреплённые заметки';

  @override
  String get widgetShowTagHint => 'Только заметки с этим тегом';

  @override
  String get widgetNoTags => 'У вас пока нет тегов.';

  @override
  String get widgetNotLoaded => 'Здесь появятся ваши заметки';

  @override
  String get widgetNoPinned => 'Нет закреплённых заметок';

  @override
  String get widgetNoPinnedHint =>
      'Закрепите заметку, чтобы она появилась здесь.';

  @override
  String get widgetNoTagged => 'Нет заметок с этим тегом';

  @override
  String get widgetChecked => 'Отмечено';

  @override
  String get widgetNotChecked => 'Не отмечено';

  @override
  String get nativeCameraUse =>
      'Anchor использует камеру для съёмки фотографий для заметок и профиля.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor использует микрофон для записи голосовых заметок.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor использует медиатеку, чтобы добавлять изображения в заметки и выбирать фото профиля.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor сохраняет изображения из заметок в медиатеку.';

  @override
  String get nativeMusicUse =>
      'Anchor использует музыкальную библиотеку для добавления аудиофайлов в заметки.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor подключается к вашему серверу, если он находится в локальной сети.';

  @override
  String get settingsLanguage => 'Язык';

  @override
  String get languageName => 'Русский';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
