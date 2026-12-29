// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class AppLocalizationsDa extends AppLocalizations {
  AppLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Tilbage';

  @override
  String get commonCancel => 'Annuller';

  @override
  String get commonClose => 'Luk';

  @override
  String get commonDone => 'Færdig';

  @override
  String get commonMenu => 'Menu';

  @override
  String get commonCloseMenu => 'Luk menuen';

  @override
  String get commonShowPassword => 'Vis adgangskode';

  @override
  String get commonHidePassword => 'Skjul adgangskode';

  @override
  String get commonSelectedNotes => 'Valgte noter';

  @override
  String get commonPlay => 'Afspil';

  @override
  String get commonPause => 'Pause';

  @override
  String commonPlayItem(String name) {
    return 'Afspil $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Sæt $name på pause';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, slået til';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, slået fra';
  }

  @override
  String get formOffline =>
      'Du er offline. Forbind til internettet for at fortsætte.';

  @override
  String get linkInvalid => 'Ugyldigt link';

  @override
  String get linkCantOpen => 'Linket kunne ikke åbnes';

  @override
  String get densityDefault => 'Standard';

  @override
  String get densityCompact => 'Kompakt';

  @override
  String get noteFontSans => 'Sans';

  @override
  String get noteFontSerif => 'Serif';

  @override
  String get noteFontMono => 'Mono';

  @override
  String get textSizeSmall => 'Lille';

  @override
  String get textSizeDefault => 'Standard';

  @override
  String get textSizeLarge => 'Stor';

  @override
  String get errorOffline => 'Ingen internetforbindelse.';

  @override
  String get errorTimeout => 'Serveren svarede ikke rettidigt.';

  @override
  String get errorCertificate => 'Serverens certifikat er ikke troværdigt.';

  @override
  String get errorCancelled => 'Anmodningen blev annulleret.';

  @override
  String get errorSignInAgain => 'Log ind igen for at fortsætte.';

  @override
  String get errorForbidden => 'Det har du ikke tilladelse til.';

  @override
  String get errorNotFound => 'Elementet blev ikke fundet.';

  @override
  String get errorIncompatible =>
      'Denne app og din server er ikke kompatible. Opdater appen eller serveren for at fortsætte.';

  @override
  String get errorCheckInput => 'Tjek dine indtastninger.';

  @override
  String get errorGeneric => 'Noget gik galt. Prøv igen.';

  @override
  String get errorServer => 'Der opstod en fejl på serveren. Prøv igen senere.';

  @override
  String get commonSave => 'Gem';

  @override
  String get commonSaving => 'Gemmer …';

  @override
  String get commonUndo => 'Fortryd';

  @override
  String get fieldName => 'Navn';

  @override
  String get fieldNameHint => 'Dit navn';

  @override
  String get fieldEmail => 'E-mailadresse';

  @override
  String get fieldEmailHint => 'navn@eksempel.dk';

  @override
  String get fieldPassword => 'Adgangskode';

  @override
  String get fieldCurrentPassword => 'Nuværende adgangskode';

  @override
  String get fieldNewPassword => 'Ny adgangskode';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mindst $count tegn.',
      one: 'Mindst 1 tegn.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Indtast dit navn.';

  @override
  String get authEnterEmail => 'Indtast din e-mailadresse.';

  @override
  String get authEnterValidEmail => 'Indtast en gyldig e-mailadresse.';

  @override
  String get authEnterPassword => 'Indtast din adgangskode.';

  @override
  String get authEnterCurrentPassword => 'Indtast din nuværende adgangskode.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adgangskoden skal være mindst $count tegn.',
      one: 'Adgangskoden skal være mindst 1 tegn.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials =>
      'E-mailadressen eller adgangskoden er forkert.';

  @override
  String get authPasswordless =>
      'Denne konto har ingen adgangskode. Log i stedet ind via din loginudbyder.';

  @override
  String get authPendingApproval =>
      'Din konto er endnu ikke blevet godkendt af en administrator.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'Login med e-mail og adgangskode er slået fra. Log i stedet ind med $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'Tilmelding med e-mail og adgangskode er slået fra. Tilmeld dig med $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'Login med e-mail og adgangskode er slået fra på denne server.';

  @override
  String get authPasswordSignUpOffHere =>
      'Tilmelding med e-mail og adgangskode er slået fra på denne server.';

  @override
  String get authRegistrationClosed =>
      'Man kan ikke oprette nye konti på denne server.';

  @override
  String get authEmailTaken =>
      'Der findes allerede en konto med denne e-mailadresse.';

  @override
  String get authLastAdmin =>
      'Ud over dig er der ingen administratorer på denne server. Gør først en anden person til administrator.';

  @override
  String get authWrongCurrentPassword =>
      'Din nuværende adgangskode er forkert.';

  @override
  String get authSamePassword =>
      'Den nye adgangskode skal være anderledes end den nuværende.';

  @override
  String get authUnreachable =>
      'Din server kan ikke nås. Tjek din forbindelse, og prøv igen.';

  @override
  String get authProviderNotSetUp =>
      'Der er ikke opsat en loginudbyder på denne server.';

  @override
  String get authProviderFailed =>
      'Loginet via din loginudbyder mislykkedes. Prøv igen.';

  @override
  String authProviderFailedWith(String detail) {
    return 'Loginet via din loginudbyder mislykkedes: $detail';
  }

  @override
  String get authSignIn => 'Log ind';

  @override
  String get authSigningIn => 'Logger ind …';

  @override
  String authContinueWith(String provider) {
    return 'Fortsæt med $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return '$provider åbnes …';
  }

  @override
  String get authWelcomeBack => 'Velkommen tilbage';

  @override
  String get authSignInToAnchor => 'Log ind for at bruge Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Log ind på $server';
  }

  @override
  String get authOfflineSignIn =>
      'Du er offline. Forbind til internettet for at logge ind.';

  @override
  String get authNewToAnchor => 'Ny i Anchor?';

  @override
  String get authCreateAnAccount => 'Opret en konto';

  @override
  String get authOr => 'eller';

  @override
  String get authCreateAccount => 'Opret konto';

  @override
  String get authCreatingAccount => 'Kontoen oprettes …';

  @override
  String get authCreateYourAccount => 'Opret din konto';

  @override
  String get authApprovalNeeded =>
      'Nye konti skal godkendes af en administrator, før du kan logge ind.';

  @override
  String get authRegisterSubtitle => 'Gem dine tanker.';

  @override
  String get authAlreadyHaveAccount => 'Har du allerede en konto?';

  @override
  String authWelcomeName(String name) {
    return 'Velkommen til Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Venter på godkendelse';

  @override
  String get authWaitingMessage =>
      'En administrator skal godkende din konto, før du kan logge ind.';

  @override
  String get authBackToSignIn => 'Tilbage til login';

  @override
  String get authTwoFactorTitle => 'Check your authenticator app';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Enter the 6-digit code for $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Enter the 6-digit code from your authenticator app.';

  @override
  String get authTwoFactorCodeLabel => 'Authenticator code';

  @override
  String get authVerify => 'Verify';

  @override
  String get authVerifying => 'Verifying…';

  @override
  String get authUseRecoveryCode => 'Use a recovery code instead';

  @override
  String get authUseAuthenticatorCode => 'Use an authenticator code instead';

  @override
  String get authRecoveryTitle => 'Use a recovery code';

  @override
  String get authRecoverySubtitle =>
      'Enter one of the codes you saved when you turned on two-factor. Each code works once.';

  @override
  String get fieldRecoveryCode => 'Recovery code';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Enter the 6-digit code.';

  @override
  String get authEnterRecoveryCode => 'Enter a recovery code.';

  @override
  String get authCodeIncorrect =>
      'That code didn’t work. Check it and try again.';

  @override
  String get authRecoveryCodeIncorrect =>
      'That recovery code didn’t work. Check it and try again.';

  @override
  String get authTwoFactorUnavailable =>
      'Two-factor is on for your account, but the server can’t check codes right now. Ask your admin.';

  @override
  String get twoFactorRequiredByAdmin =>
      'Your admin requires two-factor, so it has to stay on.';

  @override
  String get twoFactorSetupEnded => 'That setup ended. Start it again.';

  @override
  String get authCodeExpired => 'That sign-in took too long. Sign in again.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Too many wrong codes. Try again in $minutes minutes.',
      one: 'Too many wrong codes. Try again in 1 minute.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeOffline =>
      'You’re offline. Connect to the internet to verify your code.';

  @override
  String get twoFactorTitle => 'To-faktor-godkendelse';

  @override
  String get twoFactorHelp =>
      'Kræv en kode fra en Authenticator-app ved hvert login med din adgangskode.';

  @override
  String get twoFactorApp => 'Authenticator-app';

  @override
  String get twoFactorOn => 'Til';

  @override
  String get twoFactorOff => 'Fra';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Aktiveret den $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Endnu aldrig brugt';

  @override
  String get twoFactorLastUsedToday => 'Senest brugt i dag';

  @override
  String get twoFactorLastUsedYesterday => 'Senest brugt i går';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Senest brugt den $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Gendannelseskoder';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Brug en af dem, hvis du ikke længere har adgang til din Authenticator-app.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return '$count af $total tilbage';
  }

  @override
  String get twoFactorRequiredNotice =>
      'Din admin kræver to-faktor-godkendelse. Aktivér den, så du fortsat kan logge ind.';

  @override
  String get twoFactorSetUp => 'Konfigurér';

  @override
  String get twoFactorReplace => 'Erstat Authenticator-app';

  @override
  String get twoFactorNewCodes => 'Opret nye gendannelseskoder';

  @override
  String get twoFactorTurnOff => 'Deaktivér to-faktor';

  @override
  String get twoFactorLoadFailed =>
      'Dine to-faktor-indstillinger kunne ikke indlæses.';

  @override
  String get twoFactorOffline =>
      'Du er offline. Forbind til internettet for at ændre to-faktor-indstillingerne.';

  @override
  String get twoFactorUnavailable =>
      'To-faktor er ikke tilgængelig på denne server.';

  @override
  String get twoFactorTurnOnTitle => 'Aktivér to-faktor';

  @override
  String get twoFactorPasswordHint =>
      'Indtast din adgangskode for at fortsætte.';

  @override
  String get twoFactorReplaceTitle => 'Erstat Authenticator';

  @override
  String get twoFactorReplaceHint =>
      'Indtast din adgangskode og en kode fra din nuværende app. Den gamle app virker ikke længere, så snart den nye er aktiveret.';

  @override
  String get twoFactorTurnOffTitle => 'Deaktivér to-faktor';

  @override
  String get twoFactorTurnOffText =>
      'Du logger derefter kun ind med din adgangskode. Dine gendannelseskoder virker ikke længere.';

  @override
  String get twoFactorNewCodesTitle => 'Nye gendannelseskoder';

  @override
  String get twoFactorNewCodesText =>
      'Dine gamle koder virker ikke længere, så snart du opretter nye.';

  @override
  String get twoFactorContinue => 'Videre';

  @override
  String get twoFactorChecking => 'Tjekker …';

  @override
  String get twoFactorTurningOff => 'Deaktiverer …';

  @override
  String get twoFactorGettingCodes => 'Koder oprettes …';

  @override
  String get twoFactorTurnedOff => 'To-faktor er deaktiveret';

  @override
  String get twoFactorSetupTitle => 'Konfigurér Authenticator';

  @override
  String get twoFactorSetupText =>
      'Din Authenticator-app viser en ny kode hvert 30. sekund.';

  @override
  String get twoFactorEnrollText =>
      'Din admin kræver det, så du kan bruge Anchor videre. Det tager cirka et minut.';

  @override
  String get twoFactorSetupLoadFailed => 'Konfigurationen kunne ikke startes.';

  @override
  String get twoFactorAddToApp => 'Tilføj Anchor til din Authenticator-app';

  @override
  String get twoFactorOpenApp => 'Åbn Authenticator-appen';

  @override
  String get twoFactorNoApp =>
      'Der blev ikke åbnet nogen Authenticator-app. Indtast i stedet nøglen i din app.';

  @override
  String get twoFactorOrEnterKey => 'Eller indtast denne nøgle i appen';

  @override
  String get twoFactorCopyKey => 'Kopiér nøgle';

  @override
  String get twoFactorKeyCopied => 'Nøglen er kopieret';

  @override
  String get twoFactorEnterCode =>
      'Indtast derefter den 6-cifrede kode, som den viser';

  @override
  String get twoFactorSignsOutOthers =>
      'Ved aktivering bliver du logget ud på alle andre enheder.';

  @override
  String get twoFactorTurnOn => 'Aktivér';

  @override
  String get twoFactorTurningOn => 'Aktiverer …';

  @override
  String get twoFactorCodesTitle => 'Gem dine gendannelseskoder';

  @override
  String get twoFactorCodesIntro =>
      'Hvis du mister din telefon, kan du logge ind én gang med hver af disse koder.';

  @override
  String get twoFactorCodesReplaced =>
      'De erstatter dine gamle koder. Med hver af dem kan du logge ind én gang.';

  @override
  String get twoFactorCodesShownOnce => 'De vises ikke igen.';

  @override
  String get twoFactorCodesCopied => 'Koder kopieret';

  @override
  String get twoFactorCodesShare => 'Del';

  @override
  String get twoFactorCodesSaved => 'Jeg har opbevaret koderne sikkert';

  @override
  String get twoFactorCodesFileTitle => 'Gendannelseskoder til Anchor';

  @override
  String get twoFactorCodesFileHint =>
      'Hver kode kan kun bruges én gang. Opbevar dem sikkert.';

  @override
  String get authProviderEmailUnverified =>
      'Din loginudbyder har ikke bekræftet denne e-mailadresse. Derfor kan du ikke logge ind med den på kontoen med denne adresse. Bekræft den dér, eller log ind med e-mailadresse og adgangskode.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Denne e-mailadresse er allerede knyttet til en anden konto hos din loginudbyder.';

  @override
  String get deleteAccountTitle => 'Slet konto';

  @override
  String get deleteAccountWarning => 'Det kan ikke fortrydes.';

  @override
  String get deleteAccountMessage =>
      'Din konto, dine noter, etiketter, vedhæftede filer og påmindelser slettes permanent fra denne server. Noter, du har delt, bliver så heller ikke længere tilgængelige for andre.';

  @override
  String get deleteAccountExport =>
      'Hvis du vil beholde en kopi af dine noter, så eksportér dem først i web-appens indstillinger.';

  @override
  String get deleteAccountPasswordHelp =>
      'Indtast din adgangskode for at bekræfte.';

  @override
  String get deleteAccountConfirm => 'Slet konto';

  @override
  String get deleteAccountDeleting => 'Sletter …';

  @override
  String get deleteAccountDone => 'Kontoen er slettet';

  @override
  String get deleteAccountOffline =>
      'Du er offline. Forbind til internettet for at slette din konto.';

  @override
  String get deleteAccountDialogTitle => 'Slette kontoen?';

  @override
  String get deleteAccountDialogMessage =>
      'Din konto og dine noter slettes permanent fra denne server.';

  @override
  String get passwordTitle => 'Adgangskode';

  @override
  String get passwordChange => 'Skift adgangskode';

  @override
  String get passwordChanging => 'Ændrer …';

  @override
  String get passwordChanged => 'Adgangskoden er ændret';

  @override
  String get passwordOffline =>
      'Du er offline. Forbind til internettet for at ændre din adgangskode.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSaved => 'Profilen er gemt';

  @override
  String get profileOffline =>
      'Du er offline. Forbind til internettet for at ændre din profil.';

  @override
  String get profilePhoto => 'Profilbillede';

  @override
  String get profilePhotoVisible => 'Personer, du deler noter med, kan se det.';

  @override
  String get profileTakePhoto => 'Tag et billede';

  @override
  String get profileChoosePhoto => 'Vælg et billede';

  @override
  String get profileRemovePhoto => 'Fjern billede';

  @override
  String get profilePhotoUpdated => 'Billedet er opdateret';

  @override
  String get profilePhotoUpdateFailed => 'Billedet kunne ikke opdateres';

  @override
  String get profilePhotoRemoved => 'Billedet er fjernet';

  @override
  String get profilePhotoRemoveFailed => 'Billedet kunne ikke fjernes';

  @override
  String get profileEmailAdminOnly =>
      'Kun en administrator kan ændre din e-mailadresse.';

  @override
  String get profileChangePhoto => 'Skift profilbillede';

  @override
  String get commonContinue => 'Fortsæt';

  @override
  String commonExpandedItem(String label) {
    return '$label, udfoldet';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, sammenfoldet';
  }

  @override
  String get serverTitle => 'Server';

  @override
  String get serverWelcome => 'Velkommen til Anchor';

  @override
  String get serverSubtitle => 'Indtast din serveradresse for at komme i gang.';

  @override
  String get serverAddress => 'Serveradresse';

  @override
  String get serverAddressHint => 'notes.example.com';

  @override
  String get serverConnecting => 'Forbinder …';

  @override
  String get serverAdvanced => 'Avanceret';

  @override
  String get serverSelfSigned => 'Tillad selvsignerede certifikater';

  @override
  String get serverSelfSignedWarning =>
      'Brug det kun til en server, du selv administrerer. Anchor kan ikke bekræfte dets identitet.';

  @override
  String get serverCustomHeaders => 'Egne headere';

  @override
  String get serverCustomHeadersHint =>
      'Sendes med ved hver anmodning. Til en proxy foran din server, fx Cloudflare Access.';

  @override
  String get serverAddHeader => 'Tilføj header';

  @override
  String get serverRemoveHeader => 'Fjern header';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Fjern $name';
  }

  @override
  String get serverHeaderRemoved => 'Headeren er fjernet';

  @override
  String get serverHeaderNameLabel => 'Headernavn';

  @override
  String get serverHeaderValueLabel => 'Headerværdi';

  @override
  String get serverShowHeaderValue => 'Vis værdi';

  @override
  String get serverHideHeaderValue => 'Skjul værdi';

  @override
  String get serverHeaderNameHint => 'Navn';

  @override
  String get serverHeaderValueHint => 'Værdi';

  @override
  String serverHeaderLimit(int max) {
    return 'Højst $max headere.';
  }

  @override
  String get serverHeaderMissingName => 'Indtast et headernavn.';

  @override
  String get serverHeaderInvalidName => 'Indtast et gyldigt headernavn.';

  @override
  String get serverHeaderInvalidValue => 'Indtast en gyldig headerværdi.';

  @override
  String get serverHeaderReserved => 'Anchor sætter selv denne header.';

  @override
  String get serverHeaderDuplicate => 'Denne header findes allerede.';

  @override
  String get serverSelfHosted => 'Anchor kræver en selvhostet server.';

  @override
  String get serverEnterAddress => 'Indtast en serveradresse.';

  @override
  String get serverEnterValidAddress => 'Indtast en gyldig serveradresse.';

  @override
  String get serverConnectFailed =>
      'Forbindelsen til serveren kunne ikke oprettes. Prøv igen.';

  @override
  String serverNotAnchor(String host) {
    return '$host er ikke en Anchor-server. Tjek adressen.';
  }

  @override
  String serverUntrusted(String host) {
    return 'Certifikatet fra $host kunne ikke bekræftes. Hvis det er selvsigneret, så slå „Tillad selvsignerede certifikater“ til under „Avanceret“.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return '$host kan ikke nås. Tjek adressen, eller tilføj http://, hvis din server ikke bruger https.';
  }

  @override
  String serverUnreachable(String host) {
    return '$host kan ikke nås. Tjek adressen og din forbindelse.';
  }

  @override
  String get serverConnectAnyway => 'Forbind alligevel';

  @override
  String serverLinkLabel(String host) {
    return 'Server $host. Skift server';
  }

  @override
  String get commonMore => 'Mere';

  @override
  String get commonCopy => 'Kopiér';

  @override
  String get commonSelect => 'Vælg';

  @override
  String get commonSelectAll => 'Vælg alle';

  @override
  String get commonDeselectAll => 'Ryd valg';

  @override
  String get commonStopSelecting => 'Afslut valg';

  @override
  String commonSelectedCount(int count) {
    return '$count valgt';
  }

  @override
  String get settingsTitle => 'Indstillinger';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Profil';
  }

  @override
  String get settingsAppearance => 'Udseende';

  @override
  String get settingsDensity => 'Visningstæthed';

  @override
  String get settingsDensityHelp =>
      'Med „Kompakt“ kan flere noter være på skærmen.';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeLight => 'Lyst';

  @override
  String get themeDark => 'Mørkt';

  @override
  String get themeAutomatic => 'Automatisk';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsFont => 'Skrifttype';

  @override
  String get settingsTextSize => 'Tekststørrelse';

  @override
  String get settingsMoveChecked => 'Flyt afkrydsede elementer nedad';

  @override
  String get settingsMoveCheckedHelp =>
      'Afkrydsede elementer placeres under de åbne.';

  @override
  String get settingsPreviewTitle => 'Weekend i Lissabon';

  @override
  String get settingsPreviewText =>
      'Tag lidt bagage med. Bakkerne er stejle, og sporene er fulde fra klokken ni.';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsPassword => 'Adgangskode';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Din adgangskode styres af $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Din adgangskode styres af din loginudbyder.';

  @override
  String get settingsSignOut => 'Log ud';

  @override
  String get settingsDeleteAccount => 'Slet konto';

  @override
  String get settingsSigningOut => 'Logger ud …';

  @override
  String get settingsSignOutTitle => 'Logge ud?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ændringer er endnu ikke synkroniseret, men forbliver på denne enhed og overføres, når du logger ind igen.',
      one:
          '1 ændring er endnu ikke synkroniseret, men forbliver på denne enhed og overføres, når du logger ind igen.',
      zero:
          'Dine noter forbliver på denne enhed og synkroniseres igen, når du logger ind.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Hjælp';

  @override
  String get settingsLogs => 'Logfiler';

  @override
  String get settingsLogsHelp => 'Detaljer til fejlfinding';

  @override
  String get settingsGitHub => 'GitHub';

  @override
  String get settingsGitHubHelp => 'Source code, releases and issues';

  @override
  String get settingsDiscord => 'Discord';

  @override
  String get settingsDiscordHelp => 'Ask questions and share ideas';

  @override
  String get settingsSupport => 'Støt Anchor';

  @override
  String get settingsSupportHelp => 'Giv udvikleren en kop kaffe';

  @override
  String get settingsOffline => 'Offline. Ændringer gemmes på denne enhed.';

  @override
  String settingsSyncPaused(String reason) {
    return 'Synkronisering sat på pause. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return '$host kan ikke nås';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Forbundet til $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Forbundet til $host · Server $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Dine tanker, sikkert opbevaret.';

  @override
  String get logsTitle => 'Logfiler';

  @override
  String get logsMenuHelp =>
      'Når du kopierer og gemmer, er tidligere sessioner også med.';

  @override
  String get logsCopyAll => 'Kopiér alle';

  @override
  String get logsSaveToFile => 'Gem som fil';

  @override
  String get logsClear => 'Slet logfiler';

  @override
  String get logsCopiedAll => 'Logfiler kopieret, også fra tidligere sessioner';

  @override
  String get logsCopiedNewest =>
      'De nyeste poster er kopieret. Med „Gem som fil“ får du alle.';

  @override
  String get logsClearTitle => 'Slette logfilerne?';

  @override
  String get logsClearMessage =>
      'Alle logfiler på denne enhed slettes. Det kan ikke fortrydes.';

  @override
  String get logsCleared => 'Logfilerne er slettet';

  @override
  String get logsSaveDialog => 'Gem logfiler';

  @override
  String logsSaved(String name) {
    return '$name gemt';
  }

  @override
  String get logsSaveFailed => 'Logfilerne kunne ikke gemmes';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poster kopieret',
      one: '1 post kopieret',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Vælg poster';

  @override
  String get logsSearch => 'Søg i logfiler';

  @override
  String get logsSelected => 'Valgte poster';

  @override
  String get logsLevel => 'Logniveau';

  @override
  String get logsAll => 'Alle';

  @override
  String get logsErrors => 'Fejl';

  @override
  String get logsWarnings => 'Advarsler';

  @override
  String get logsInfo => 'Info';

  @override
  String get logsDebug => 'Debug';

  @override
  String get logsSessionNote =>
      'Kun denne session vises. Når du kopierer og gemmer, er tidligere sessioner også med.';

  @override
  String get logsNoMatches => 'Ingen matchende poster';

  @override
  String get logsNoMatchesHelp => 'Prøv et andet ord, eller vælg „Alle“.';

  @override
  String get logsEmpty => 'Ingen poster endnu';

  @override
  String get logsEmptyHelp => 'Aktiviteter fra denne session vises her.';

  @override
  String get logLevelError => 'Fejl';

  @override
  String get logLevelWarning => 'Advarsel';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelDebug => 'Debug';

  @override
  String get commonToday => 'I dag';

  @override
  String get commonTomorrow => 'I morgen';

  @override
  String get commonNotNow => 'Ikke nu';

  @override
  String get commonLater => 'Senere';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpenSettings => 'Åbn indstillinger';

  @override
  String get reminderTitle => 'Påmindelse';

  @override
  String get reminderSheetSubtitle => 'Du får besked på denne enhed.';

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
    return 'Påmindelse: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Forfalden påmindelse: $when';
  }

  @override
  String get reminderLaterToday => 'Senere i dag';

  @override
  String get reminderNextWeek => 'Næste uge';

  @override
  String get reminderNone => 'Ingen påmindelse';

  @override
  String get reminderPickTime => 'Vælg dato og klokkeslæt';

  @override
  String get reminderTimePassed => 'Dette tidspunkt er allerede passeret';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count minutter',
      one: 'Om et minut',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count timer',
      one: 'Om en time',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count dage',
      one: 'Om en dag',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Hver dag';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Hver $weekday';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Hver måned den $day.';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Hver måned den $day. eller den sidste dag';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Hvert år den $date';
  }

  @override
  String get repeatOnce => 'Én gang';

  @override
  String get repeatDaily => 'Dagligt';

  @override
  String get repeatWeekly => 'Ugentligt';

  @override
  String get repeatMonthly => 'Månedligt';

  @override
  String get repeatYearly => 'Årligt';

  @override
  String get reminderWhen => 'Tidspunkt';

  @override
  String get reminderPickDate => 'Vælg dato';

  @override
  String get reminderDate => 'Dato';

  @override
  String get reminderTime => 'Klokkeslæt';

  @override
  String get reminderRepeat => 'Gentag';

  @override
  String get reminderRemove => 'Fjern';

  @override
  String get reminderSetFailed => 'Påmindelsen kunne ikke gemmes';

  @override
  String get reminderNotifyTitle => 'Tillade notifikationer?';

  @override
  String get reminderNotifyMessage =>
      'For at du kan få dine påmindelser på denne enhed, skal Anchor have tilladelse til notifikationer.';

  @override
  String get reminderExactTitle => 'Tillade alarmer og påmindelser?';

  @override
  String get reminderExactMessage =>
      'Android kan udsætte påmindelser for at spare på batteriet. Med denne tilladelse kommer de til tiden.';

  @override
  String get reminderNotificationsOff =>
      'Notifikationer er slået fra. Slå dem til i din enheds indstillinger.';

  @override
  String get monthPrevious => 'Forrige måned';

  @override
  String get monthNext => 'Næste måned';

  @override
  String get reminderChannelName => 'Påmindelser';

  @override
  String get reminderChannelDescription => 'Påmindelser til dine noter';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Etiketter';

  @override
  String get tagNotesTitle => 'Tilføj etiketter';

  @override
  String get tagSaveFailed => 'Etiketten kunne ikke gemmes';

  @override
  String get tagUpdateFailed => 'Etiketterne kunne ikke opdateres';

  @override
  String tagNameTaken(String name) {
    return 'Der findes allerede en etiket ved navn „$name“.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Opret „$name“';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, tilføjet';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, ikke tilføjet';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, tilføjet til nogle noter';
  }

  @override
  String get tagSearchOrCreate => 'Søg efter eller opret en etiket';

  @override
  String get tagsEmpty =>
      'Ingen etiketter endnu. Indtast et navn for at oprette en ny.';

  @override
  String tagSheetLabel(String name) {
    return 'Etiket $name';
  }

  @override
  String get tagColor => 'Farve';

  @override
  String get tagRename => 'Omdøb etiket';

  @override
  String get tagDelete => 'Slet etiket';

  @override
  String tagDeleteTitle(String name) {
    return 'Slette etiketten „$name“?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Etiketten fjernes fra $count noter. Noterne selv forbliver.',
      one: 'Etiketten fjernes fra 1 note. Noten selv forbliver.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused => 'Denne etiket bruges ikke i nogen note.';

  @override
  String tagDeleted(String name) {
    return 'Etiketten „$name“ er slettet';
  }

  @override
  String get tagNew => 'Ny etiket';

  @override
  String get tagNamePreview => 'etiketnavn';

  @override
  String get tagNameHint => 'Etikettens navn';

  @override
  String get tagCreate => 'Opret etiket';

  @override
  String get tagRenameAction => 'Omdøb';

  @override
  String get colorRed => 'Rød';

  @override
  String get colorPink => 'Pink';

  @override
  String get colorPurple => 'Lilla';

  @override
  String get colorDeepPurple => 'Mørkelilla';

  @override
  String get colorIndigo => 'Indigo';

  @override
  String get colorBlue => 'Blå';

  @override
  String get colorLightBlue => 'Lyseblå';

  @override
  String get colorCyan => 'Turkis';

  @override
  String get colorTeal => 'Blågrøn';

  @override
  String get colorGreen => 'Grøn';

  @override
  String get colorLightGreen => 'Lysegrøn';

  @override
  String get colorLime => 'Gulgrøn';

  @override
  String get colorAmber => 'Rav';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorDeepOrange => 'Dyb orange';

  @override
  String get colorBrown => 'Brun';

  @override
  String get colorBlueGrey => 'Blågrå';

  @override
  String get colorYellow => 'Gul';

  @override
  String get syncSignedOutLead => 'Du er logget ud.';

  @override
  String get syncSignedOutText =>
      'Log ind igen for at synkronisere dine noter.';

  @override
  String get syncSignInAgainTitle => 'Log ind igen';

  @override
  String get syncSignInAgainMessage =>
      'Dine noter forbliver på denne enhed og synkroniseres, når du logger ind.';

  @override
  String get syncServerOutdatedLead => 'Opdater din server.';

  @override
  String get syncServerOutdatedText =>
      'Den er for gammel til at synkronisere med denne app.';

  @override
  String get syncServerOutdatedTitle => 'Opdater serveren';

  @override
  String get syncServerOutdatedMessage =>
      'Din Anchor-server er for gammel til at synkronisere med denne app. Opdater serveren for at fortsætte.';

  @override
  String get syncAppOutdatedLead => 'Opdater Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Denne app er for gammel til at synkronisere med din server.';

  @override
  String get syncAppOutdatedTitle => 'Opdater Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Denne app er for gammel til at synkronisere med din Anchor-server. Opdater appen for at fortsætte.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Indtil da forbliver dine noter på denne enhed.';
  }

  @override
  String get reminderAdd => 'Tilføj påmindelse';

  @override
  String get commonYesterday => 'I går';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personer',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ord',
      one: '1 ord',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectTitle => 'Vælg noter';

  @override
  String get noteUntitled => 'Uden titel';

  @override
  String namesTwo(String first, String second) {
    return '$first og $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second og $count andre',
      one: '$first, $second og 1 anden',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Kun du kan se denne note.';

  @override
  String get shareLoadFailed => 'Personerne med adgang kunne ikke indlæses.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delt med $count personer.',
      one: 'Delt med 1 person.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delt med $count personer. Opret forbindelse for at se, hvem der har adgang.',
      one:
          'Delt med 1 person. Opret forbindelse for at se, hvem der har adgang.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Delt med $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delt med $count personer',
      one: 'Delt med 1 person',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Kan se';

  @override
  String get shareCanEdit => 'Kan redigere';

  @override
  String dayTodayAt(String time) {
    return 'I dag kl. $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'I går kl. $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date kl. $time';
  }

  @override
  String get editedToday => 'Redigeret i dag';

  @override
  String get editedYesterday => 'Redigeret i går';

  @override
  String editedOn(String date) {
    return 'Redigeret den $date';
  }

  @override
  String get editedJustNow => 'Redigeret netop nu';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redigeret for $count min. siden',
      one: 'Redigeret for 1 min. siden',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Redigeret i dag kl. $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Redigeret i går kl. $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Redigeret den $date kl. $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noter slettes her efter $count dage.',
      one: 'Noter slettes her efter 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slettede noter forbliver her i $count dage.',
      one: 'Slettede noter forbliver her i 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dage tilbage',
      one: '1 dag tilbage',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Slettes den $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slettes efter $count dage.',
      one: 'Slettes efter 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ved hver ændring af noten gemmes en version, som opbevares i $count dage.',
      one:
          'Ved hver ændring af noten gemmes en version, som opbevares i én dag.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Versioner slettes efter $count dage.',
      one: 'Versioner slettes efter én dag.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Tidligere version';

  @override
  String get historyNotSaved => 'Ikke gemt';

  @override
  String get historyBeforeRestore => 'Før gendannelse';

  @override
  String get historySomeone => 'Ukendt';

  @override
  String get historyYou => 'Du';

  @override
  String get navNotes => 'Noter';

  @override
  String get navArchive => 'Arkiv';

  @override
  String get navTrash => 'Papirkurv';

  @override
  String drawerAccount(String name) {
    return '$name, indstillinger';
  }

  @override
  String shareNowCanView(String person) {
    return '$person kan nu se noten';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person kan nu redigere noten';
  }

  @override
  String get revisionComparedCurrent => 'Sammenlignet med den aktuelle version';

  @override
  String revisionComparedTodayAt(String time) {
    return 'Sammenlignet med versionen fra i dag kl. $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'Sammenlignet med versionen fra i går kl. $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'Sammenlignet med versionen fra $date kl. $time';
  }

  @override
  String get listArchiveLine => 'Skjult i „Noter“';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slettes permanent efter $count dage',
      one: 'Slettes permanent efter 1 dag',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved => 'Offline · Ændringer gemmes på denne enhed';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Offline · $count ændringer afventer',
      one: 'Offline · 1 ændring afventer',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'Synkroniseringen mislykkedes';

  @override
  String listTitleMenu(String title) {
    return '$title, åbn menuen';
  }

  @override
  String get searchNotes => 'Søg i noter';

  @override
  String get searchArchive => 'Søg i arkivet';

  @override
  String get searchTrash => 'Søg i papirkurven';

  @override
  String get actionTag => 'Etiketter';

  @override
  String get actionPin => 'Fastgør';

  @override
  String get actionUnpin => 'Frigør';

  @override
  String get actionShare => 'Del';

  @override
  String get actionHistory => 'Versionshistorik';

  @override
  String get actionMakeCopy => 'Opret kopi';

  @override
  String get noteCopyMade => 'Kopien er oprettet';

  @override
  String get noteCopyFailed => 'Kopien kunne ikke oprettes';

  @override
  String get actionUncheckAll => 'Fjern alle afkrydsninger';

  @override
  String get actionDeleteChecked => 'Slet afkrydsede elementer';

  @override
  String get actionArchive => 'Arkivér';

  @override
  String get actionUnarchive => 'Hent fra arkivet';

  @override
  String get actionDelete => 'Slet';

  @override
  String get actionRemove => 'Fjern';

  @override
  String get actionRestore => 'Gendan';

  @override
  String get actionDeletePermanently => 'Slet permanent';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter fastgjort',
      one: 'Noten er fastgjort',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter frigjort',
      one: 'Noten er frigjort',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter arkiveret',
      one: 'Noten er arkiveret',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter hentet fra arkivet',
      one: 'Noten er hentet fra arkivet',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afkrydsninger fjernet',
      one: 'Afkrydsning fjernet',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afkrydsede elementer slettet',
      one: 'Afkrydset element slettet',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter gendannet',
      one: 'Noten er gendannet',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter slettet permanent',
      one: 'Noten er slettet permanent',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter flyttet til papirkurven',
      one: 'Noten er flyttet til papirkurven',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count delte noter fjernet',
      one: 'Delt note fjernet',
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
      other: '$count noter flyttet til papirkurven.',
      one: '1 note flyttet til papirkurven.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count delte noter fjernet.',
      one: '1 delt note fjernet.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle => 'Fjern den delte note?';

  @override
  String get notesRemoveSharedMessage =>
      'Du ser den først igen, hvis den deles med dig en gang mere.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slette $count noter?',
      one: 'Slette 1 note?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count noter delt med dig fjernes fra dine noter. Du ser dem først igen, hvis de deles med dig en gang mere.',
      one:
          'En note delt med dig fjernes fra dine noter. Du ser den først igen, hvis den deles med dig en gang mere.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle => 'Slette noten permanent?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Slette $count noter permanent?',
      one: 'Slette 1 note permanent?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Det kan ikke fortrydes. Alle, du har delt dem med, mister også adgangen.',
      one:
          'Det kan ikke fortrydes. Alle, du har delt den med, mister også adgangen.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Tøm papirkurven';

  @override
  String get trashNothing => 'Intet at slette';

  @override
  String get trashEmptyTitle => 'Tømme papirkurven?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noter slettes permanent. Det kan ikke fortrydes.',
      one: '1 note slettes permanent. Det kan ikke fortrydes.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Papirkurven er tømt';

  @override
  String get listViewOptions => 'Visningsindstillinger';

  @override
  String searchTag(String tag) {
    return 'Søg i #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Ingen resultater for „$query“';
  }

  @override
  String get searchNoResultsHelp => 'Tjek stavemåden, eller prøv andre ord.';

  @override
  String get archiveEmptyTitle => 'Ingen arkiverede noter';

  @override
  String get archiveEmptyHelp =>
      'Arkivér noter, du vil gemme, men ikke se hver dag.';

  @override
  String get trashEmptyStateTitle => 'Papirkurven er tom';

  @override
  String tagEmptyTitle(String tag) {
    return 'Ingen noter med #$tag';
  }

  @override
  String get tagEmptyHelp => 'Nye noter, du opretter her, får denne etiket.';

  @override
  String get notesLoading => 'Noter indlæses';

  @override
  String get notesEmptyTitle => 'Ingen noter endnu';

  @override
  String get notesEmptyHelp => 'Tryk på „Ny note“ for at skrive din første.';

  @override
  String get notesLoadFailedTitle => 'Noter kunne ikke indlæses';

  @override
  String get notesLoadFailedHelp => 'Tjek din forbindelse, og prøv igen.';

  @override
  String get notesLoadPausedHelp =>
      'Dine noter vises her, så snart de er synkroniseret.';

  @override
  String get noteNew => 'Ny note';

  @override
  String get cardNotSynced => 'Endnu ikke synkroniseret';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count billeder',
      one: '1 billede',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Delt af $name';
  }

  @override
  String get actionSharing => 'Delt';

  @override
  String get actionMoveToTrash => 'Flyt til papirkurven';

  @override
  String get actionRemoveFromMine => 'Fjern fra mine noter';

  @override
  String get readOnlyInTrash => 'I papirkurven.';

  @override
  String get readOnlyViewOnly => 'Kun til visning.';

  @override
  String get readOnlyOwnerEdits =>
      'Kun den, der har delt noten, kan redigere den.';

  @override
  String readOnlySharedBy(String name) {
    return 'Delt af $name.';
  }

  @override
  String get noteArchived => 'Arkiveret';

  @override
  String get tagAdd => 'Tilføj etiket';

  @override
  String tagRemoveNamed(String tag) {
    return 'Fjern $tag';
  }

  @override
  String get starterList => 'Liste';

  @override
  String get starterAttachment => 'Billede eller lyd';

  @override
  String get attachmentPictureDeleted => 'Billedet er slettet';

  @override
  String get attachmentVoiceDeleted => 'Stemmenoten er slettet';

  @override
  String get attachmentAddLabel => 'Tilføj billede eller lyd';

  @override
  String get attachmentAdd => 'Tilføj';

  @override
  String get pullOffline =>
      'Du er offline. Dine ændringer er gemt på denne enhed.';

  @override
  String get pullSyncing => 'Synkroniserer …';

  @override
  String get pullUpToDate => 'Opdateret';

  @override
  String get pullFailed =>
      'Synkroniseringen mislykkedes. Dine ændringer er gemt på denne enhed.';

  @override
  String get searchClear => 'Ryd søgning';

  @override
  String get lineText => 'Tekst';

  @override
  String get lineH1 => 'Overskrift 1';

  @override
  String get lineH2 => 'Overskrift 2';

  @override
  String get lineH3 => 'Overskrift 3';

  @override
  String get lineChecklist => 'Tjekliste';

  @override
  String get lineBullet => 'Punktliste';

  @override
  String get lineNumbered => 'Nummereret liste';

  @override
  String get lineQuote => 'Citat';

  @override
  String get lineCode => 'Kodeblok';

  @override
  String get editorLink => 'Link';

  @override
  String get slashWordsChecklist =>
      'todo to-do task checkbox list tjekliste opgave opgaver afkryds afhak færdig liste';

  @override
  String get slashWordsH1 => 'h1 title titel overskrift';

  @override
  String get slashWordsH2 =>
      'h2 subtitle undertitel underoverskrift mellemoverskrift';

  @override
  String get slashWordsH3 => 'h3 underoverskrift mellemoverskrift';

  @override
  String get slashWordsBullet =>
      'unordered ul dashes punkttegn stikord punkter bindestreger liste';

  @override
  String get slashWordsNumbered =>
      'ordered ol nummereret nummerering numre tal liste';

  @override
  String get slashWordsQuote => 'blockquote citation citat';

  @override
  String get slashWordsCode => 'pre snippet kode kodeblok programkode';

  @override
  String get slashWordsText =>
      'paragraph plain normal body afsnit brødtekst standard';

  @override
  String get slashWordsLink =>
      'url web address webadresse adresse internetadresse webside link';

  @override
  String get slashWordsAttachment =>
      'image img photo file voice recording attachment billede fil stemmenote optagelse vedhæftet lyd';

  @override
  String get barFormatting => 'Formatering';

  @override
  String get barList => 'Liste';

  @override
  String get barSelected => 'Markeret tekst';

  @override
  String get barStyles => 'Tekststile';

  @override
  String get barColors => 'Fremhævningsfarver';

  @override
  String get barLineStyles => 'Linjestile';

  @override
  String get toolOutdent => 'Formindsk indrykning';

  @override
  String get toolIndent => 'Forøg indrykning';

  @override
  String get toolBold => 'Fed';

  @override
  String get toolItalic => 'Kursiv';

  @override
  String get toolUnderline => 'Understreget';

  @override
  String get toolStrikethrough => 'Gennemstreget';

  @override
  String get toolInlineCode => 'Inline code';

  @override
  String get toolClearFormatting => 'Clear formatting';

  @override
  String get toolHighlight => 'Fremhæv';

  @override
  String get toolRemoveHighlight => 'Fjern fremhævning';

  @override
  String get toolRedo => 'Gentag';

  @override
  String get toolHideKeyboard => 'Skjul tastatur';

  @override
  String get editorEmptyItem => 'Tomt element';

  @override
  String get editorLinkCopied => 'Linket er kopieret';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count afkrydsede elementer',
      one: '1 afkrydset element',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Tilføj link';

  @override
  String get linkEdit => 'Rediger link';

  @override
  String get linkTextHint => 'Tekst';

  @override
  String get commonOpen => 'Åbn';

  @override
  String get commonEdit => 'Rediger';

  @override
  String get commonRemove => 'Fjern';

  @override
  String get editorSlashHint => 'Tast / for flere muligheder';

  @override
  String get editorPlaceholder => 'Kom i gang med at skrive';

  @override
  String get editorEmbedPicture => 'Picture';

  @override
  String get editorEmbedVideo => 'Video';

  @override
  String get editorEmbedUnsupported => 'Unsupported content';

  @override
  String get commonTryAgain => 'Prøv igen';

  @override
  String get historyCurrent => 'Aktuelle version';

  @override
  String get historySavedOnPhone => 'Gemt på denne enhed';

  @override
  String get historyNoChanges => 'Ingen ændringer';

  @override
  String get historyEmptyTitle => 'Ingen tidligere versioner endnu';

  @override
  String get historyFetchFailed =>
      'Versioner fra dine andre enheder kunne ikke hentes.';

  @override
  String get historyOffline =>
      'Forbind til internettet for at se versioner fra dine andre enheder.';

  @override
  String diffAdded(int count) {
    return '$count tilføjet';
  }

  @override
  String diffRemoved(int count) {
    return '$count fjernet';
  }

  @override
  String diffChanged(int count) {
    return '$count ændret';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linjer tilføjet',
      one: '1 linje tilføjet',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linjer fjernet',
      one: '1 linje fjernet',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linjer ændret',
      one: '1 linje ændret',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vis $count uændrede linjer',
      one: 'Vis 1 uændret linje',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uændrede linjer',
      one: '1 uændret linje',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Tilføjet:';

  @override
  String get diffRemovedMark => 'Fjernet:';

  @override
  String get diffChangedMark => 'Ændret:';

  @override
  String get diffCheckedMark => 'Afkrydset:';

  @override
  String get diffUncheckedMark => 'Ikke afkrydset:';

  @override
  String get diffRemovedTitle => 'Gammel titel:';

  @override
  String get diffAddedTitle => 'Ny titel:';

  @override
  String get revisionNotSavedLead => 'Ikke gemt.';

  @override
  String get revisionNotSavedText =>
      'Denne ændring blev ikke gemt, fordi noten var blevet ændret på en anden enhed. Gendan den, eller kopiér det, du har brug for.';

  @override
  String get revisionAlreadyMatches =>
      'Noten svarer allerede til denne version';

  @override
  String get revisionRestoreFailed => 'Denne version kunne ikke gendannes';

  @override
  String get revisionRestoring => 'Gendanner …';

  @override
  String get revisionBackToList => 'Tilbage til versionslisten';

  @override
  String get revisionNewer => 'Nyere version';

  @override
  String get revisionOlder => 'Ældre version';

  @override
  String revisionPosition(int index, int count) {
    return '$index af $count';
  }

  @override
  String get revisionGone => 'Denne version er ikke længere tilgængelig.';

  @override
  String get revisionSameAsNext =>
      'Samme tekst som i den efterfølgende version.';

  @override
  String get revisionSameAsCurrent => 'Samme tekst som i den aktuelle version.';

  @override
  String get revisionEmpty => 'Denne version er tom.';

  @override
  String shareFailed(String name) {
    return 'Noten kunne ikke deles med $name';
  }

  @override
  String shareAccessFor(String name) {
    return 'Adgang for $name';
  }

  @override
  String shareRevoked(String name) {
    return '$name har ikke længere adgang';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'Adgangen for $name kunne ikke fjernes';
  }

  @override
  String shareChangeFailed(String name) {
    return 'Adgangen for $name kunne ikke ændres';
  }

  @override
  String get shareSubtitle =>
      'Personer, du tilføjer, ser denne note i deres liste.';

  @override
  String get shareOffline => 'Forbind til internettet for at dele denne note.';

  @override
  String get shareSearchHint => 'Tilføj personer via navn eller e-mail';

  @override
  String get shareNoMatches =>
      'Ingen resultater. Du kan kun tilføje personer, der har en konto på denne server.';

  @override
  String get shareRecent => 'Senest delt med';

  @override
  String get sharePeople => 'Personer';

  @override
  String shareAddPerson(String name) {
    return 'Tilføj $name';
  }

  @override
  String get shareWithAccess => 'Personer med adgang';

  @override
  String shareYou(String name) {
    return '$name (dig)';
  }

  @override
  String get shareOwner => 'Ejer';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Ændr adgangen for $name';
  }

  @override
  String get commonOffline => 'Offline';

  @override
  String commonDeleteItem(String name) {
    return 'Slet $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index af $count';
  }

  @override
  String get addToNote => 'Tilføj til noten';

  @override
  String get addAudioFormats =>
      'Anchor understøtter lydformaterne MP3, WAV, M4A, OGG og AAC';

  @override
  String get addPhotoUnsupported =>
      'Dette billede kunne ikke tilføjes. Prøv med JPEG eller PNG.';

  @override
  String get addMicDenied =>
      'Giv i indstillingerne adgang til mikrofonen for at optage';

  @override
  String get addTakePhoto => 'Tag et billede';

  @override
  String get addChoosePhoto => 'Vælg et billede';

  @override
  String get addRecordAudio => 'Optag lyd';

  @override
  String get addAudioFile => 'Lydfil';

  @override
  String get recordingTitle => 'Optagelse';

  @override
  String get recordingHelp =>
      'Tal helt normalt. Optagelsen forbliver på denne enhed, indtil den er uploadet.';

  @override
  String get recordingReviewTitle => 'Din optagelse';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count sekunder. Lyt til optagelsen, og gem den eller optag den igen.',
      one: '1 sekund. Lyt til optagelsen, og gem den eller optag den igen.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Maksimal længde nået. Lyt til optagelsen, og gem den eller optag den igen.';

  @override
  String recordingElapsed(String time) {
    return 'Optager, $time';
  }

  @override
  String get recordingStop => 'Stop';

  @override
  String get recordingDiscard => 'Kassér';

  @override
  String get recordingAgain => 'Én gang til';

  @override
  String get voiceOffline =>
      'Du kan afspille denne stemmenote, når du er online igen';

  @override
  String get voiceNote => 'Stemmenote';

  @override
  String get voiceLoadFailed => 'Kunne ikke indlæse';

  @override
  String get attachmentUploading => 'Uploader …';

  @override
  String get attachmentUploadFailed => 'Upload mislykkedes';

  @override
  String voicePosition(String name) {
    return 'Position i $name';
  }

  @override
  String get pictureAllowPhotos =>
      'Giv i indstillingerne adgang til billeder for at gemme billeder';

  @override
  String get pictureSaved => 'Gemt i billeder';

  @override
  String get pictureSaveFailed => 'Billedet kunne ikke gemmes';

  @override
  String get pictureOffline => 'Dette billede vises, når du er online igen';

  @override
  String get pictureLoadFailed => 'Dette billede kunne ikke indlæses';

  @override
  String get pictureSaveToPhotos => 'Gem i billeder';

  @override
  String attachmentRetry(String name) {
    return 'Prøv igen, $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, åbn';
  }

  @override
  String get groupPinned => 'Fastgjort';

  @override
  String get groupOthers => 'Øvrige';

  @override
  String get groupArchived => 'Arkiveret';

  @override
  String get noteBackground => 'Baggrund';

  @override
  String get notePattern => 'Mønster';

  @override
  String get noteColorDefault => 'Standard';

  @override
  String get patternDots => 'Prikker';

  @override
  String get patternGrid => 'Kvadrater';

  @override
  String get patternLines => 'Linjer';

  @override
  String get patternWaves => 'Bølger';

  @override
  String get patternGroceries => 'Indkøb';

  @override
  String get patternMusic => 'Musik';

  @override
  String get patternTravel => 'Rejser';

  @override
  String get patternCode => 'Kode';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewMasonry => 'Mosaik';

  @override
  String get viewGrid => 'Gitter';

  @override
  String get viewList => 'Liste';

  @override
  String get viewSortBy => 'Sortér efter';

  @override
  String get viewDateEdited => 'Redigeringsdato';

  @override
  String get viewDateCreated => 'Oprettelsesdato';

  @override
  String get viewTitle => 'Titel';

  @override
  String get viewAtoZ => 'A til Å';

  @override
  String get viewZtoA => 'Å til A';

  @override
  String get viewNewestFirst => 'Nyeste først';

  @override
  String get viewOldestFirst => 'Ældste først';

  @override
  String get noteUnsynced => 'Ændringer endnu ikke synkroniseret';

  @override
  String get noteOnThisPhone => 'På denne enhed';

  @override
  String get noteGone => 'Denne note er ikke længere tilgængelig';

  @override
  String get reminderRemoved => 'Påmindelsen er fjernet';

  @override
  String get versionRestored => 'Versionen er gendannet';

  @override
  String get attachmentPictureAdded => 'Billede tilføjet';

  @override
  String get attachmentVoiceAdded => 'Stemmenote tilføjet';

  @override
  String get attachmentPictureAddedOffline =>
      'Billede tilføjet. Uploades, når du er online igen.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Stemmenote tilføjet. Uploades, når du er online igen.';

  @override
  String get attachmentPictureAddFailed => 'Billedet kunne ikke tilføjes';

  @override
  String get attachmentVoiceAddFailed => 'Stemmenoten kunne ikke tilføjes';

  @override
  String get attachmentAudioAdded => 'Lydfil tilføjet';

  @override
  String get attachmentAudioAddedOffline =>
      'Lydfil tilføjet. Uploades, når du er online igen.';

  @override
  String get attachmentAudioAddFailed => 'Lydfilen kunne ikke tilføjes';

  @override
  String get attachmentTooBig => 'Filer over 50 MB kan ikke tilføjes.';

  @override
  String get attachmentAudioDeleted => 'Lydfilen er slettet';

  @override
  String get audioFileOffline =>
      'Du kan afspille denne lydfil, når du er online igen';

  @override
  String get noteTitleHint => 'Titel';

  @override
  String get viewOrder => 'Rækkefølge';

  @override
  String get editorDragHint => 'Træk for at flytte';

  @override
  String get slashMenuLabel => 'Indsæt';

  @override
  String get slashNoResults => 'Ingen resultater';

  @override
  String get noteColor => 'Farve';

  @override
  String cardChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fuldført',
      one: '1 fuldført',
    );
    return '$_temp0';
  }

  @override
  String cardAllChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count fuldførte',
      one: '1 af 1 fuldført',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetTitle => 'Ny note';

  @override
  String shareTag(String name) {
    return 'Etiket $name';
  }

  @override
  String get shareSignIn => 'Log ind i Anchor for at gemme delt indhold.';

  @override
  String get shareOpenApp => 'Åbn Anchor';

  @override
  String get shareNothing => 'Her er intet, som Anchor kan gemme.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filer kunne ikke tilføjes.',
      one: '1 fil kunne ikke tilføjes.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filer kan ikke tilføjes. Anchor understøtter kun billeder og lydfiler.',
      one:
          '1 fil kan ikke tilføjes. Anchor understøtter kun billeder og lydfiler.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filer er større end 50 MB og kan ikke tilføjes.',
      one: '1 fil er større end 50 MB og kan ikke tilføjes.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Kun de første 20 filer tilføjes.';

  @override
  String shareRemoveItem(String name) {
    return 'Fjern $name';
  }

  @override
  String get widgetNotesName => 'Noter';

  @override
  String get widgetNotesDescription =>
      'Dine noter som kort: alle, de fastgjorte eller en etiket.';

  @override
  String get widgetNoteName => 'Note';

  @override
  String get widgetNoteDescription =>
      'En note på din startskærm, med tjekliste til at afkrydse.';

  @override
  String get widgetCaptureName => 'Hurtig notering';

  @override
  String get widgetCaptureDescription =>
      'Skriv en note, start en tjekliste, tag et billede eller optag en stemmenote med ét tryk.';

  @override
  String get widgetRemindersName => 'Påmindelser';

  @override
  String get widgetRemindersDescription =>
      'Dine kommende påmindelser, hver i sin notens farve.';

  @override
  String get widgetCaptureNote => 'Note';

  @override
  String get widgetCapturePhoto => 'Billede';

  @override
  String get widgetCaptureVoice => 'Optagelse';

  @override
  String widgetItemsLeft(int count) {
    return '$count tilbage';
  }

  @override
  String widgetItemsChecked(int count) {
    return '$count afkrydsede';
  }

  @override
  String widgetMore(int count) {
    return '$count flere';
  }

  @override
  String get widgetSignedOut => 'Log ind for at se dine noter';

  @override
  String get widgetEmpty => 'Ingen noter endnu';

  @override
  String get widgetEmptyHint => 'Tryk på + for at skrive din første.';

  @override
  String get widgetNoteGone => 'Denne note er ikke tilgængelig';

  @override
  String get widgetPickAnotherIos =>
      'Tryk og hold nede for at vælge en anden note.';

  @override
  String get widgetPickAnother => 'Tryk for at vælge en anden note.';

  @override
  String get widgetViewOnly => 'Kun visning';

  @override
  String get widgetNoReminders => 'Ingen kommende påmindelser';

  @override
  String get widgetAddItem => 'Tilføj element';

  @override
  String get widgetShow => 'Vis';

  @override
  String get widgetShowAll => 'Alle noter';

  @override
  String get widgetShowPinned => 'Fastgjorte noter';

  @override
  String get widgetShowTag => 'Noter med en etiket';

  @override
  String get widgetTag => 'Etiket';

  @override
  String get widgetChooseNotes => 'Vælg, hvad widget\'en viser';

  @override
  String get widgetChooseNote => 'Vælg note';

  @override
  String get widgetTickItem => 'Afkryds element';

  @override
  String get widgetNewChecklist => 'Ny tjekliste';

  @override
  String get widgetRecordVoiceNote => 'Optag stemmenote';

  @override
  String get widgetSetupNoteHint => 'Den vises på din startskærm.';

  @override
  String get widgetSetupNotesTitle => 'Note-widget';

  @override
  String get widgetShowAllHint => 'I rækkefølgen fra din liste';

  @override
  String get widgetShowPinnedHint => 'Kun de fastgjorte noter';

  @override
  String get widgetShowTagHint => 'Kun noterne med denne etiket';

  @override
  String get widgetNoTags => 'Du har ingen etiketter endnu.';

  @override
  String get widgetNotLoaded => 'Dine noter vises her';

  @override
  String get widgetNoPinned => 'Ingen fastgjorte noter';

  @override
  String get widgetNoPinnedHint => 'Fastgør en note for at se den her.';

  @override
  String get widgetNoTagged => 'Ingen noter med denne etiket';

  @override
  String get widgetChecked => 'Afkrydset';

  @override
  String get widgetNotChecked => 'Ikke afkrydset';

  @override
  String get nativeCameraUse =>
      'Anchor bruger kameraet til at tage billeder til dine noter og dit profilbillede.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor bruger mikrofonen til at optage stemmenoter.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor bruger dit billedbibliotek, så du kan tilføje billeder til noter og vælge dit profilbillede.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor gemmer billeder fra dine noter i dit billedbibliotek.';

  @override
  String get nativeMusicUse =>
      'Anchor bruger dit musikbibliotek til at tilføje lydfiler til noter.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor forbinder til din server, når den er i dit lokale netværk.';

  @override
  String get settingsLanguage => 'Sprog';

  @override
  String get languageName => 'Dansk';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
