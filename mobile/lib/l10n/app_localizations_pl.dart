// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Wstecz';

  @override
  String get commonCancel => 'Anuluj';

  @override
  String get commonClose => 'Zamknij';

  @override
  String get commonDone => 'Gotowe';

  @override
  String get commonMenu => 'Menu';

  @override
  String get commonCloseMenu => 'Zamknij menu';

  @override
  String get commonShowPassword => 'Pokaż hasło';

  @override
  String get commonHidePassword => 'Ukryj hasło';

  @override
  String get commonSelectedNotes => 'Zaznaczone notatki';

  @override
  String get commonPlay => 'Odtwórz';

  @override
  String get commonPause => 'Wstrzymaj';

  @override
  String commonPlayItem(String name) {
    return 'Odtwórz $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Wstrzymaj $name';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, włączone';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, wyłączone';
  }

  @override
  String get formOffline =>
      'Jesteś offline. Połącz się z internetem, aby kontynuować.';

  @override
  String get linkInvalid => 'Nieprawidłowy link';

  @override
  String get linkCantOpen => 'Nie udało się otworzyć linku';

  @override
  String get densityDefault => 'Domyślna';

  @override
  String get densityCompact => 'Kompaktowa';

  @override
  String get noteFontSans => 'Bezszeryfowa';

  @override
  String get noteFontSerif => 'Szeryfowa';

  @override
  String get noteFontMono => 'Stała szerokość';

  @override
  String get textSizeSmall => 'Mały';

  @override
  String get textSizeDefault => 'Domyślny';

  @override
  String get textSizeLarge => 'Duży';

  @override
  String get errorOffline => 'Brak połączenia z internetem.';

  @override
  String get errorTimeout => 'Serwer odpowiadał zbyt długo.';

  @override
  String get errorCertificate => 'Certyfikat serwera nie jest zaufany.';

  @override
  String get errorCancelled => 'Żądanie zostało anulowane.';

  @override
  String get errorSignInAgain => 'Zaloguj się ponownie, aby kontynuować.';

  @override
  String get errorForbidden => 'Nie masz uprawnień do tej akcji.';

  @override
  String get errorNotFound => 'Nie znaleziono elementu.';

  @override
  String get errorIncompatible =>
      'Ta aplikacja i Twój serwer nie są zgodne. Zaktualizuj je, aby kontynuować.';

  @override
  String get errorCheckInput => 'Sprawdź wprowadzone dane.';

  @override
  String get errorGeneric => 'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get errorServer =>
      'Wystąpił problem z serwerem. Spróbuj ponownie później.';

  @override
  String get commonSave => 'Zapisz';

  @override
  String get commonSaving => 'Zapisywanie…';

  @override
  String get commonUndo => 'Cofnij';

  @override
  String get fieldName => 'Imię i nazwisko';

  @override
  String get fieldNameHint => 'Twoje imię i nazwisko';

  @override
  String get fieldEmail => 'E-mail';

  @override
  String get fieldEmailHint => 'ty@example.com';

  @override
  String get fieldPassword => 'Hasło';

  @override
  String get fieldCurrentPassword => 'Obecne hasło';

  @override
  String get fieldNewPassword => 'Nowe hasło';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Co najmniej $count znaku.',
      many: 'Co najmniej $count znaków.',
      few: 'Co najmniej $count znaki.',
      one: 'Co najmniej 1 znak.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Wpisz swoje imię i nazwisko.';

  @override
  String get authEnterEmail => 'Wpisz adres e-mail.';

  @override
  String get authEnterValidEmail => 'Wpisz prawidłowy adres e-mail.';

  @override
  String get authEnterPassword => 'Wpisz hasło.';

  @override
  String get authEnterCurrentPassword => 'Wpisz obecne hasło.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Użyj co najmniej $count znaku.',
      many: 'Użyj co najmniej $count znaków.',
      few: 'Użyj co najmniej $count znaków.',
      one: 'Użyj co najmniej 1 znaku.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials => 'Nieprawidłowy e-mail lub hasło.';

  @override
  String get authPasswordless =>
      'To konto nie używa hasła. Zaloguj się przez swojego dostawcę.';

  @override
  String get authPendingApproval =>
      'Twoje konto czeka na zatwierdzenie przez administratora.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'Logowanie e-mailem i hasłem jest wyłączone. Zaloguj się przez $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'Rejestracja e-mailem i hasłem jest wyłączona. Zarejestruj się przez $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'Logowanie e-mailem i hasłem jest wyłączone na tym serwerze.';

  @override
  String get authPasswordSignUpOffHere =>
      'Rejestracja e-mailem i hasłem jest wyłączona na tym serwerze.';

  @override
  String get authRegistrationClosed => 'Ten serwer nie przyjmuje nowych kont.';

  @override
  String get authEmailTaken => 'Konto z tym adresem e-mail już istnieje.';

  @override
  String get authLastAdmin =>
      'Jesteś jedynym administratorem na tym serwerze. Najpierw nadaj uprawnienia administratora komuś innemu.';

  @override
  String get authWrongCurrentPassword => 'Obecne hasło jest nieprawidłowe.';

  @override
  String get authSamePassword => 'Nowe hasło musi się różnić od obecnego.';

  @override
  String get authUnreachable =>
      'Nie udało się połączyć z serwerem. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get authProviderNotSetUp =>
      'Logowanie przez dostawcę nie jest skonfigurowane na tym serwerze.';

  @override
  String get authProviderFailed =>
      'Nie udało się zalogować przez dostawcę. Spróbuj ponownie.';

  @override
  String authProviderFailedWith(String detail) {
    return 'Nie udało się zalogować przez dostawcę: $detail';
  }

  @override
  String get authSignIn => 'Zaloguj się';

  @override
  String get authSigningIn => 'Logowanie…';

  @override
  String authContinueWith(String provider) {
    return 'Kontynuuj z $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return 'Otwieranie $provider…';
  }

  @override
  String get authWelcomeBack => 'Witaj z powrotem';

  @override
  String get authSignInToAnchor => 'Zaloguj się, aby przejść do Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Zaloguj się do $server';
  }

  @override
  String get authOfflineSignIn =>
      'Jesteś offline. Połącz się z internetem, aby się zalogować.';

  @override
  String get authNewToAnchor => 'Pierwszy raz w Anchor?';

  @override
  String get authCreateAnAccount => 'Utwórz konto';

  @override
  String get authOr => 'lub';

  @override
  String get authCreateAccount => 'Utwórz konto';

  @override
  String get authCreatingAccount => 'Tworzenie konta…';

  @override
  String get authCreateYourAccount => 'Utwórz swoje konto';

  @override
  String get authApprovalNeeded =>
      'Nowe konta wymagają zatwierdzenia przez administratora przed zalogowaniem.';

  @override
  String get authRegisterSubtitle => 'Zacznij zapisywać swoje myśli.';

  @override
  String get authAlreadyHaveAccount => 'Masz już konto?';

  @override
  String authWelcomeName(String name) {
    return 'Witaj w Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Oczekiwanie na zatwierdzenie';

  @override
  String get authWaitingMessage =>
      'Administrator musi zatwierdzić Twoje konto, zanim się zalogujesz.';

  @override
  String get authBackToSignIn => 'Wróć do logowania';

  @override
  String get authTwoFactorTitle => 'Sprawdź aplikację uwierzytelniającą';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Wpisz 6-cyfrowy kod dla $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Wpisz 6-cyfrowy kod z aplikacji uwierzytelniającej.';

  @override
  String get authTwoFactorCodeLabel => 'Kod uwierzytelniający';

  @override
  String get authVerify => 'Zweryfikuj';

  @override
  String get authVerifying => 'Weryfikowanie…';

  @override
  String get authUseRecoveryCode => 'Użyj kodu zapasowego';

  @override
  String get authUseAuthenticatorCode => 'Użyj kodu z aplikacji';

  @override
  String get authRecoveryTitle => 'Użyj kodu zapasowego';

  @override
  String get authRecoverySubtitle =>
      'Wpisz jeden z kodów zapisanych przy włączaniu weryfikacji dwuetapowej. Każdy kod działa raz.';

  @override
  String get fieldRecoveryCode => 'Kod zapasowy';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Wpisz 6-cyfrowy kod.';

  @override
  String get authEnterRecoveryCode => 'Wpisz kod zapasowy.';

  @override
  String get authCodeIncorrect =>
      'Ten kod nie zadziałał. Sprawdź go i spróbuj ponownie.';

  @override
  String get authRecoveryCodeIncorrect =>
      'Ten kod zapasowy nie zadziałał. Sprawdź go i spróbuj ponownie.';

  @override
  String get authTwoFactorUnavailable =>
      'Weryfikacja dwuetapowa jest włączona na Twoim koncie, ale serwer nie może teraz sprawdzać kodów. Skontaktuj się z administratorem.';

  @override
  String get twoFactorRequiredByAdmin =>
      'Administrator wymaga weryfikacji dwuetapowej, więc musi pozostać włączona.';

  @override
  String get twoFactorSetupEnded => 'Ta konfiguracja wygasła. Zacznij od nowa.';

  @override
  String get authCodeExpired =>
      'Logowanie trwało zbyt długo. Zaloguj się ponownie.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Zbyt wiele błędnych kodów. Spróbuj ponownie za $minutes minuty.',
      many: 'Zbyt wiele błędnych kodów. Spróbuj ponownie za $minutes minut.',
      few: 'Zbyt wiele błędnych kodów. Spróbuj ponownie za $minutes minuty.',
      one: 'Zbyt wiele błędnych kodów. Spróbuj ponownie za 1 minutę.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeOffline =>
      'Jesteś offline. Połącz się z internetem, aby zweryfikować kod.';

  @override
  String get twoFactorTitle => 'Weryfikacja dwuetapowa';

  @override
  String get twoFactorHelp =>
      'Wymagaj kodu z aplikacji uwierzytelniającej przy każdym logowaniu hasłem.';

  @override
  String get twoFactorApp => 'Aplikacja uwierzytelniająca';

  @override
  String get twoFactorOn => 'Wł.';

  @override
  String get twoFactorOff => 'Wył.';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Włączono $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Nigdy nie używano';

  @override
  String get twoFactorLastUsedToday => 'Ostatnio użyto dzisiaj';

  @override
  String get twoFactorLastUsedYesterday => 'Ostatnio użyto wczoraj';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Ostatnio użyto $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Kody zapasowe';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Użyj jednego, jeśli stracisz dostęp do aplikacji uwierzytelniającej.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return 'Pozostało $count z $total';
  }

  @override
  String get twoFactorRequiredNotice =>
      'Administrator wymaga weryfikacji dwuetapowej. Włącz ją, aby móc dalej się logować.';

  @override
  String get twoFactorSetUp => 'Skonfiguruj';

  @override
  String get twoFactorReplace => 'Zmień aplikację uwierzytelniającą';

  @override
  String get twoFactorNewCodes => 'Wygeneruj nowe kody zapasowe';

  @override
  String get twoFactorTurnOff => 'Wyłącz weryfikację dwuetapową';

  @override
  String get twoFactorLoadFailed =>
      'Nie udało się wczytać ustawień weryfikacji dwuetapowej.';

  @override
  String get twoFactorOffline =>
      'Jesteś offline. Połącz się z internetem, aby zmienić ustawienia weryfikacji dwuetapowej.';

  @override
  String get twoFactorUnavailable =>
      'Weryfikacja dwuetapowa nie jest dostępna na tym serwerze.';

  @override
  String get twoFactorTurnOnTitle => 'Włącz weryfikację dwuetapową';

  @override
  String get twoFactorPasswordHint => 'Wpisz hasło, aby kontynuować.';

  @override
  String get twoFactorReplaceTitle => 'Zmień aplikację';

  @override
  String get twoFactorReplaceHint =>
      'Wpisz hasło i kod z obecnej aplikacji. Stara aplikacja przestanie działać po włączeniu nowej.';

  @override
  String get twoFactorTurnOffTitle => 'Wyłącz weryfikację dwuetapową';

  @override
  String get twoFactorTurnOffText =>
      'Będziesz logować się samym hasłem. Twoje kody zapasowe przestaną działać.';

  @override
  String get twoFactorNewCodesTitle => 'Nowe kody zapasowe';

  @override
  String get twoFactorNewCodesText =>
      'Twoje stare kody przestaną działać, gdy tylko wygenerujesz nowe.';

  @override
  String get twoFactorContinue => 'Dalej';

  @override
  String get twoFactorChecking => 'Sprawdzanie…';

  @override
  String get twoFactorTurningOff => 'Wyłączanie…';

  @override
  String get twoFactorGettingCodes => 'Pobieranie kodów…';

  @override
  String get twoFactorTurnedOff => 'Wyłączono weryfikację dwuetapową';

  @override
  String get twoFactorSetupTitle => 'Skonfiguruj aplikację';

  @override
  String get twoFactorSetupText =>
      'Aplikacja uwierzytelniająca będzie pokazywać nowy kod co 30 sekund.';

  @override
  String get twoFactorEnrollText =>
      'Administrator wymaga tego, aby dalej korzystać z Anchor. Zajmie to około minuty.';

  @override
  String get twoFactorSetupLoadFailed =>
      'Nie udało się rozpocząć konfiguracji.';

  @override
  String get twoFactorAddToApp =>
      'Dodaj Anchor do aplikacji uwierzytelniającej';

  @override
  String get twoFactorOpenApp => 'Otwórz aplikację uwierzytelniającą';

  @override
  String get twoFactorNoApp =>
      'Nie otwarto żadnej aplikacji uwierzytelniającej. Wpisz klucz ręcznie w swojej aplikacji.';

  @override
  String get twoFactorOrEnterKey => 'Lub wpisz ten klucz w aplikacji';

  @override
  String get twoFactorCopyKey => 'Kopiuj klucz';

  @override
  String get twoFactorKeyCopied => 'Skopiowano klucz';

  @override
  String get twoFactorEnterCode => 'Następnie wpisz 6-cyfrowy kod z aplikacji';

  @override
  String get twoFactorSignsOutOthers =>
      'Włączenie tej opcji wyloguje Cię ze wszystkich innych urządzeń.';

  @override
  String get twoFactorTurnOn => 'Włącz';

  @override
  String get twoFactorTurningOn => 'Włączanie…';

  @override
  String get twoFactorCodesTitle => 'Zapisz kody zapasowe';

  @override
  String get twoFactorCodesIntro =>
      'Jeśli zgubisz telefon, każdy z tych kodów pozwoli Ci się zalogować raz.';

  @override
  String get twoFactorCodesReplaced =>
      'Zastępują one Twoje stare kody. Każdy pozwala zalogować się raz.';

  @override
  String get twoFactorCodesShownOnce => 'Nie pokażemy ich ponownie.';

  @override
  String get twoFactorCodesCopied => 'Skopiowano kody';

  @override
  String get twoFactorCodesShare => 'Udostępnij';

  @override
  String get twoFactorCodesSaved => 'Kody są zapisane w bezpiecznym miejscu';

  @override
  String get twoFactorCodesFileTitle => 'Kody zapasowe Anchor';

  @override
  String get twoFactorCodesFileHint =>
      'Każdy kod działa raz. Przechowuj je w bezpiecznym miejscu.';

  @override
  String get authProviderEmailUnverified =>
      'Twój dostawca logowania nie zweryfikował tego adresu e-mail, więc nie może zalogować Cię na konto, które go używa. Zweryfikuj go u dostawcy lub zaloguj się e-mailem i hasłem.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Ten adres e-mail jest już powiązany z innym kontem u Twojego dostawcy logowania.';

  @override
  String get deleteAccountTitle => 'Usuń konto';

  @override
  String get deleteAccountWarning => 'Tej operacji nie można cofnąć.';

  @override
  String get deleteAccountMessage =>
      'Twoje konto, notatki, tagi, załączniki i przypomnienia zostaną trwale usunięte z tego serwera. Udostępnione przez Ciebie notatki przestaną być dostępne dla innych osób.';

  @override
  String get deleteAccountExport =>
      'Aby zachować kopię notatek, wyeksportuj je najpierw w Ustawieniach wersji przeglądarkowej.';

  @override
  String get deleteAccountPasswordHelp => 'Wpisz hasło, aby potwierdzić.';

  @override
  String get deleteAccountConfirm => 'Usuń konto';

  @override
  String get deleteAccountDeleting => 'Usuwanie…';

  @override
  String get deleteAccountDone => 'Konto usunięte';

  @override
  String get deleteAccountOffline =>
      'Jesteś offline. Połącz się z internetem, aby usunąć konto.';

  @override
  String get deleteAccountDialogTitle => 'Usunąć Twoje konto?';

  @override
  String get deleteAccountDialogMessage =>
      'Twoje konto i notatki zostaną trwale usunięte z tego serwera.';

  @override
  String get passwordTitle => 'Hasło';

  @override
  String get passwordChange => 'Zmień hasło';

  @override
  String get passwordChanging => 'Zmienianie…';

  @override
  String get passwordChanged =>
      'Hasło zmienione. Inne urządzenia zostały wylogowane.';

  @override
  String get passwordOffline =>
      'Jesteś offline. Połącz się z internetem, aby zmienić hasło.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSaved => 'Zapisano profil';

  @override
  String get profileOffline =>
      'Jesteś offline. Połącz się z internetem, aby zmienić profil.';

  @override
  String get profilePhoto => 'Zdjęcie profilowe';

  @override
  String get profilePhotoVisible =>
      'Mogą je zobaczyć osoby, którym udostępniasz notatki.';

  @override
  String get profileTakePhoto => 'Zrób zdjęcie';

  @override
  String get profileChoosePhoto => 'Wybierz zdjęcie';

  @override
  String get profileRemovePhoto => 'Usuń zdjęcie';

  @override
  String get profilePhotoUpdated => 'Zaktualizowano zdjęcie';

  @override
  String get profilePhotoUpdateFailed => 'Nie udało się zaktualizować zdjęcia';

  @override
  String get profilePhotoRemoved => 'Usunięto zdjęcie';

  @override
  String get profilePhotoRemoveFailed => 'Nie udało się usunąć zdjęcia';

  @override
  String get profileEmailAdminOnly =>
      'Tylko administrator może zmienić Twój adres e-mail.';

  @override
  String get profileChangePhoto => 'Zmień zdjęcie profilowe';

  @override
  String get commonContinue => 'Dalej';

  @override
  String commonExpandedItem(String label) {
    return '$label, rozwinięte';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, zwinięte';
  }

  @override
  String get serverTitle => 'Serwer';

  @override
  String get serverWelcome => 'Witaj w Anchor';

  @override
  String get serverSubtitle => 'Wpisz adres swojego serwera, aby zacząć.';

  @override
  String get serverAddress => 'Adres serwera';

  @override
  String get serverAddressHint => 'notes.example.com';

  @override
  String get serverConnecting => 'Łączenie…';

  @override
  String get serverAdvanced => 'Zaawansowane';

  @override
  String get serverSelfSigned => 'Zezwalaj na certyfikaty z podpisem własnym';

  @override
  String get serverSelfSignedWarning =>
      'Używaj tylko z serwerem, którym zarządzasz. Anchor nie może zweryfikować jego tożsamości.';

  @override
  String get serverCustomHeaders => 'Własne nagłówki';

  @override
  String get serverCustomHeadersHint =>
      'Wysyłane z każdym żądaniem. Dla proxy przed serwerem, np. Cloudflare Access.';

  @override
  String get serverAddHeader => 'Dodaj nagłówek';

  @override
  String get serverRemoveHeader => 'Usuń nagłówek';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Usuń $name';
  }

  @override
  String get serverHeaderRemoved => 'Usunięto nagłówek';

  @override
  String get serverHeaderNameLabel => 'Nazwa nagłówka';

  @override
  String get serverHeaderValueLabel => 'Wartość nagłówka';

  @override
  String get serverShowHeaderValue => 'Pokaż wartość';

  @override
  String get serverHideHeaderValue => 'Ukryj wartość';

  @override
  String get serverHeaderNameHint => 'Nazwa';

  @override
  String get serverHeaderValueHint => 'Wartość';

  @override
  String serverHeaderLimit(int max) {
    return 'Maksymalnie $max nagłówków.';
  }

  @override
  String get serverHeaderMissingName => 'Wpisz nazwę nagłówka.';

  @override
  String get serverHeaderInvalidName => 'Wpisz prawidłową nazwę nagłówka.';

  @override
  String get serverHeaderInvalidValue => 'Wpisz prawidłową wartość nagłówka.';

  @override
  String get serverHeaderReserved => 'Anchor sam ustawia ten nagłówek.';

  @override
  String get serverHeaderDuplicate => 'Ten nagłówek jest już dodany.';

  @override
  String get serverSelfHosted =>
      'Anchor wymaga własnego serwera (self-hosted).';

  @override
  String get serverEnterAddress => 'Wpisz adres serwera.';

  @override
  String get serverEnterValidAddress => 'Wpisz prawidłowy adres serwera.';

  @override
  String get serverConnectFailed =>
      'Nie udało się połączyć z serwerem. Spróbuj ponownie.';

  @override
  String serverNotAnchor(String host) {
    return '$host nie jest serwerem Anchor. Sprawdź adres.';
  }

  @override
  String serverUntrusted(String host) {
    return 'Nie udało się zweryfikować certyfikatu dla $host. Jeśli ma podpis własny, włącz opcję Zezwalaj na certyfikaty z podpisem własnym w sekcji Zaawansowane.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return 'Nie można połączyć się z $host. Sprawdź adres lub dodaj http://, jeśli serwer nie używa https.';
  }

  @override
  String serverUnreachable(String host) {
    return 'Nie można połączyć się z $host. Sprawdź adres i połączenie.';
  }

  @override
  String get serverConnectAnyway => 'Połącz mimo to';

  @override
  String serverLinkLabel(String host) {
    return 'Serwer $host. Zmień serwer';
  }

  @override
  String get commonMore => 'Więcej';

  @override
  String get commonCopy => 'Kopiuj';

  @override
  String get commonSelect => 'Zaznacz';

  @override
  String get commonSelectAll => 'Zaznacz wszystko';

  @override
  String get commonDeselectAll => 'Odznacz wszystko';

  @override
  String get commonStopSelecting => 'Zakończ zaznaczanie';

  @override
  String commonSelectedCount(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Profil';
  }

  @override
  String get settingsAppearance => 'Wygląd';

  @override
  String get settingsDensity => 'Gęstość';

  @override
  String get settingsDensityHelp =>
      'Kompaktowa mieści więcej notatek na ekranie.';

  @override
  String get settingsTheme => 'Motyw';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get themeAutomatic => 'Automatyczny';

  @override
  String get settingsEditor => 'Edytor';

  @override
  String get settingsFont => 'Czcionka';

  @override
  String get settingsTextSize => 'Rozmiar tekstu';

  @override
  String get settingsMoveChecked => 'Przenoś zaznaczone na dół';

  @override
  String get settingsMoveCheckedHelp =>
      'Zaznaczone elementy przesuwają się pod niezaznaczone.';

  @override
  String get settingsPreviewTitle => 'Weekend w Lizbonie';

  @override
  String get settingsPreviewText =>
      'Spakuj się lekko. Wzgórza są strome, a tramwaje zapełniają się przed dziewiątą.';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsPassword => 'Hasło';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Twoim hasłem zarządza $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Twoim hasłem zarządza dostawca logowania.';

  @override
  String get settingsSignOut => 'Wyloguj się';

  @override
  String get settingsDeleteAccount => 'Usuń konto';

  @override
  String get settingsSigningOut => 'Wylogowywanie…';

  @override
  String get settingsSignOutTitle => 'Wylogować się?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count zmiany nie zostały jeszcze zsynchronizowane. Pozostaną na tym telefonie i zsynchronizują się po ponownym zalogowaniu.',
      many:
          '$count zmian nie zostało jeszcze zsynchronizowanych. Pozostaną na tym telefonie i zsynchronizują się po ponownym zalogowaniu.',
      few:
          '$count zmiany nie zostały jeszcze zsynchronizowane. Pozostaną na tym telefonie i zsynchronizują się po ponownym zalogowaniu.',
      one:
          '1 zmiana nie została jeszcze zsynchronizowana. Pozostanie na tym telefonie i zsynchronizuje się po ponownym zalogowaniu.',
      zero:
          'Twoje notatki pozostaną na tym telefonie i zsynchronizują się ponownie po zalogowaniu.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Pomoc';

  @override
  String get settingsLogs => 'Logi';

  @override
  String get settingsLogsHelp =>
      'Szczegóły aktywności do rozwiązywania problemów';

  @override
  String get settingsGitHub => 'GitHub';

  @override
  String get settingsGitHubHelp => 'Kod źródłowy, wydania i zgłoszenia';

  @override
  String get settingsDiscord => 'Discord';

  @override
  String get settingsDiscordHelp => 'Zadawaj pytania i dziel się pomysłami';

  @override
  String get settingsSupport => 'Wesprzyj Anchor';

  @override
  String get settingsSupportHelp => 'Postaw twórcy kawę';

  @override
  String get settingsOffline =>
      'Offline. Zmiany są zapisywane na tym telefonie.';

  @override
  String settingsSyncPaused(String reason) {
    return 'Synchronizacja wstrzymana. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return 'Brak połączenia z $host';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Połączono z $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Połączono z $host · Serwer $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Twoje myśli, bezpieczne.';

  @override
  String get logsTitle => 'Logi';

  @override
  String get logsMenuHelp =>
      'Kopiuj i Zapisz obejmują także wcześniejsze sesje.';

  @override
  String get logsCopyAll => 'Kopiuj wszystko';

  @override
  String get logsSaveToFile => 'Zapisz do pliku';

  @override
  String get logsClear => 'Wyczyść logi';

  @override
  String get logsCopiedAll => 'Skopiowano logi, w tym wcześniejsze sesje';

  @override
  String get logsCopiedNewest =>
      'Skopiowano najnowsze logi. Użyj Zapisz do pliku, aby pobrać wszystkie.';

  @override
  String get logsClearTitle => 'Wyczyścić logi?';

  @override
  String get logsClearMessage =>
      'Wszystkie logi na tym telefonie zostaną usunięte. Tej operacji nie można cofnąć.';

  @override
  String get logsCleared => 'Wyczyszczono logi';

  @override
  String get logsSaveDialog => 'Zapisz logi';

  @override
  String logsSaved(String name) {
    return 'Zapisano $name';
  }

  @override
  String get logsSaveFailed => 'Nie udało się zapisać logów';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skopiowano $count wpisu logów',
      many: 'Skopiowano $count wpisów logów',
      few: 'Skopiowano $count wpisy logów',
      one: 'Skopiowano 1 wpis logu',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Zaznacz logi';

  @override
  String get logsSearch => 'Szukaj w logach';

  @override
  String get logsSelected => 'Zaznaczone logi';

  @override
  String get logsLevel => 'Poziom logów';

  @override
  String get logsAll => 'Wszystkie';

  @override
  String get logsErrors => 'Błędy';

  @override
  String get logsWarnings => 'Ostrzeżenia';

  @override
  String get logsInfo => 'Info';

  @override
  String get logsDebug => 'Debug';

  @override
  String get logsSessionNote =>
      'Wyświetlanie tylko tej sesji. Kopiuj i Zapisz obejmują także wcześniejsze sesje.';

  @override
  String get logsNoMatches => 'Brak pasujących logów';

  @override
  String get logsNoMatchesHelp =>
      'Spróbuj innego słowa lub pokaż wszystkie poziomy.';

  @override
  String get logsEmpty => 'Brak logów';

  @override
  String get logsEmptyHelp => 'Tutaj pojawi się aktywność z tej sesji.';

  @override
  String get logLevelError => 'Błąd';

  @override
  String get logLevelWarning => 'Ostrzeżenie';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelDebug => 'Debug';

  @override
  String get commonToday => 'Dzisiaj';

  @override
  String get commonTomorrow => 'Jutro';

  @override
  String get commonNotNow => 'Nie teraz';

  @override
  String get commonLater => 'Później';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpenSettings => 'Otwórz ustawienia';

  @override
  String get reminderTitle => 'Przypomnienie';

  @override
  String get reminderSheetSubtitle =>
      'Otrzymasz powiadomienie na tym telefonie.';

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
    return 'Przypomnienie: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Zaległe przypomnienie: $when';
  }

  @override
  String get reminderLaterToday => 'Później dzisiaj';

  @override
  String get reminderNextWeek => 'W przyszłym tygodniu';

  @override
  String get reminderNone => 'Brak przypomnienia';

  @override
  String get reminderPickTime => 'Wybierz datę i godzinę';

  @override
  String get reminderTimePassed => 'Ten termin już minął';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count minuty',
      many: 'Za $count minut',
      few: 'Za $count minuty',
      one: 'Za 1 minutę',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count godziny',
      many: 'Za $count godzin',
      few: 'Za $count godziny',
      one: 'Za 1 godzinę',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count dnia',
      many: 'Za $count dni',
      few: 'Za $count dni',
      one: 'Za 1 dzień',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Powtarza się codziennie';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Powtarza się co tydzień: $weekday';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Powtarza się co miesiąc ($day. dnia)';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Powtarza się $day. lub ostatniego dnia mies.';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Powtarza się co roku: $date';
  }

  @override
  String get repeatOnce => 'Jednorazowo';

  @override
  String get repeatDaily => 'Codziennie';

  @override
  String get repeatWeekly => 'Co tydzień';

  @override
  String get repeatMonthly => 'Co miesiąc';

  @override
  String get repeatYearly => 'Co roku';

  @override
  String get reminderWhen => 'Kiedy';

  @override
  String get reminderPickDate => 'Wybierz datę';

  @override
  String get reminderDate => 'Data';

  @override
  String get reminderTime => 'Godzina';

  @override
  String get reminderRepeat => 'Powtarzaj';

  @override
  String get reminderRemove => 'Usuń';

  @override
  String get reminderSetFailed => 'Nie udało się ustawić przypomnienia';

  @override
  String get reminderNotifyTitle => 'Zezwolić na powiadomienia?';

  @override
  String get reminderNotifyMessage =>
      'Anchor potrzebuje uprawnień do powiadomień, aby przypomnienia mogły dzwonić na tym telefonie.';

  @override
  String get reminderExactTitle => 'Zezwolić na dokładne alarmy?';

  @override
  String get reminderExactMessage =>
      'Android może opóźniać przypomnienia, aby oszczędzać baterię. Zezwól na dokładne alarmy, aby przychodziły punktualnie.';

  @override
  String get reminderNotificationsOff =>
      'Powiadomienia są wyłączone. Włącz je w ustawieniach telefonu.';

  @override
  String get monthPrevious => 'Poprzedni miesiąc';

  @override
  String get monthNext => 'Następny miesiąc';

  @override
  String get reminderChannelName => 'Przypomnienia';

  @override
  String get reminderChannelDescription =>
      'Przypomnienia ustawione dla Twoich notatek';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notatki',
      many: '$count notatek',
      few: '$count notatki',
      one: '1 notatka',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Tagi';

  @override
  String get tagNotesTitle => 'Otaguj notatki';

  @override
  String get tagSaveFailed => 'Nie udało się zapisać tagu';

  @override
  String get tagUpdateFailed => 'Nie udało się zaktualizować tagów';

  @override
  String tagNameTaken(String name) {
    return 'Tag o nazwie „$name” już istnieje.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Utwórz „$name”';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, dodany';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, niedodany';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, dodany do części notatek';
  }

  @override
  String get tagSearchOrCreate => 'Szukaj lub utwórz tag';

  @override
  String get tagsEmpty => 'Brak tagów. Wpisz nazwę, aby utworzyć.';

  @override
  String tagSheetLabel(String name) {
    return 'Tag $name';
  }

  @override
  String get tagColor => 'Kolor';

  @override
  String get tagRename => 'Zmień nazwę tagu';

  @override
  String get tagDelete => 'Usuń tag';

  @override
  String tagDeleteTitle(String name) {
    return 'Usunąć tag „$name”?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tag zostanie usunięty z $count notatki. Twoje notatki nie zostaną usunięte.',
      many:
          'Tag zostanie usunięty z $count notatek. Twoje notatki nie zostaną usunięte.',
      few:
          'Tag zostanie usunięty z $count notatek. Twoje notatki nie zostaną usunięte.',
      one:
          'Tag zostanie usunięty z 1 notatki. Twoje notatki nie zostaną usunięte.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused => 'Żadna notatka nie ma tego tagu.';

  @override
  String tagDeleted(String name) {
    return 'Usunięto tag „$name”';
  }

  @override
  String get tagNew => 'Nowy tag';

  @override
  String get tagNamePreview => 'nazwa tagu';

  @override
  String get tagNameHint => 'Nazwa tagu';

  @override
  String get tagCreate => 'Utwórz tag';

  @override
  String get tagRenameAction => 'Zmień nazwę';

  @override
  String get colorRed => 'Czerwony';

  @override
  String get colorPink => 'Różowy';

  @override
  String get colorPurple => 'Fioletowy';

  @override
  String get colorDeepPurple => 'Ciemnofioletowy';

  @override
  String get colorIndigo => 'Indygo';

  @override
  String get colorBlue => 'Niebieski';

  @override
  String get colorLightBlue => 'Jasnoniebieski';

  @override
  String get colorCyan => 'Cyjan';

  @override
  String get colorTeal => 'Morski';

  @override
  String get colorGreen => 'Zielony';

  @override
  String get colorLightGreen => 'Jasnozielony';

  @override
  String get colorLime => 'Limonkowy';

  @override
  String get colorAmber => 'Bursztynowy';

  @override
  String get colorOrange => 'Pomarańczowy';

  @override
  String get colorDeepOrange => 'Ciemnopomarańczowy';

  @override
  String get colorBrown => 'Brązowy';

  @override
  String get colorBlueGrey => 'Niebieskoszary';

  @override
  String get colorYellow => 'Żółty';

  @override
  String get syncSignedOutLead => 'Wylogowano.';

  @override
  String get syncSignedOutText =>
      'Zaloguj się ponownie, aby synchronizować notatki.';

  @override
  String get syncSignInAgainTitle => 'Zaloguj się ponownie';

  @override
  String get syncSignInAgainMessage =>
      'Twoje notatki pozostają na tym telefonie i zsynchronizują się po zalogowaniu.';

  @override
  String get syncServerOutdatedLead => 'Zaktualizuj serwer.';

  @override
  String get syncServerOutdatedText =>
      'Jest zbyt stary, aby synchronizować się z tą aplikacją.';

  @override
  String get syncServerOutdatedTitle => 'Zaktualizuj serwer';

  @override
  String get syncServerOutdatedMessage =>
      'Twój serwer Anchor jest zbyt stary, aby synchronizować się z tą aplikacją. Zaktualizuj serwer, aby kontynuować.';

  @override
  String get syncAppOutdatedLead => 'Zaktualizuj Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Ta aplikacja jest zbyt stara, aby synchronizować się z Twoim serwerem.';

  @override
  String get syncAppOutdatedTitle => 'Zaktualizuj Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Ta aplikacja jest zbyt stara, aby synchronizować się z Twoim serwerem Anchor. Zaktualizuj aplikację, aby kontynuować.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Twoje notatki pozostają w międzyczasie na tym telefonie.';
  }

  @override
  String get reminderAdd => 'Dodaj przypomnienie';

  @override
  String get commonYesterday => 'Wczoraj';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count osoby',
      many: '$count osób',
      few: '$count osoby',
      one: '1 osoba',
    );
    return '$_temp0';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count słowa',
      many: '$count słów',
      few: '$count słowa',
      one: '1 słowo',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectTitle => 'Zaznacz notatki';

  @override
  String get noteUntitled => 'Bez tytułu';

  @override
  String namesTwo(String first, String second) {
    return '$first i $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second i $count innej osoby',
      many: '$first, $second i $count innych osób',
      few: '$first, $second i $count inne osoby',
      one: '$first, $second i 1 inna osoba',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Tylko Ty widzisz tę notatkę.';

  @override
  String get shareLoadFailed => 'Nie udało się wczytać osób z dostępem.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Udostępniono $count osoby.',
      many: 'Udostępniono $count osobom.',
      few: 'Udostępniono $count osobom.',
      one: 'Udostępniono 1 osobie.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Udostępniono $count osoby. Połącz się, aby zobaczyć, kto ma dostęp.',
      many:
          'Udostępniono $count osobom. Połącz się, aby zobaczyć, kto ma dostęp.',
      few:
          'Udostępniono $count osobom. Połącz się, aby zobaczyć, kto ma dostęp.',
      one: 'Udostępniono 1 osobie. Połącz się, aby zobaczyć, kto ma dostęp.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Udostępniono: $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Udostępniono $count osoby',
      many: 'Udostępniono $count osobom',
      few: 'Udostępniono $count osobom',
      one: 'Udostępniono 1 osobie',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Może wyświetlać';

  @override
  String get shareCanEdit => 'Może edytować';

  @override
  String dayTodayAt(String time) {
    return 'Dzisiaj o $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'Wczoraj o $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date o $time';
  }

  @override
  String get editedToday => 'Edytowano dzisiaj';

  @override
  String get editedYesterday => 'Edytowano wczoraj';

  @override
  String editedOn(String date) {
    return 'Edytowano $date';
  }

  @override
  String get editedJustNow => 'Edytowano przed chwilą';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edytowano $count min temu',
      many: 'Edytowano $count min temu',
      few: 'Edytowano $count min temu',
      one: 'Edytowano 1 min temu',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Edytowano dzisiaj o $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Edytowano wczoraj o $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Edytowano $date o $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notatki w koszu są usuwane po $count dnia.',
      many: 'Notatki w koszu są usuwane po $count dniach.',
      few: 'Notatki w koszu są usuwane po $count dniach.',
      one: 'Notatki w koszu są usuwane po 1 dniu.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięte notatki zostają tutaj przez $count dnia.',
      many: 'Usunięte notatki zostają tutaj przez $count dni.',
      few: 'Usunięte notatki zostają tutaj przez $count dni.',
      one: 'Usunięte notatki zostają tutaj przez 1 dzień.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zostało $count dnia',
      many: 'Zostało $count dni',
      few: 'Zostały $count dni',
      one: 'Został 1 dzień',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Zostanie usunięta $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zostanie usunięta po $count dnia.',
      many: 'Zostanie usunięta po $count dniach.',
      few: 'Zostanie usunięta po $count dniach.',
      one: 'Zostanie usunięta po 1 dniu.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Wersja jest zapisywana przy każdej zmianie notatki i przechowywana przez $count dnia.',
      many:
          'Wersja jest zapisywana przy każdej zmianie notatki i przechowywana przez $count dni.',
      few:
          'Wersja jest zapisywana przy każdej zmianie notatki i przechowywana przez $count dni.',
      one:
          'Wersja jest zapisywana przy każdej zmianie notatki i przechowywana przez 1 dzień.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zmiany starsze niż $count dnia są usuwane.',
      many: 'Zmiany starsze niż $count dni są usuwane.',
      few: 'Zmiany starsze niż $count dni są usuwane.',
      one: 'Zmiany starsze niż 1 dzień są usuwane.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Wcześniejsza wersja';

  @override
  String get historyNotSaved => 'Niezapisana';

  @override
  String get historyBeforeRestore => 'Przed przywróceniem';

  @override
  String get historySomeone => 'Ktoś';

  @override
  String get historyYou => 'Ty';

  @override
  String get navNotes => 'Notatki';

  @override
  String get navArchive => 'Archiwum';

  @override
  String get navTrash => 'Kosz';

  @override
  String drawerAccount(String name) {
    return '$name, Ustawienia';
  }

  @override
  String shareNowCanView(String person) {
    return '$person może teraz wyświetlać';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person może teraz edytować';
  }

  @override
  String get revisionComparedCurrent => 'W porównaniu z bieżącą wersją';

  @override
  String revisionComparedTodayAt(String time) {
    return 'W porównaniu z dzisiaj o $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'W porównaniu z wczoraj o $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'W porównaniu z $date o $time';
  }

  @override
  String get listArchiveLine => 'Ukryte na liście Notatki';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usuwane po $count dnia',
      many: 'Usuwane po $count dniach',
      few: 'Usuwane po $count dniach',
      one: 'Usuwane po 1 dniu',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved => 'Offline · zmiany zapisywane na tym telefonie';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Offline · $count zmiany do synchronizacji',
      many: 'Offline · $count zmian do synchronizacji',
      few: 'Offline · $count zmiany do synchronizacji',
      one: 'Offline · 1 zmiana do synchronizacji',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'Nie udało się zsynchronizować';

  @override
  String listTitleMenu(String title) {
    return '$title, otwórz menu';
  }

  @override
  String get searchNotes => 'Szukaj notatek';

  @override
  String get searchArchive => 'Szukaj w archiwum';

  @override
  String get searchTrash => 'Szukaj w koszu';

  @override
  String get actionTag => 'Taguj';

  @override
  String get actionPin => 'Przypnij';

  @override
  String get actionUnpin => 'Odepnij';

  @override
  String get actionShare => 'Udostępnij';

  @override
  String get actionHistory => 'Historia wersji';

  @override
  String get actionMakeCopy => 'Utwórz kopię';

  @override
  String get noteCopyMade => 'Utworzono kopię';

  @override
  String get noteCopyFailed => 'Nie udało się utworzyć kopii';

  @override
  String get actionUncheckAll => 'Odznacz wszystko';

  @override
  String get actionDeleteChecked => 'Usuń zaznaczone';

  @override
  String get actionArchive => 'Zarchiwizuj';

  @override
  String get actionUnarchive => 'Cofnij archiwizację';

  @override
  String get actionDelete => 'Usuń';

  @override
  String get actionRemove => 'Usuń';

  @override
  String get actionRestore => 'Przywróć';

  @override
  String get actionDeletePermanently => 'Usuń trwale';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przypięto $count notatki',
      many: 'Przypięto $count notatek',
      few: 'Przypięto $count notatki',
      one: 'Przypięto notatkę',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odpięto $count notatki',
      many: 'Odpięto $count notatek',
      few: 'Odpięto $count notatki',
      one: 'Odpięto notatkę',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zarchiwizowano $count notatki',
      many: 'Zarchiwizowano $count notatek',
      few: 'Zarchiwizowano $count notatki',
      one: 'Zarchiwizowano notatkę',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywrócono $count notatki z archiwum',
      many: 'Przywrócono $count notatek z archiwum',
      few: 'Przywrócono $count notatki z archiwum',
      one: 'Przywrócono notatkę z archiwum',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odznaczono $count elementu',
      many: 'Odznaczono $count elementów',
      few: 'Odznaczono $count elementy',
      one: 'Odznaczono element',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count zaznaczonego elementu',
      many: 'Usunięto $count zaznaczonych elementów',
      few: 'Usunięto $count zaznaczone elementy',
      one: 'Usunięto zaznaczony element',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywrócono $count notatki',
      many: 'Przywrócono $count notatek',
      few: 'Przywrócono $count notatki',
      one: 'Przywrócono notatkę',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trwale usunięto $count notatki',
      many: 'Trwale usunięto $count notatek',
      few: 'Trwale usunięto $count notatki',
      one: 'Trwale usunięto notatkę',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przeniesiono $count notatki do kosza',
      many: 'Przeniesiono $count notatek do kosza',
      few: 'Przeniesiono $count notatki do kosza',
      one: 'Przeniesiono notatkę do kosza',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count notatki z Twoich notatek',
      many: 'Usunięto $count notatek z Twoich notatek',
      few: 'Usunięto $count notatki z Twoich notatek',
      one: 'Usunięto notatkę z Twoich notatek',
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
      other: 'Przeniesiono $count notatki do kosza.',
      many: 'Przeniesiono $count notatek do kosza.',
      few: 'Przeniesiono $count notatki do kosza.',
      one: 'Przeniesiono 1 notatkę do kosza.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count z Twoich notatek.',
      many: 'Usunięto $count z Twoich notatek.',
      few: 'Usunięto $count z Twoich notatek.',
      one: 'Usunięto 1 z Twoich notatek.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle => 'Usunąć tę notatkę z Twoich notatek?';

  @override
  String get notesRemoveSharedMessage =>
      'Aby zobaczyć ją ponownie, właściciel musi udostępnić ją Tobie jeszcze raz.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć $count notatki?',
      many: 'Usunąć $count notatek?',
      few: 'Usunąć $count notatki?',
      one: 'Usunąć 1 notatkę?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count udostępnionej Ci notatki zostanie usunięte z Twoich notatek. Aby zobaczyć je ponownie, ich właściciele muszą udostępnić je Tobie jeszcze raz.',
      many:
          '$count udostępnionych Ci notatek zostanie usuniętych z Twoich notatek. Aby zobaczyć je ponownie, ich właściciele muszą udostępnić je Tobie jeszcze raz.',
      few:
          '$count udostępnione Ci notatki zostaną usunięte z Twoich notatek. Aby zobaczyć je ponownie, ich właściciele muszą udostępnić je Tobie jeszcze raz.',
      one:
          'Udostępniona Ci notatka zostanie usunięta z Twoich notatek. Aby zobaczyć ją ponownie, właściciel musi udostępnić ją Tobie jeszcze raz.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle => 'Usunąć tę notatkę trwale?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć trwale $count notatki?',
      many: 'Usunąć trwale $count notatek?',
      few: 'Usunąć trwale $count notatki?',
      one: 'Usunąć trwale 1 notatkę?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tej operacji nie można cofnąć. Osoby, które mają do nich dostęp, również go stracą.',
      many:
          'Tej operacji nie można cofnąć. Osoby, które mają do nich dostęp, również go stracą.',
      few:
          'Tej operacji nie można cofnąć. Osoby, które mają do nich dostęp, również go stracą.',
      one:
          'Tej operacji nie można cofnąć. Osoby, które mają do niej dostęp, również go stracą.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Opróżnij kosz';

  @override
  String get trashNothing => 'Brak notatek do usunięcia';

  @override
  String get trashEmptyTitle => 'Opróżnić kosz?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notatki zostanie trwale usunięte. Tej operacji nie można cofnąć.',
      many:
          '$count notatek zostanie trwale usuniętych. Tej operacji nie można cofnąć.',
      few:
          '$count notatki zostaną trwale usunięte. Tej operacji nie można cofnąć.',
      one: '1 notatka zostanie trwale usunięta. Tej operacji nie można cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Opróżniono kosz';

  @override
  String get listViewOptions => 'Opcje widoku';

  @override
  String searchTag(String tag) {
    return 'Szukaj w #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Brak wyników dla „$query”';
  }

  @override
  String get searchNoResultsHelp => 'Sprawdź pisownię lub użyj innych słów.';

  @override
  String get archiveEmptyTitle => 'Brak zarchiwizowanych notatek';

  @override
  String get archiveEmptyHelp =>
      'Archiwizuj notatki, które chcesz zachować, ale nie musisz ich widzieć codziennie.';

  @override
  String get trashEmptyStateTitle => 'Kosz jest pusty';

  @override
  String tagEmptyTitle(String tag) {
    return 'Brak notatek z tagiem #$tag';
  }

  @override
  String get tagEmptyHelp => 'Nowe notatki utworzone tutaj otrzymają ten tag.';

  @override
  String get notesLoading => 'Wczytywanie notatek';

  @override
  String get notesEmptyTitle => 'Brak notatek';

  @override
  String get notesEmptyHelp => 'Stuknij Nowa notatka, aby napisać pierwszą.';

  @override
  String get notesLoadFailedTitle => 'Nie udało się wczytać notatek';

  @override
  String get notesLoadFailedHelp => 'Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get notesLoadPausedHelp =>
      'Twoje notatki pojawią się tutaj po synchronizacji.';

  @override
  String get noteNew => 'Nowa notatka';

  @override
  String get cardNotSynced => 'Jeszcze nie zsynchronizowano';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zdjęcia',
      many: '$count zdjęć',
      few: '$count zdjęcia',
      one: '1 zdjęcie',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Udostępnione przez: $name';
  }

  @override
  String get actionSharing => 'Udostępnianie';

  @override
  String get actionMoveToTrash => 'Przenieś do kosza';

  @override
  String get actionRemoveFromMine => 'Usuń z moich notatek';

  @override
  String get readOnlyInTrash => 'W koszu.';

  @override
  String get readOnlyViewOnly => 'Tylko do odczytu.';

  @override
  String get readOnlyOwnerEdits => 'Tylko właściciel może ją edytować.';

  @override
  String readOnlySharedBy(String name) {
    return 'Udostępnione przez: $name.';
  }

  @override
  String get noteArchived => 'Zarchiwizowana';

  @override
  String get tagAdd => 'Dodaj tag';

  @override
  String tagRemoveNamed(String tag) {
    return 'Usuń $tag';
  }

  @override
  String get starterList => 'Lista';

  @override
  String get starterAttachment => 'Zdjęcie lub audio';

  @override
  String get attachmentPictureDeleted => 'Usunięto zdjęcie';

  @override
  String get attachmentVoiceDeleted => 'Usunięto notatkę głosową';

  @override
  String get attachmentAddLabel => 'Dodaj zdjęcie lub audio';

  @override
  String get attachmentAdd => 'Dodaj';

  @override
  String get pullOffline =>
      'Jesteś offline. Twoje zmiany są zapisywane na tym telefonie.';

  @override
  String get pullSyncing => 'Synchronizowanie…';

  @override
  String get pullUpToDate => 'Wszystko aktualne';

  @override
  String get pullFailed =>
      'Nie udało się zsynchronizować. Twoje zmiany są zapisywane na tym telefonie.';

  @override
  String get searchClear => 'Wyczyść wyszukiwanie';

  @override
  String get lineText => 'Tekst';

  @override
  String get lineH1 => 'Nagłówek 1';

  @override
  String get lineH2 => 'Nagłówek 2';

  @override
  String get lineH3 => 'Nagłówek 3';

  @override
  String get lineChecklist => 'Lista zadań';

  @override
  String get lineBullet => 'Lista punktowana';

  @override
  String get lineNumbered => 'Lista numerowana';

  @override
  String get lineQuote => 'Cytat';

  @override
  String get lineCode => 'Blok kodu';

  @override
  String get editorLink => 'Link';

  @override
  String get slashWordsChecklist =>
      'todo to-do task checkbox list checklista lista zadań zadania do zrobienia';

  @override
  String get slashWordsH1 => 'h1 title nagłówek tytuł';

  @override
  String get slashWordsH2 => 'h2 subtitle subheading podtytuł nagłówek';

  @override
  String get slashWordsH3 => 'h3 subheading podtytuł nagłówek';

  @override
  String get slashWordsBullet =>
      'unordered ul dashes punkty wypunktowanie lista';

  @override
  String get slashWordsNumbered => 'ordered ol numerowana numery lista';

  @override
  String get slashWordsQuote => 'blockquote citation cytat';

  @override
  String get slashWordsCode => 'pre snippet kod blok kodu';

  @override
  String get slashWordsText =>
      'paragraph plain normal body akapit tekst zwykły';

  @override
  String get slashWordsLink => 'url web address link odnośnik adres';

  @override
  String get slashWordsAttachment =>
      'image img photo file voice recording attachment obraz zdjęcie plik głos nagranie załącznik audio';

  @override
  String get barFormatting => 'Formatowanie';

  @override
  String get barList => 'Lista';

  @override
  String get barSelected => 'Zaznaczony tekst';

  @override
  String get barStyles => 'Style tekstu';

  @override
  String get barColors => 'Kolory wyróżnienia';

  @override
  String get barLineStyles => 'Style wiersza';

  @override
  String get toolOutdent => 'Zmniejsz wcięcie';

  @override
  String get toolIndent => 'Zwiększ wcięcie';

  @override
  String get toolBold => 'Pogrubienie';

  @override
  String get toolItalic => 'Kursywa';

  @override
  String get toolUnderline => 'Podkreślenie';

  @override
  String get toolStrikethrough => 'Przekreślenie';

  @override
  String get toolInlineCode => 'Kod w wierszu';

  @override
  String get toolClearFormatting => 'Wyczyść formatowanie';

  @override
  String get toolHighlight => 'Wyróżnij';

  @override
  String get toolRemoveHighlight => 'Usuń wyróżnienie';

  @override
  String get toolRedo => 'Ponów';

  @override
  String get toolHideKeyboard => 'Ukryj klawiaturę';

  @override
  String get editorEmptyItem => 'Pusty element';

  @override
  String get editorLinkCopied => 'Skopiowano link';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaznaczonego elementu',
      many: '$count zaznaczonych elementów',
      few: '$count zaznaczone elementy',
      one: '1 zaznaczony element',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Dodaj link';

  @override
  String get linkEdit => 'Edytuj link';

  @override
  String get linkTextHint => 'Tekst';

  @override
  String get commonOpen => 'Otwórz';

  @override
  String get commonEdit => 'Edytuj';

  @override
  String get commonRemove => 'Usuń';

  @override
  String get editorSlashHint => 'Wpisz /, aby dodać więcej';

  @override
  String get editorPlaceholder => 'Zacznij pisać';

  @override
  String get editorEmbedPicture => 'Picture';

  @override
  String get editorEmbedVideo => 'Video';

  @override
  String get editorEmbedUnsupported => 'Unsupported content';

  @override
  String get commonTryAgain => 'Spróbuj ponownie';

  @override
  String get historyCurrent => 'Bieżąca wersja';

  @override
  String get historySavedOnPhone => 'Zapisano na tym telefonie';

  @override
  String get historyNoChanges => 'Brak zmian';

  @override
  String get historyEmptyTitle => 'Brak wcześniejszych wersji';

  @override
  String get historyFetchFailed =>
      'Nie udało się sprawdzić wersji z innych urządzeń.';

  @override
  String get historyOffline =>
      'Połącz się z internetem, aby zobaczyć wersje z innych urządzeń.';

  @override
  String diffAdded(int count) {
    return 'dodano: $count';
  }

  @override
  String diffRemoved(int count) {
    return 'usunięto: $count';
  }

  @override
  String diffChanged(int count) {
    return 'zmieniono: $count';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count wiersza',
      many: 'Dodano $count wierszy',
      few: 'Dodano $count wiersze',
      one: 'Dodano 1 wiersz',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count wiersza',
      many: 'Usunięto $count wierszy',
      few: 'Usunięto $count wiersze',
      one: 'Usunięto 1 wiersz',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zmieniono $count wiersza',
      many: 'Zmieniono $count wierszy',
      few: 'Zmieniono $count wiersze',
      one: 'Zmieniono 1 wiersz',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pokaż $count niezmienionego wiersza',
      many: 'Pokaż $count niezmienionych wierszy',
      few: 'Pokaż $count niezmienione wiersze',
      one: 'Pokaż 1 niezmieniony wiersz',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count niezmienionego wiersza',
      many: '$count niezmienionych wierszy',
      few: '$count niezmienione wiersze',
      one: '1 niezmieniony wiersz',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Dodano:';

  @override
  String get diffRemovedMark => 'Usunięto:';

  @override
  String get diffChangedMark => 'Zmieniono:';

  @override
  String get diffCheckedMark => 'Zaznaczono:';

  @override
  String get diffUncheckedMark => 'Nie zaznaczono:';

  @override
  String get diffRemovedTitle => 'Usunięty tytuł:';

  @override
  String get diffAddedTitle => 'Dodany tytuł:';

  @override
  String get revisionNotSavedLead => 'Nie zapisano.';

  @override
  String get revisionNotSavedText =>
      'Ta zmiana nie została zapisana, ponieważ notatka została wcześniej zmieniona na innym urządzeniu. Przywróć ją lub skopiuj to, czego potrzebujesz.';

  @override
  String get revisionAlreadyMatches => 'Notatka odpowiada już tej wersji';

  @override
  String get revisionRestoreFailed => 'Nie udało się przywrócić tej wersji';

  @override
  String get revisionRestoring => 'Przywracanie…';

  @override
  String get revisionBackToList => 'Wróć do listy wersji';

  @override
  String get revisionNewer => 'Nowsza wersja';

  @override
  String get revisionOlder => 'Starsza wersja';

  @override
  String revisionPosition(int index, int count) {
    return '$index z $count';
  }

  @override
  String get revisionGone => 'Ta wersja nie jest już dostępna.';

  @override
  String get revisionSameAsNext => 'Taki sam tekst jak w kolejnej wersji.';

  @override
  String get revisionSameAsCurrent => 'Taki sam tekst jak w bieżącej wersji.';

  @override
  String get revisionEmpty => 'Ta wersja jest pusta.';

  @override
  String shareFailed(String name) {
    return 'Nie udało się udostępnić użytkownikowi $name';
  }

  @override
  String shareAccessFor(String name) {
    return 'Dostęp dla $name';
  }

  @override
  String shareRevoked(String name) {
    return '$name nie ma już dostępu';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'Nie udało się odebrać dostępu użytkownikowi $name';
  }

  @override
  String shareChangeFailed(String name) {
    return 'Nie udało się zmienić dostępu użytkownika $name';
  }

  @override
  String get shareSubtitle =>
      'Dodane osoby zobaczą tę notatkę na swojej liście.';

  @override
  String get shareOffline =>
      'Połącz się z internetem, aby udostępnić tę notatkę.';

  @override
  String get shareSearchHint => 'Dodaj osoby po imieniu lub e-mailu';

  @override
  String get shareNoMatches =>
      'Nikogo nie znaleziono. Można dodawać tylko osoby z kontem na tym serwerze.';

  @override
  String get shareRecent => 'Ostatnio udostępniano';

  @override
  String get sharePeople => 'Osoby';

  @override
  String shareAddPerson(String name) {
    return 'Dodaj $name';
  }

  @override
  String get shareWithAccess => 'Osoby z dostępem';

  @override
  String shareYou(String name) {
    return '$name (Ty)';
  }

  @override
  String get shareOwner => 'Właściciel';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Zmień dostęp dla $name';
  }

  @override
  String get commonOffline => 'Offline';

  @override
  String commonDeleteItem(String name) {
    return 'Usuń $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index z $count';
  }

  @override
  String get addToNote => 'Dodaj do notatki';

  @override
  String get addAudioFormats =>
      'Anchor obsługuje pliki audio MP3, WAV, M4A, OGG i AAC';

  @override
  String get addPhotoUnsupported =>
      'Nie udało się dodać tego zdjęcia. Użyj pliku JPEG lub PNG.';

  @override
  String get addMicDenied =>
      'Zezwól na dostęp do mikrofonu w Ustawieniach, aby nagrywać';

  @override
  String get addTakePhoto => 'Zrób zdjęcie';

  @override
  String get addChoosePhoto => 'Wybierz zdjęcie';

  @override
  String get addRecordAudio => 'Nagraj dźwięk';

  @override
  String get addAudioFile => 'Plik audio';

  @override
  String get recordingTitle => 'Nagrywanie';

  @override
  String get recordingHelp =>
      'Mów normalnie. Nagranie pozostaje na tym telefonie do momentu wysłania.';

  @override
  String get recordingReviewTitle => 'Twoje nagranie';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sekundy. Odsłuchaj, a potem zachowaj lub nagraj ponownie.',
      many: '$count sekund. Odsłuchaj, a potem zachowaj lub nagraj ponownie.',
      few: '$count sekundy. Odsłuchaj, a potem zachowaj lub nagraj ponownie.',
      one: '1 sekunda. Odsłuchaj, a potem zachowaj lub nagraj ponownie.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Zatrzymano po osiągnięciu limitu długości. Odsłuchaj, a potem zachowaj lub nagraj ponownie.';

  @override
  String recordingElapsed(String time) {
    return 'Nagrywanie, $time';
  }

  @override
  String get recordingStop => 'Zatrzymaj';

  @override
  String get recordingDiscard => 'Odrzuć';

  @override
  String get recordingAgain => 'Ponownie';

  @override
  String get voiceOffline =>
      'Ta notatka głosowa odtworzy się po powrocie online';

  @override
  String get voiceNote => 'Notatka głosowa';

  @override
  String get voiceLoadFailed => 'Nie udało się wczytać';

  @override
  String get attachmentUploading => 'Wysyłanie…';

  @override
  String get attachmentUploadFailed => 'Nie udało się wysłać';

  @override
  String voicePosition(String name) {
    return 'Pozycja w $name';
  }

  @override
  String get pictureAllowPhotos =>
      'Zezwól na dostęp do Zdjęć w Ustawieniach, aby zapisywać obrazy';

  @override
  String get pictureSaved => 'Zapisano w Zdjęciach';

  @override
  String get pictureSaveFailed => 'Nie udało się zapisać zdjęcia';

  @override
  String get pictureOffline => 'To zdjęcie wyświetli się po powrocie online';

  @override
  String get pictureLoadFailed => 'Nie udało się wczytać tego zdjęcia';

  @override
  String get pictureSaveToPhotos => 'Zapisz w Zdjęciach';

  @override
  String attachmentRetry(String name) {
    return 'Spróbuj ponownie, $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, otwórz';
  }

  @override
  String get groupPinned => 'Przypięte';

  @override
  String get groupOthers => 'Inne';

  @override
  String get groupArchived => 'Zarchiwizowane';

  @override
  String get noteBackground => 'Tło';

  @override
  String get notePattern => 'Wzór';

  @override
  String get noteColorDefault => 'Domyślne';

  @override
  String get patternDots => 'Kropki';

  @override
  String get patternGrid => 'Kratka';

  @override
  String get patternLines => 'Linie';

  @override
  String get patternWaves => 'Fale';

  @override
  String get patternGroceries => 'Zakupy';

  @override
  String get patternMusic => 'Muzyka';

  @override
  String get patternTravel => 'Podróże';

  @override
  String get patternCode => 'Kod';

  @override
  String get viewLayout => 'Układ';

  @override
  String get viewMasonry => 'Kafelki';

  @override
  String get viewGrid => 'Siatka';

  @override
  String get viewList => 'Lista';

  @override
  String get viewSortBy => 'Sortuj według';

  @override
  String get viewDateEdited => 'Data edycji';

  @override
  String get viewDateCreated => 'Data utworzenia';

  @override
  String get viewTitle => 'Tytuł';

  @override
  String get viewAtoZ => 'Od A do Z';

  @override
  String get viewZtoA => 'Od Z do A';

  @override
  String get viewNewestFirst => 'Od najnowszych';

  @override
  String get viewOldestFirst => 'Od najstarszych';

  @override
  String get noteUnsynced => 'Zmiany nie są jeszcze zsynchronizowane';

  @override
  String get noteOnThisPhone => 'Na tym telefonie';

  @override
  String get noteGone => 'Ta notatka nie jest już dostępna';

  @override
  String get reminderRemoved => 'Usunięto przypomnienie';

  @override
  String get versionRestored => 'Przywrócono wersję';

  @override
  String get attachmentPictureAdded => 'Dodano zdjęcie';

  @override
  String get attachmentVoiceAdded => 'Dodano notatkę głosową';

  @override
  String get attachmentPictureAddedOffline =>
      'Dodano zdjęcie. Zostanie wysłane po powrocie online.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Dodano notatkę głosową. Zostanie wysłana po powrocie online.';

  @override
  String get attachmentPictureAddFailed => 'Nie udało się dodać zdjęcia';

  @override
  String get attachmentVoiceAddFailed => 'Nie udało się dodać notatki głosowej';

  @override
  String get attachmentAudioAdded => 'Dodano plik audio';

  @override
  String get attachmentAudioAddedOffline =>
      'Dodano plik audio. Zostanie wysłany po powrocie online.';

  @override
  String get attachmentAudioAddFailed => 'Nie udało się dodać pliku audio';

  @override
  String get attachmentTooBig =>
      'Nie można dodawać plików większych niż 50 MB.';

  @override
  String get attachmentAudioDeleted => 'Usunięto plik audio';

  @override
  String get audioFileOffline =>
      'Ten plik audio odtworzy się po powrocie online';

  @override
  String get noteTitleHint => 'Tytuł';

  @override
  String get viewOrder => 'Kolejność';

  @override
  String get editorDragHint => 'Przeciągnij, aby zmienić kolejność';

  @override
  String get slashMenuLabel => 'Wstaw';

  @override
  String get slashNoResults => 'Brak wyników';

  @override
  String get noteColor => 'Kolor';

  @override
  String cardChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gotowego',
      many: '$count gotowych',
      few: '$count gotowe',
      one: '1 gotowe',
    );
    return '$_temp0';
  }

  @override
  String cardAllChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wszystkie ($count) gotowe',
      many: 'Wszystkie ($count) gotowe',
      few: 'Wszystkie ($count) gotowe',
      one: '1 z 1 gotowe',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetTitle => 'Nowa notatka';

  @override
  String shareTag(String name) {
    return 'Tag $name';
  }

  @override
  String get shareSignIn =>
      'Zaloguj się do Anchor, aby zapisać udostępnione treści.';

  @override
  String get shareOpenApp => 'Otwórz Anchor';

  @override
  String get shareNothing => 'Nie ma tu nic, co Anchor mógłby zapisać.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się dodać $count pliku.',
      many: 'Nie udało się dodać $count plików.',
      few: 'Nie udało się dodać $count plików.',
      one: 'Nie udało się dodać 1 pliku.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie można dodać $count pliku. Anchor obsługuje zdjęcia i audio.',
      many: 'Nie można dodać $count plików. Anchor obsługuje zdjęcia i audio.',
      few: 'Nie można dodać $count plików. Anchor obsługuje zdjęcia i audio.',
      one: 'Nie można dodać 1 pliku. Anchor obsługuje zdjęcia i audio.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pliku przekracza 50 MB, więc nie można go dodać.',
      many: '$count plików przekracza 50 MB, więc nie można ich dodać.',
      few: '$count pliki przekraczają 50 MB, więc nie można ich dodać.',
      one: '1 plik przekracza 50 MB, więc nie można go dodać.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Dodano tylko pierwsze 20 plików.';

  @override
  String shareRemoveItem(String name) {
    return 'Usuń $name';
  }

  @override
  String get widgetNotesName => 'Notatki';

  @override
  String get widgetNotesDescription =>
      'Twoje notatki jako karty: wszystkie, przypięte lub z wybranego tagu.';

  @override
  String get widgetNoteName => 'Notatka';

  @override
  String get widgetNoteDescription =>
      'Jedna notatka na ekranie głównym, z listą zadań do odhaczania.';

  @override
  String get widgetCaptureName => 'Szybki zapis';

  @override
  String get widgetCaptureDescription =>
      'Napisz notatkę, zacznij listę zadań, zrób zdjęcie lub nagraj głos jednym stuknięciem.';

  @override
  String get widgetRemindersName => 'Przypomnienia';

  @override
  String get widgetRemindersDescription =>
      'Nadchodzące przypomnienia, każde w kolorze swojej notatki.';

  @override
  String get widgetCaptureNote => 'Notatka';

  @override
  String get widgetCapturePhoto => 'Zdjęcie';

  @override
  String get widgetCaptureVoice => 'Głos';

  @override
  String widgetItemsLeft(int count) {
    return 'Zostało: $count';
  }

  @override
  String widgetItemsChecked(int count) {
    return 'Zaznaczono: $count';
  }

  @override
  String widgetMore(int count) {
    return 'Jeszcze $count';
  }

  @override
  String get widgetSignedOut => 'Zaloguj się, aby zobaczyć notatki';

  @override
  String get widgetEmpty => 'Brak notatek';

  @override
  String get widgetEmptyHint => 'Stuknij +, aby napisać pierwszą.';

  @override
  String get widgetNoteGone => 'Ta notatka jest niedostępna';

  @override
  String get widgetPickAnotherIos => 'Przytrzymaj, aby wybrać inną notatkę.';

  @override
  String get widgetPickAnother => 'Stuknij, aby wybrać inną notatkę.';

  @override
  String get widgetViewOnly => 'Tylko odczyt';

  @override
  String get widgetNoReminders => 'Brak nadchodzących przypomnień';

  @override
  String get widgetAddItem => 'Dodaj element';

  @override
  String get widgetShow => 'Pokaż';

  @override
  String get widgetShowAll => 'Wszystkie notatki';

  @override
  String get widgetShowPinned => 'Przypięte notatki';

  @override
  String get widgetShowTag => 'Notatki z tagiem';

  @override
  String get widgetTag => 'Tag';

  @override
  String get widgetChooseNotes => 'Wybierz, co ma pokazywać widżet';

  @override
  String get widgetChooseNote => 'Wybierz notatkę';

  @override
  String get widgetTickItem => 'Zaznacz element';

  @override
  String get widgetNewChecklist => 'Nowa lista zadań';

  @override
  String get widgetRecordVoiceNote => 'Nagraj notatkę głosową';

  @override
  String get widgetSetupNoteHint => 'Pojawi się na ekranie głównym.';

  @override
  String get widgetSetupNotesTitle => 'Widżet Notatki';

  @override
  String get widgetShowAllHint => 'W tej samej kolejności co na liście';

  @override
  String get widgetShowPinnedHint => 'Tylko przypięte notatki';

  @override
  String get widgetShowTagHint => 'Tylko notatki z tym tagiem';

  @override
  String get widgetNoTags => 'Nie masz jeszcze żadnych tagów.';

  @override
  String get widgetNotLoaded => 'Tutaj pojawią się Twoje notatki';

  @override
  String get widgetNoPinned => 'Brak przypiętych notatek';

  @override
  String get widgetNoPinnedHint => 'Przypnij notatkę, aby ją tu zobaczyć.';

  @override
  String get widgetNoTagged => 'Brak notatek z tym tagiem';

  @override
  String get widgetChecked => 'Zaznaczone';

  @override
  String get widgetNotChecked => 'Niezaznaczone';

  @override
  String get nativeCameraUse =>
      'Anchor używa aparatu do robienia zdjęć do notatek i zdjęcia profilowego.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor używa mikrofonu do nagrywania notatek głosowych.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor używa biblioteki zdjęć do dodawania obrazów do notatek i wyboru zdjęcia profilowego.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor zapisuje zdjęcia z Twoich notatek w bibliotece zdjęć.';

  @override
  String get nativeMusicUse =>
      'Anchor używa biblioteki muzycznej do dodawania plików audio do notatek.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor łączy się z Twoim serwerem, gdy znajduje się on w sieci lokalnej.';

  @override
  String get settingsLanguage => 'Język';

  @override
  String get languageName => 'Polski';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
