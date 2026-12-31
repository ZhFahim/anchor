// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class AppLocalizationsSv extends AppLocalizations {
  AppLocalizationsSv([String locale = 'sv']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Tillbaka';

  @override
  String get commonCancel => 'Avbryt';

  @override
  String get commonClose => 'Stäng';

  @override
  String get commonDone => 'Klar';

  @override
  String get commonMenu => 'Meny';

  @override
  String get commonCloseMenu => 'Stäng meny';

  @override
  String get commonShowPassword => 'Visa lösenord';

  @override
  String get commonHidePassword => 'Dölj lösenord';

  @override
  String get commonSelectedNotes => 'Valda anteckningar';

  @override
  String get commonPlay => 'Spela upp';

  @override
  String get commonPause => 'Pausa';

  @override
  String commonPlayItem(String name) {
    return 'Spela upp $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Pausa $name';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, på';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, av';
  }

  @override
  String get formOffline =>
      'Du är offline. Anslut till internet för att fortsätta.';

  @override
  String get linkInvalid => 'Ogiltig länk';

  @override
  String get linkCantOpen => 'Kunde inte öppna länken';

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
  String get textSizeSmall => 'Liten';

  @override
  String get textSizeDefault => 'Standard';

  @override
  String get textSizeLarge => 'Stor';

  @override
  String get errorOffline => 'Ingen internetanslutning.';

  @override
  String get errorTimeout => 'Servern tog för lång tid på sig att svara.';

  @override
  String get errorCertificate => 'Serverns certifikat är inte betrott.';

  @override
  String get errorCancelled => 'Begäran avbröts.';

  @override
  String get errorSignInAgain => 'Logga in igen för att fortsätta.';

  @override
  String get errorForbidden => 'Du har inte behörighet att utföra åtgärden.';

  @override
  String get errorNotFound => 'Det gick inte att hitta objektet.';

  @override
  String get errorIncompatible =>
      'Den här appen och din server är inte kompatibla. Uppdatera dem för att fortsätta.';

  @override
  String get errorCheckInput => 'Kontrollera uppgifterna du angav.';

  @override
  String get errorGeneric => 'Något gick fel. Försök igen.';

  @override
  String get errorServer =>
      'Servern stötte på ett problem. Försök igen senare.';

  @override
  String get commonSave => 'Spara';

  @override
  String get commonSaving => 'Sparar…';

  @override
  String get commonUndo => 'Ångra';

  @override
  String get fieldName => 'Namn';

  @override
  String get fieldNameHint => 'Ditt namn';

  @override
  String get fieldEmail => 'E-post';

  @override
  String get fieldEmailHint => 'du@exempel.com';

  @override
  String get fieldPassword => 'Lösenord';

  @override
  String get fieldCurrentPassword => 'Nuvarande lösenord';

  @override
  String get fieldNewPassword => 'Nytt lösenord';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Minst $count tecken.',
      one: 'Minst 1 tecken.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Ange ditt namn.';

  @override
  String get authEnterEmail => 'Ange din e-postadress.';

  @override
  String get authEnterValidEmail => 'Ange en giltig e-postadress.';

  @override
  String get authEnterPassword => 'Ange ditt lösenord.';

  @override
  String get authEnterCurrentPassword => 'Ange ditt nuvarande lösenord.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Använd minst $count tecken.',
      one: 'Använd minst 1 tecken.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials => 'Felaktig e-post eller lösenord.';

  @override
  String get authPasswordless =>
      'Det här kontot använder inget lösenord. Logga in med din leverantör i stället.';

  @override
  String get authPendingApproval =>
      'Ditt konto väntar på godkännande av en administratör.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'Inloggning med e-post och lösenord är avstängd. Logga in med $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'Registrering med e-post och lösenord är avstängd. Registrera dig med $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'Inloggning med e-post och lösenord är avstängt på den här servern.';

  @override
  String get authPasswordSignUpOffHere =>
      'Registrering med e-post och lösenord är avstängt på den här servern.';

  @override
  String get authRegistrationClosed =>
      'Den här servern accepterar inte nya konton.';

  @override
  String get authEmailTaken =>
      'Det finns redan ett konto med den här e-postadressen.';

  @override
  String get authLastAdmin =>
      'Du är den enda administratören på den här servern. Gör någon annan till administratör först.';

  @override
  String get authWrongCurrentPassword => 'Ditt nuvarande lösenord är fel.';

  @override
  String get authSamePassword =>
      'Ditt nya lösenord måste skilja sig från det nuvarande.';

  @override
  String get authUnreachable =>
      'Kunde inte nå servern. Kontrollera anslutningen och försök igen.';

  @override
  String get authProviderNotSetUp =>
      'Inloggning med leverantör är inte inställt på den här servern.';

  @override
  String get authProviderFailed =>
      'Kunde inte logga in med din leverantör. Försök igen.';

  @override
  String authProviderFailedWith(String detail) {
    return 'Kunde inte logga in med din leverantör: $detail';
  }

  @override
  String get authSignIn => 'Logga in';

  @override
  String get authSigningIn => 'Loggar in…';

  @override
  String authContinueWith(String provider) {
    return 'Fortsätt med $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return 'Öppnar $provider…';
  }

  @override
  String get authWelcomeBack => 'Välkommen tillbaka';

  @override
  String get authSignInToAnchor => 'Logga in för att fortsätta till Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Logga in på $server';
  }

  @override
  String get authOfflineSignIn =>
      'Du är offline. Anslut till internet för att logga in.';

  @override
  String get authNewToAnchor => 'Ny här på Anchor?';

  @override
  String get authCreateAnAccount => 'Skapa ett konto';

  @override
  String get authOr => 'eller';

  @override
  String get authCreateAccount => 'Skapa konto';

  @override
  String get authCreatingAccount => 'Skapar konto…';

  @override
  String get authCreateYourAccount => 'Skapa ditt konto';

  @override
  String get authApprovalNeeded =>
      'Nya konton måste godkännas av en administratör innan du kan logga in.';

  @override
  String get authRegisterSubtitle => 'Börja fånga dina tankar.';

  @override
  String get authAlreadyHaveAccount => 'Har du redan ett konto?';

  @override
  String authWelcomeName(String name) {
    return 'Välkommen till Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Väntar på godkännande';

  @override
  String get authWaitingMessage =>
      'En administratör behöver godkänna ditt konto innan du kan logga in.';

  @override
  String get authBackToSignIn => 'Tillbaka till inloggning';

  @override
  String get authTwoFactorTitle => 'Kontrollera din autentiseringsapp';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Ange den sexsiffriga koden för $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Ange den sexsiffriga koden från din autentiseringsapp.';

  @override
  String get authTwoFactorCodeLabel => 'Autentiseringskod';

  @override
  String get authVerify => 'Verifiera';

  @override
  String get authVerifying => 'Verifierar…';

  @override
  String get authUseRecoveryCode => 'Använd en återställningskod i stället';

  @override
  String get authUseAuthenticatorCode =>
      'Använd en autentiseringskod i stället';

  @override
  String get authRecoveryTitle => 'Använd en återställningskod';

  @override
  String get authRecoverySubtitle =>
      'Ange en av koderna du sparade när du aktiverade tvåfaktor. Varje kod fungerar bara en gång.';

  @override
  String get fieldRecoveryCode => 'Återställningskod';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Ange den sexsiffriga koden.';

  @override
  String get authEnterRecoveryCode => 'Ange en återställningskod.';

  @override
  String get authCodeIncorrect =>
      'Koden fungerade inte. Kontrollera den och försök igen.';

  @override
  String get authRecoveryCodeIncorrect =>
      'Återställningskoden fungerade inte. Kontrollera den och försök igen.';

  @override
  String get authTwoFactorUnavailable =>
      'Tvåfaktorsautentisering är på för ditt konto, men servern kan inte kontrollera koder just nu. Fråga din administratör.';

  @override
  String get twoFactorRequiredByAdmin =>
      'Din administratör kräver tvåfaktor, så det måste vara på.';

  @override
  String get twoFactorSetupEnded => 'Inställningen avbröts. Börja om.';

  @override
  String get authCodeExpired => 'Inloggningen tog för lång tid. Logga in igen.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'För många felaktiga koder. Försök igen om $minutes minuter.',
      one: 'För många felaktiga koder. Försök igen om 1 minut.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeOffline =>
      'Du är offline. Anslut till internet för att verifiera koden.';

  @override
  String get twoFactorTitle => 'Tvåfaktorsautentisering';

  @override
  String get twoFactorHelp =>
      'Be om en kod från en autentiseringsapp varje gång du loggar in med ditt lösenord.';

  @override
  String get twoFactorApp => 'Autentiseringsapp';

  @override
  String get twoFactorOn => 'På';

  @override
  String get twoFactorOff => 'Av';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Aktiverad $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Aldrig använd';

  @override
  String get twoFactorLastUsedToday => 'Senast använd i dag';

  @override
  String get twoFactorLastUsedYesterday => 'Senast använd i går';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Senast använd $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Återställningskoder';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Använd en om du förlorar åtkomsten till din autentiseringsapp.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return '$count av $total kvar';
  }

  @override
  String get twoFactorRequiredNotice =>
      'Din administratör kräver tvåfaktorsautentisering. Aktivera det för att kunna fortsätta logga in.';

  @override
  String get twoFactorSetUp => 'Ställ in';

  @override
  String get twoFactorReplace => 'Byt autentiseringsapp';

  @override
  String get twoFactorNewCodes => 'Hämta nya återställningskoder';

  @override
  String get twoFactorTurnOff => 'Stäng av tvåfaktorsautentisering';

  @override
  String get twoFactorLoadFailed =>
      'Kunde inte läsa in dina inställningar för tvåfaktorsautentisering.';

  @override
  String get twoFactorOffline =>
      'Du är offline. Anslut till internet för att ändra tvåfaktorsautentisering.';

  @override
  String get twoFactorUnavailable =>
      'Tvåfaktorsautentisering är inte tillgängligt på den här servern.';

  @override
  String get twoFactorTurnOnTitle => 'Aktivera tvåfaktorsautentisering';

  @override
  String get twoFactorPasswordHint => 'Ange ditt lösenord för att fortsätta.';

  @override
  String get twoFactorReplaceTitle => 'Byt autentiserare';

  @override
  String get twoFactorReplaceHint =>
      'Ange ditt lösenord och en kod från din nuvarande app. Den gamla appen slutar fungera när den nya är aktiverad.';

  @override
  String get twoFactorTurnOffTitle => 'Stäng av tvåfaktor';

  @override
  String get twoFactorTurnOffText =>
      'Du loggar in med bara ditt lösenord. Dina återställningskoder slutar fungera.';

  @override
  String get twoFactorNewCodesTitle => 'Nya återställningskoder';

  @override
  String get twoFactorNewCodesText =>
      'Dina gamla koder slutar fungera så snart du får nya.';

  @override
  String get twoFactorContinue => 'Fortsätt';

  @override
  String get twoFactorChecking => 'Kontrollerar…';

  @override
  String get twoFactorTurningOff => 'Stänger av…';

  @override
  String get twoFactorGettingCodes => 'Hämtar koder…';

  @override
  String get twoFactorTurnedOff => 'Tvåfaktorsautentisering avstängd';

  @override
  String get twoFactorSetupTitle => 'Ställ in autentiserare';

  @override
  String get twoFactorSetupText =>
      'Din autentiseringsapp visar en ny kod var 30:e sekund.';

  @override
  String get twoFactorEnrollText =>
      'Din administratör kräver det för att du ska kunna använda Anchor. Det tar ungefär en minut.';

  @override
  String get twoFactorSetupLoadFailed => 'Kunde inte starta inställningen.';

  @override
  String get twoFactorAddToApp => 'Lägg till Anchor i din autentiseringsapp';

  @override
  String get twoFactorOpenApp => 'Öppna autentiseringsapp';

  @override
  String get twoFactorNoApp =>
      'Ingen autentiseringsapp öppnades. Ange nyckeln i din app i stället.';

  @override
  String get twoFactorOrEnterKey => 'Eller ange den här nyckeln i appen';

  @override
  String get twoFactorCopyKey => 'Kopiera nyckel';

  @override
  String get twoFactorKeyCopied => 'Nyckel kopierad';

  @override
  String get twoFactorEnterCode => 'Ange sedan den sexsiffriga koden den visar';

  @override
  String get twoFactorSignsOutOthers =>
      'Om du aktiverar detta loggas du ut på alla andra enheter.';

  @override
  String get twoFactorTurnOn => 'Aktivera';

  @override
  String get twoFactorTurningOn => 'Aktiverar…';

  @override
  String get twoFactorCodesTitle => 'Spara dina återställningskoder';

  @override
  String get twoFactorCodesIntro =>
      'Om du tappar telefonen låter var och en av dessa koder dig komma in en gång.';

  @override
  String get twoFactorCodesReplaced =>
      'De ersätter dina gamla koder. Var och en låter dig komma in en gång.';

  @override
  String get twoFactorCodesShownOnce => 'Vi visar dem inte igen.';

  @override
  String get twoFactorCodesCopied => 'Koder kopierade';

  @override
  String get twoFactorCodesShare => 'Dela';

  @override
  String get twoFactorCodesSaved =>
      'Jag har sparat koderna på ett säkert ställe';

  @override
  String get twoFactorCodesFileTitle => 'Anchor-återställningskoder';

  @override
  String get twoFactorCodesFileHint =>
      'Varje kod fungerar en gång. Förvara dem säkert.';

  @override
  String get authProviderEmailUnverified =>
      'Din inloggningsleverantör har inte verifierat den här e-postadressen, så den kan inte logga in på kontot som använder den. Verifiera den där, eller logga in med din e-post och ditt lösenord.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Den här e-postadressen är redan kopplad till ett annat konto hos din inloggningsleverantör.';

  @override
  String get deleteAccountTitle => 'Radera konto';

  @override
  String get deleteAccountWarning => 'Det här kan inte ångras.';

  @override
  String get deleteAccountMessage =>
      'Ditt konto, dina anteckningar, taggar, bilagor och påminnelser raderas permanent från den här servern. Anteckningar du har delat blir inte längre tillgängliga för andra.';

  @override
  String get deleteAccountExport =>
      'För att behålla en kopia av dina anteckningar, exportera dem från Inställningar på webben först.';

  @override
  String get deleteAccountPasswordHelp =>
      'Ange ditt lösenord för att bekräfta.';

  @override
  String get deleteAccountConfirm => 'Radera konto';

  @override
  String get deleteAccountDeleting => 'Raderar…';

  @override
  String get deleteAccountDone => 'Kontot raderat';

  @override
  String get deleteAccountOffline =>
      'Du är offline. Anslut till internet för att radera ditt konto.';

  @override
  String get deleteAccountDialogTitle => 'Radera ditt konto?';

  @override
  String get deleteAccountDialogMessage =>
      'Ditt konto och dina anteckningar raderas permanent från den här servern.';

  @override
  String get passwordTitle => 'Lösenord';

  @override
  String get passwordChange => 'Byt lösenord';

  @override
  String get passwordChanging => 'Ändrar…';

  @override
  String get passwordChanged => 'Lösenordet ändrat. Andra enheter loggades ut.';

  @override
  String get passwordOffline =>
      'Du är offline. Anslut till internet för att byta lösenord.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSaved => 'Profilen sparad';

  @override
  String get profileOffline =>
      'Du är offline. Anslut till internet för att ändra din profil.';

  @override
  String get profilePhoto => 'Profilbild';

  @override
  String get profilePhotoVisible =>
      'Personer du delar anteckningar med kan se den.';

  @override
  String get profileTakePhoto => 'Ta bild';

  @override
  String get profileChoosePhoto => 'Välj bild';

  @override
  String get profileRemovePhoto => 'Ta bort bild';

  @override
  String get profilePhotoUpdated => 'Bilden uppdaterad';

  @override
  String get profilePhotoUpdateFailed => 'Kunde inte uppdatera din bild';

  @override
  String get profilePhotoRemoved => 'Bilden borttagen';

  @override
  String get profilePhotoRemoveFailed => 'Kunde inte ta bort din bild';

  @override
  String get profileEmailAdminOnly =>
      'Endast en administratör kan ändra din e-post.';

  @override
  String get profileChangePhoto => 'Byt profilbild';

  @override
  String get commonContinue => 'Fortsätt';

  @override
  String commonExpandedItem(String label) {
    return '$label, expanderad';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, ihopfälld';
  }

  @override
  String get serverTitle => 'Server';

  @override
  String get serverWelcome => 'Välkommen till Anchor';

  @override
  String get serverSubtitle => 'Ange din serveradress för att komma igång.';

  @override
  String get serverAddress => 'Serveradress';

  @override
  String get serverAddressHint => 'notes.example.com';

  @override
  String get serverConnecting => 'Ansluter…';

  @override
  String get serverAdvanced => 'Avancerat';

  @override
  String get serverSelfSigned => 'Tillåt självsignerade certifikat';

  @override
  String get serverSelfSignedWarning =>
      'Använd bara med en server du själv hanterar. Anchor kan inte verifiera dess identitet.';

  @override
  String get serverCustomHeaders => 'Egna rubriker';

  @override
  String get serverCustomHeadersHint =>
      'Skickas med varje begäran. För en proxy framför din server, till exempel Cloudflare Access.';

  @override
  String get serverAddHeader => 'Lägg till rubrik';

  @override
  String get serverRemoveHeader => 'Ta bort rubrik';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Ta bort $name';
  }

  @override
  String get serverHeaderRemoved => 'Rubriken borttagen';

  @override
  String get serverHeaderNameLabel => 'Rubriknamn';

  @override
  String get serverHeaderValueLabel => 'Rubrikinnehåll';

  @override
  String get serverShowHeaderValue => 'Visa innehåll';

  @override
  String get serverHideHeaderValue => 'Dölj innehåll';

  @override
  String get serverHeaderNameHint => 'Namn';

  @override
  String get serverHeaderValueHint => 'Innehåll';

  @override
  String serverHeaderLimit(int max) {
    return 'Högst $max rubriker.';
  }

  @override
  String get serverHeaderMissingName => 'Ange ett rubriknamn.';

  @override
  String get serverHeaderInvalidName => 'Ange ett giltigt rubriknamn.';

  @override
  String get serverHeaderInvalidValue => 'Ange ett giltigt rubrikinnehåll.';

  @override
  String get serverHeaderReserved => 'Anchor sätter den här rubriken själv.';

  @override
  String get serverHeaderDuplicate => 'Den här rubriken är redan tillagd.';

  @override
  String get serverSelfHosted => 'Anchor kräver en server du själv hostar.';

  @override
  String get serverEnterAddress => 'Ange en serveradress.';

  @override
  String get serverEnterValidAddress => 'Ange en giltig serveradress.';

  @override
  String get serverConnectFailed =>
      'Kunde inte ansluta till servern. Försök igen.';

  @override
  String serverNotAnchor(String host) {
    return '$host är inte en Anchor-server. Kontrollera adressen.';
  }

  @override
  String serverUntrusted(String host) {
    return 'Kunde inte verifiera certifikatet för $host. Om det är självsignerat, slå på Tillåt självsignerade certifikat under Avancerat.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return 'Kunde inte nå $host. Kontrollera adressen, eller lägg till http:// om din server inte använder https.';
  }

  @override
  String serverUnreachable(String host) {
    return 'Kunde inte nå $host. Kontrollera adressen och din anslutning.';
  }

  @override
  String get serverConnectAnyway => 'Anslut ändå';

  @override
  String serverLinkLabel(String host) {
    return 'Server $host. Byt server';
  }

  @override
  String get commonMore => 'Mer';

  @override
  String get commonCopy => 'Kopiera';

  @override
  String get commonSelect => 'Välj';

  @override
  String get commonSelectAll => 'Välj alla';

  @override
  String get commonDeselectAll => 'Avmarkera alla';

  @override
  String get commonStopSelecting => 'Sluta välja';

  @override
  String commonSelectedCount(int count) {
    return '$count valda';
  }

  @override
  String get settingsTitle => 'Inställningar';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Profil';
  }

  @override
  String get settingsAppearance => 'Utseende';

  @override
  String get settingsDensity => 'Täthet';

  @override
  String get settingsDensityHelp =>
      'Tätare rymmer fler anteckningar på skärmen.';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeLight => 'Ljust';

  @override
  String get themeDark => 'Mörkt';

  @override
  String get themeAutomatic => 'Automatiskt';

  @override
  String get settingsEditor => 'Redigerare';

  @override
  String get settingsFont => 'Typsnitt';

  @override
  String get settingsTextSize => 'Textstorlek';

  @override
  String get settingsMoveChecked => 'Flytta markerade punkter till slutet';

  @override
  String get settingsMoveCheckedHelp =>
      'Markerade punkter flyttas nedanför de omarkerade.';

  @override
  String get settingsPreviewTitle => 'Helg i Lissabon';

  @override
  String get settingsPreviewText =>
      'Packa lätt. Backarna är branta och spårvagnarna fylls vid nio.';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsPassword => 'Lösenord';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Ditt lösenord hanteras av $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Ditt lösenord hanteras av din inloggningsleverantör.';

  @override
  String get settingsSignOut => 'Logga ut';

  @override
  String get settingsDeleteAccount => 'Radera konto';

  @override
  String get settingsSigningOut => 'Loggar ut…';

  @override
  String get settingsSignOutTitle => 'Logga ut?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ändringar har inte synkats än. De stannar på den här telefonen och synkas när du loggar in igen.',
      one:
          '1 ändring har inte synkats än. Den stannar på den här telefonen och synkas när du loggar in igen.',
      zero:
          'Dina anteckningar stannar på den här telefonen och synkas igen när du loggar in.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Hjälp';

  @override
  String get settingsLogs => 'Loggar';

  @override
  String get settingsLogsHelp => 'Aktivitetsdetaljer för felsökning';

  @override
  String get settingsGitHub => 'GitHub';

  @override
  String get settingsGitHubHelp => 'Källkod, utgåvor och ärenden';

  @override
  String get settingsDiscord => 'Discord';

  @override
  String get settingsDiscordHelp => 'Ställ frågor och dela idéer';

  @override
  String get settingsSupport => 'Stöd Anchor';

  @override
  String get settingsSupportHelp => 'Bjud utvecklaren på en kaffe';

  @override
  String get settingsOffline =>
      'Offline. Ändringar sparas på den här telefonen.';

  @override
  String settingsSyncPaused(String reason) {
    return 'Synkroniseringen är pausad. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return 'Kan inte nå $host';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Ansluten till $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Ansluten till $host · Server $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Dina tankar, säkert samlade.';

  @override
  String get logsTitle => 'Loggar';

  @override
  String get logsMenuHelp =>
      'Kopiera och Spara omfattar även tidigare sessioner.';

  @override
  String get logsCopyAll => 'Kopiera alla';

  @override
  String get logsSaveToFile => 'Spara till fil';

  @override
  String get logsClear => 'Rensa loggar';

  @override
  String get logsCopiedAll => 'Loggar kopierade, även tidigare sessioner';

  @override
  String get logsCopiedNewest =>
      'De nyaste loggarna kopierades. Spara till fil för att få alla.';

  @override
  String get logsClearTitle => 'Rensa loggar?';

  @override
  String get logsClearMessage =>
      'Alla loggar på den här telefonen raderas. Det här kan inte ångras.';

  @override
  String get logsCleared => 'Loggarna rensade';

  @override
  String get logsSaveDialog => 'Spara loggar';

  @override
  String logsSaved(String name) {
    return 'Sparade $name';
  }

  @override
  String get logsSaveFailed => 'Kunde inte spara loggarna';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loggar kopierade',
      one: '1 logg kopierad',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Välj loggar';

  @override
  String get logsSearch => 'Sök i loggarna';

  @override
  String get logsSelected => 'Valda loggar';

  @override
  String get logsLevel => 'Loggnivå';

  @override
  String get logsAll => 'Alla';

  @override
  String get logsErrors => 'Fel';

  @override
  String get logsWarnings => 'Varningar';

  @override
  String get logsInfo => 'Info';

  @override
  String get logsDebug => 'Debug';

  @override
  String get logsSessionNote =>
      'Visar bara den här sessionen. Kopiera och Spara omfattar även tidigare sessioner.';

  @override
  String get logsNoMatches => 'Inga matchande loggar';

  @override
  String get logsNoMatchesHelp => 'Prova ett annat ord eller visa alla nivåer.';

  @override
  String get logsEmpty => 'Inga loggar än';

  @override
  String get logsEmptyHelp => 'Aktivitet från den här sessionen visas här.';

  @override
  String get logLevelError => 'Fel';

  @override
  String get logLevelWarning => 'Varning';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelDebug => 'Debug';

  @override
  String get commonToday => 'I dag';

  @override
  String get commonTomorrow => 'I morgon';

  @override
  String get commonNotNow => 'Inte nu';

  @override
  String get commonLater => 'Senare';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpenSettings => 'Öppna inställningar';

  @override
  String get reminderTitle => 'Påminnelse';

  @override
  String get reminderSheetSubtitle =>
      'Du får en avisering på den här telefonen.';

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
    return 'Påminnelse: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Försenad påminnelse: $when';
  }

  @override
  String get reminderLaterToday => 'Senare i dag';

  @override
  String get reminderNextWeek => 'Nästa vecka';

  @override
  String get reminderNone => 'Ingen påminnelse';

  @override
  String get reminderPickTime => 'Välj datum och tid';

  @override
  String get reminderTimePassed => 'Den här tiden har redan passerat';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count minuter',
      one: 'Om 1 minut',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count timmar',
      one: 'Om 1 timme',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Om $count dagar',
      one: 'Om 1 dag',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Upprepas varje dag';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Upprepas varje $weekday';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Upprepas månadsvis den $day';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Upprepas månadsvis den $day eller sista dagen i månaden';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Upprepas varje år den $date';
  }

  @override
  String get repeatOnce => 'En gång';

  @override
  String get repeatDaily => 'Dagligen';

  @override
  String get repeatWeekly => 'Varje vecka';

  @override
  String get repeatMonthly => 'Månadsvis';

  @override
  String get repeatYearly => 'Årligen';

  @override
  String get reminderWhen => 'När';

  @override
  String get reminderPickDate => 'Välj ett datum';

  @override
  String get reminderDate => 'Datum';

  @override
  String get reminderTime => 'Tid';

  @override
  String get reminderRepeat => 'Upprepa';

  @override
  String get reminderRemove => 'Ta bort';

  @override
  String get reminderSetFailed => 'Kunde inte ställa in påminnelsen';

  @override
  String get reminderNotifyTitle => 'Tillåt aviseringar?';

  @override
  String get reminderNotifyMessage =>
      'Anchor behöver tillstånd att skicka aviseringar så att dina påminnelser kan visas på den här telefonen.';

  @override
  String get reminderExactTitle => 'Tillåt exakta larm?';

  @override
  String get reminderExactMessage =>
      'Android kan fördröja påminnelser för att spara batteri. Tillåt exakta larm så att de ringer i tid.';

  @override
  String get reminderNotificationsOff =>
      'Aviseringar är avstängda. Slå på dem i telefonens inställningar.';

  @override
  String get monthPrevious => 'Föregående månad';

  @override
  String get monthNext => 'Nästa månad';

  @override
  String get reminderChannelName => 'Påminnelser';

  @override
  String get reminderChannelDescription =>
      'Påminnelser du ställer in på dina anteckningar';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar',
      one: '1 anteckning',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Taggar';

  @override
  String get tagNotesTitle => 'Tagga anteckningar';

  @override
  String get tagSaveFailed => 'Kunde inte spara taggen';

  @override
  String get tagUpdateFailed => 'Kunde inte uppdatera taggarna';

  @override
  String tagNameTaken(String name) {
    return 'Det finns redan en tagg som heter ”$name”.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Skapa ”$name”';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, tillagd';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, inte tillagd';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, tillagd på vissa anteckningar';
  }

  @override
  String get tagSearchOrCreate => 'Sök eller skapa en tagg';

  @override
  String get tagsEmpty => 'Inga taggar än. Skriv ett namn för att skapa en.';

  @override
  String tagSheetLabel(String name) {
    return 'Tagg $name';
  }

  @override
  String get tagColor => 'Färg';

  @override
  String get tagRename => 'Byt namn på tagg';

  @override
  String get tagDelete => 'Radera tagg';

  @override
  String tagDeleteTitle(String name) {
    return 'Radera taggen ”$name”?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Taggen tas bort från $count anteckningar. Dina anteckningar raderas inte.',
      one: 'Taggen tas bort från 1 anteckning. Din anteckning raderas inte.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused =>
      'Den här taggen finns inte på några anteckningar.';

  @override
  String tagDeleted(String name) {
    return 'Taggen ”$name” raderad';
  }

  @override
  String get tagNew => 'Ny tagg';

  @override
  String get tagNamePreview => 'taggnamn';

  @override
  String get tagNameHint => 'Taggnamn';

  @override
  String get tagCreate => 'Skapa tagg';

  @override
  String get tagRenameAction => 'Byt namn';

  @override
  String get colorRed => 'Röd';

  @override
  String get colorPink => 'Rosa';

  @override
  String get colorPurple => 'Lila';

  @override
  String get colorDeepPurple => 'Mörklila';

  @override
  String get colorIndigo => 'Indigo';

  @override
  String get colorBlue => 'Blå';

  @override
  String get colorLightBlue => 'Ljusblå';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorTeal => 'Blågrön';

  @override
  String get colorGreen => 'Grön';

  @override
  String get colorLightGreen => 'Ljusgrön';

  @override
  String get colorLime => 'Lime';

  @override
  String get colorAmber => 'Bärnsten';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorDeepOrange => 'Mörkorange';

  @override
  String get colorBrown => 'Brun';

  @override
  String get colorBlueGrey => 'Blågrå';

  @override
  String get colorYellow => 'Gul';

  @override
  String get syncSignedOutLead => 'Utloggad.';

  @override
  String get syncSignedOutText =>
      'Logga in igen för att synka dina anteckningar.';

  @override
  String get syncSignInAgainTitle => 'Logga in igen';

  @override
  String get syncSignInAgainMessage =>
      'Dina anteckningar stannar på den här telefonen och synkas när du loggar in.';

  @override
  String get syncServerOutdatedLead => 'Uppdatera din server.';

  @override
  String get syncServerOutdatedText =>
      'Serverns version är för gammal för att synka med den här appen.';

  @override
  String get syncServerOutdatedTitle => 'Uppdatera din server';

  @override
  String get syncServerOutdatedMessage =>
      'Din Anchor-serverns version är för gammal för att synka med den här appen. Uppdatera servern för att fortsätta.';

  @override
  String get syncAppOutdatedLead => 'Uppdatera Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Den här appens version är för gammal för att synka med din server.';

  @override
  String get syncAppOutdatedTitle => 'Uppdatera Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Den här appen är för gammal för att synka med din Anchor-server. Uppdatera appen för att fortsätta.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Dina anteckningar stannar på den här telefonen tills vidare.';
  }

  @override
  String get reminderAdd => 'Lägg till en påminnelse';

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
  String get notesSelectTitle => 'Välj anteckningar';

  @override
  String get noteUntitled => 'Utan rubrik';

  @override
  String namesTwo(String first, String second) {
    return '$first och $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second och $count till',
      one: '$first, $second och 1 till',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Bara du kan se den här anteckningen.';

  @override
  String get shareLoadFailed => 'Kunde inte läsa in personerna med åtkomst.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delad med $count personer.',
      one: 'Delad med 1 person.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delad med $count personer. Anslut för att se vilka som har åtkomst.',
      one: 'Delad med 1 person. Anslut för att se vilka som har åtkomst.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Delad med $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delad med $count personer',
      one: 'Delad med 1 person',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Kan visa';

  @override
  String get shareCanEdit => 'Kan redigera';

  @override
  String dayTodayAt(String time) {
    return 'I dag kl. $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'Igår kl. $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date kl. $time';
  }

  @override
  String get editedToday => 'Redigerad i dag';

  @override
  String get editedYesterday => 'Redigerad i går';

  @override
  String editedOn(String date) {
    return 'Redigerad $date';
  }

  @override
  String get editedJustNow => 'Redigerad nyss';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redigerad för $count min sedan',
      one: 'Redigerad för 1 min sedan',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Redigerad i dag kl. $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Redigerad igår kl. $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Redigerad $date kl. $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anteckningar här raderas efter $count dagar.',
      one: 'Anteckningar här raderas efter 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anteckningar du raderar stannar här i $count dagar.',
      one: 'Anteckningar du raderar stannar här i 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagar kvar',
      one: '1 dag kvar',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Raderas den $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Raderas efter $count dagar.',
      one: 'Raderas efter 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'En version sparas varje gång anteckningen ändras och behålls i $count dagar.',
      one:
          'En version sparas varje gång anteckningen ändras och behålls i 1 dag.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ändringar äldre än $count dagar tas bort.',
      one: 'Ändringar äldre än 1 dag tas bort.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Tidigare version';

  @override
  String get historyNotSaved => 'Inte sparad';

  @override
  String get historyBeforeRestore => 'Före återställning';

  @override
  String get historySomeone => 'Någon';

  @override
  String get historyYou => 'Du';

  @override
  String get navNotes => 'Anteckningar';

  @override
  String get navArchive => 'Arkiv';

  @override
  String get navTrash => 'Papperskorg';

  @override
  String drawerAccount(String name) {
    return '$name, Inställningar';
  }

  @override
  String shareNowCanView(String person) {
    return '$person kan nu visa';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person kan nu redigera';
  }

  @override
  String get revisionComparedCurrent => 'Jämförd med den nuvarande versionen';

  @override
  String revisionComparedTodayAt(String time) {
    return 'Jämförd med i dag kl. $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'Jämförd med i går kl. $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'Jämförd med $date kl. $time';
  }

  @override
  String get listArchiveLine => 'Dold från Anteckningar';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Raderas efter $count dagar',
      one: 'Raderas efter 1 dag',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved =>
      'Offline · ändringar sparas på den här telefonen';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Offline · $count ändringar att synka',
      one: 'Offline · 1 ändring att synka',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'Kunde inte synka';

  @override
  String listTitleMenu(String title) {
    return '$title, öppna meny';
  }

  @override
  String get searchNotes => 'Sök anteckningar';

  @override
  String get searchArchive => 'Sök i arkivet';

  @override
  String get searchTrash => 'Sök i papperskorgen';

  @override
  String get actionTag => 'Tagg';

  @override
  String get actionPin => 'Fäst';

  @override
  String get actionUnpin => 'Lösgör';

  @override
  String get actionShare => 'Dela';

  @override
  String get actionHistory => 'Versionshistorik';

  @override
  String get actionMakeCopy => 'Gör en kopia';

  @override
  String get noteCopyMade => 'Kopian skapad';

  @override
  String get noteCopyFailed => 'Kunde inte skapa en kopia';

  @override
  String get actionUncheckAll => 'Avmarkera alla';

  @override
  String get actionDeleteChecked => 'Radera markerade punkter';

  @override
  String get actionArchive => 'Arkivera';

  @override
  String get actionUnarchive => 'Avarkivera';

  @override
  String get actionDelete => 'Radera';

  @override
  String get actionRemove => 'Ta bort';

  @override
  String get actionRestore => 'Återställ';

  @override
  String get actionDeletePermanently => 'Radera permanent';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar fästa',
      one: 'Anteckning fäst',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar lösgjorda',
      one: 'Anteckning lösgjord',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar arkiverade',
      one: 'Anteckning arkiverad',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar avarkiverade',
      one: 'Anteckning avarkiverad',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count punkter avmarkerade',
      one: 'Punkt avmarkerad',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count markerade punkter raderade',
      one: 'Markerad punkt raderad',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar återställda',
      one: 'Anteckning återställd',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar permanent raderade',
      one: 'Anteckning permanent raderad',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar flyttade till papperskorgen',
      one: 'Anteckning flyttad till papperskorgen',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar borttagna från dina anteckningar',
      one: 'Anteckning borttagen från dina anteckningar',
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
      other: '$count anteckningar flyttade till papperskorgen.',
      one: '1 anteckning flyttad till papperskorgen.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count borttagna från dina anteckningar.',
      one: '1 borttagen från dina anteckningar.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle =>
      'Ta bort den här anteckningen från dina anteckningar?';

  @override
  String get notesRemoveSharedMessage =>
      'För att se den igen måste ägaren dela den med dig på nytt.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Radera $count anteckningar?',
      one: 'Radera 1 anteckning?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count anteckningar som delats med dig tas bort från dina anteckningar. För att se dem igen måste ägarna dela dem med dig på nytt.',
      one:
          'En anteckning som delats med dig tas bort från dina anteckningar. För att se den igen måste ägaren dela den med dig på nytt.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle =>
      'Radera den här anteckningen permanent?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Radera $count anteckningar permanent?',
      one: 'Radera 1 anteckning permanent?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Det här kan inte ångras. Personer du delat dem med förlorar också åtkomsten.',
      one:
          'Det här kan inte ångras. Personer du delat den med förlorar också åtkomsten.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Töm papperskorgen';

  @override
  String get trashNothing => 'Inget att radera';

  @override
  String get trashEmptyTitle => 'Tömma papperskorgen?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anteckningar raderas permanent. Det här kan inte ångras.',
      one: '1 anteckning raderas permanent. Det här kan inte ångras.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Papperskorgen tömd';

  @override
  String get listViewOptions => 'Visningsalternativ';

  @override
  String searchTag(String tag) {
    return 'Sök #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Inga träffar för ”$query”';
  }

  @override
  String get searchNoResultsHelp =>
      'Kontrollera stavningen eller prova andra ord.';

  @override
  String get archiveEmptyTitle => 'Inga arkiverade anteckningar';

  @override
  String get archiveEmptyHelp =>
      'Arkivera anteckningar du vill behålla men inte behöver se varje dag.';

  @override
  String get trashEmptyStateTitle => 'Papperskorgen är tom';

  @override
  String tagEmptyTitle(String tag) {
    return 'Inga anteckningar med taggen #$tag';
  }

  @override
  String get tagEmptyHelp =>
      'Nya anteckningar du skapar här får den här taggen.';

  @override
  String get notesLoading => 'Läser in anteckningar';

  @override
  String get notesEmptyTitle => 'Inga anteckningar än';

  @override
  String get notesEmptyHelp =>
      'Tryck på Ny anteckning för att skriva din första.';

  @override
  String get notesLoadFailedTitle => 'Kunde inte läsa in dina anteckningar';

  @override
  String get notesLoadFailedHelp => 'Kontrollera anslutningen och försök igen.';

  @override
  String get notesLoadPausedHelp =>
      'Dina anteckningar visas här när de har synkats.';

  @override
  String get noteNew => 'Ny anteckning';

  @override
  String get cardNotSynced => 'Inte synkad än';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bilder',
      one: '1 bild',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Delad av $name';
  }

  @override
  String get actionSharing => 'Delad';

  @override
  String get actionMoveToTrash => 'Flytta till papperskorgen';

  @override
  String get actionRemoveFromMine => 'Ta bort från mina anteckningar';

  @override
  String get readOnlyInTrash => 'I papperskorgen.';

  @override
  String get readOnlyViewOnly => 'Endast visning.';

  @override
  String get readOnlyOwnerEdits => 'Bara ägaren kan redigera den.';

  @override
  String readOnlySharedBy(String name) {
    return 'Delad av $name.';
  }

  @override
  String get noteArchived => 'Arkiverad';

  @override
  String get tagAdd => 'Lägg till tagg';

  @override
  String tagRemoveNamed(String tag) {
    return 'Ta bort $tag';
  }

  @override
  String get starterList => 'Lista';

  @override
  String get starterAttachment => 'Bild eller ljud';

  @override
  String get attachmentPictureDeleted => 'Bilden borttagen';

  @override
  String get attachmentVoiceDeleted => 'Röstanteckningen borttagen';

  @override
  String get attachmentAddLabel => 'Lägg till bild eller ljud';

  @override
  String get attachmentAdd => 'Lägg till';

  @override
  String get pullOffline =>
      'Du är offline. Dina ändringar sparas på den här telefonen.';

  @override
  String get pullSyncing => 'Synkar…';

  @override
  String get pullUpToDate => 'Uppdaterad';

  @override
  String get pullFailed =>
      'Kunde inte synka. Dina ändringar sparas på den här telefonen.';

  @override
  String get searchClear => 'Rensa sökning';

  @override
  String get lineText => 'Text';

  @override
  String get lineH1 => 'Rubrik 1';

  @override
  String get lineH2 => 'Rubrik 2';

  @override
  String get lineH3 => 'Rubrik 3';

  @override
  String get lineChecklist => 'Att göra-lista';

  @override
  String get lineBullet => 'Punktlista';

  @override
  String get lineNumbered => 'Numrerad lista';

  @override
  String get lineQuote => 'Citat';

  @override
  String get lineCode => 'Kodblock';

  @override
  String get editorLink => 'Länk';

  @override
  String get slashWordsChecklist =>
      'att göra todo uppgift checkbox lista att-göra-lista checklista';

  @override
  String get slashWordsH1 => 'h1 rubrik';

  @override
  String get slashWordsH2 => 'h2 underrubrik';

  @override
  String get slashWordsH3 => 'h3 underrubrik';

  @override
  String get slashWordsBullet => 'punktlista oordnad ul';

  @override
  String get slashWordsNumbered => 'numrerad lista ol';

  @override
  String get slashWordsQuote => 'citat blockcitat';

  @override
  String get slashWordsCode => 'kod kodblock snippet';

  @override
  String get slashWordsText => 'stycke text brödtext';

  @override
  String get slashWordsLink => 'url länk webbadress';

  @override
  String get slashWordsAttachment => 'bild foto fil röst inspelning bilaga';

  @override
  String get barFormatting => 'Formatering';

  @override
  String get barList => 'Lista';

  @override
  String get barSelected => 'Markerad text';

  @override
  String get barStyles => 'Textstilar';

  @override
  String get barColors => 'Markeringsfärger';

  @override
  String get barLineStyles => 'Radformat';

  @override
  String get toolOutdent => 'Minska indrag';

  @override
  String get toolIndent => 'Öka indrag';

  @override
  String get toolBold => 'Fet';

  @override
  String get toolItalic => 'Kursiv';

  @override
  String get toolUnderline => 'Understruken';

  @override
  String get toolStrikethrough => 'Genomstruken';

  @override
  String get toolInlineCode => 'Inbäddad kod';

  @override
  String get toolClearFormatting => 'Rensa formatering';

  @override
  String get toolHighlight => 'Markera';

  @override
  String get toolRemoveHighlight => 'Ta bort markering';

  @override
  String get toolRedo => 'Gör om';

  @override
  String get toolHideKeyboard => 'Dölj tangentbord';

  @override
  String get editorEmptyItem => 'Tom punkt';

  @override
  String get editorLinkCopied => 'Länken kopierad';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count markerade punkter',
      one: '1 markerad punkt',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Lägg till länk';

  @override
  String get linkEdit => 'Redigera länk';

  @override
  String get linkTextHint => 'Text';

  @override
  String get commonOpen => 'Öppna';

  @override
  String get commonEdit => 'Redigera';

  @override
  String get commonRemove => 'Ta bort';

  @override
  String get editorSlashHint => 'Skriv / för mer';

  @override
  String get editorPlaceholder => 'Börja skriva';

  @override
  String get editorEmbedPicture => 'Bild';

  @override
  String get editorEmbedVideo => 'Video';

  @override
  String get editorEmbedUnsupported => 'Innehåll som inte stöds';

  @override
  String get commonTryAgain => 'Försök igen';

  @override
  String get historyCurrent => 'Nuvarande version';

  @override
  String get historySavedOnPhone => 'Sparad på den här telefonen';

  @override
  String get historyNoChanges => 'Inga ändringar';

  @override
  String get historyEmptyTitle => 'Inga tidigare versioner än';

  @override
  String get historyFetchFailed =>
      'Kunde inte söka efter versioner från dina andra enheter.';

  @override
  String get historyOffline =>
      'Anslut till internet för att se versioner från dina andra enheter.';

  @override
  String diffAdded(int count) {
    return '$count tillagda';
  }

  @override
  String diffRemoved(int count) {
    return '$count borttagna';
  }

  @override
  String diffChanged(int count) {
    return '$count ändrade';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rader tillagda',
      one: '1 rad tillagd',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rader borttagna',
      one: '1 rad borttagen',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rader ändrade',
      one: '1 rad ändrad',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Visa $count oförändrade rader',
      one: 'Visa 1 oförändrad rad',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oförändrade rader',
      one: '1 oförändrad rad',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Tillagd:';

  @override
  String get diffRemovedMark => 'Borttagen:';

  @override
  String get diffChangedMark => 'Ändrad:';

  @override
  String get diffCheckedMark => 'Markerad:';

  @override
  String get diffUncheckedMark => 'Avmarkerad:';

  @override
  String get diffRemovedTitle => 'Borttagen rubrik:';

  @override
  String get diffAddedTitle => 'Tillagd rubrik:';

  @override
  String get revisionNotSavedLead => 'Inte sparad.';

  @override
  String get revisionNotSavedText =>
      'Den här ändringen sparades inte eftersom anteckningen ändrades på en annan enhet först. Återställ den, eller kopiera det du behöver.';

  @override
  String get revisionAlreadyMatches =>
      'Anteckningen matchar redan den här versionen';

  @override
  String get revisionRestoreFailed => 'Kunde inte återställa den här versionen';

  @override
  String get revisionRestoring => 'Återställer…';

  @override
  String get revisionBackToList => 'Tillbaka till versionslistan';

  @override
  String get revisionNewer => 'Nyare version';

  @override
  String get revisionOlder => 'Äldre version';

  @override
  String revisionPosition(int index, int count) {
    return '$index av $count';
  }

  @override
  String get revisionGone => 'Den här versionen är inte längre tillgänglig.';

  @override
  String get revisionSameAsNext => 'Samma text som versionen efter den här.';

  @override
  String get revisionSameAsCurrent => 'Samma text som den nuvarande versionen.';

  @override
  String get revisionEmpty => 'Den här versionen är tom.';

  @override
  String shareFailed(String name) {
    return 'Kunde inte dela med $name';
  }

  @override
  String shareAccessFor(String name) {
    return 'Åtkomst för $name';
  }

  @override
  String shareRevoked(String name) {
    return '$name har inte längre åtkomst';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'Kunde inte ta bort åtkomsten för $name';
  }

  @override
  String shareChangeFailed(String name) {
    return 'Kunde inte ändra åtkomsten för $name';
  }

  @override
  String get shareSubtitle =>
      'Personer du lägger till ser den här anteckningen i sin lista.';

  @override
  String get shareOffline =>
      'Anslut till internet för att dela den här anteckningen.';

  @override
  String get shareSearchHint => 'Lägg till personer med namn eller e-post';

  @override
  String get shareNoMatches =>
      'Ingen hittades. Bara personer med ett konto på den här servern kan läggas till.';

  @override
  String get shareRecent => 'Nyligen delad med';

  @override
  String get sharePeople => 'Personer';

  @override
  String shareAddPerson(String name) {
    return 'Lägg till $name';
  }

  @override
  String get shareWithAccess => 'Personer med åtkomst';

  @override
  String shareYou(String name) {
    return '$name (du)';
  }

  @override
  String get shareOwner => 'Ägare';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Ändra åtkomst för $name';
  }

  @override
  String get commonOffline => 'Offline';

  @override
  String commonDeleteItem(String name) {
    return 'Ta bort $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index av $count';
  }

  @override
  String get addToNote => 'Lägg till i anteckning';

  @override
  String get addAudioFormats => 'Anchor stöder MP3, WAV, M4A, OGG och AAC-ljud';

  @override
  String get addPhotoUnsupported =>
      'Kunde inte lägga till bilden. Prova JPEG eller PNG.';

  @override
  String get addMicDenied =>
      'Tillåt mikrofonåtkomst i Inställningar för att spela in';

  @override
  String get addTakePhoto => 'Ta bild';

  @override
  String get addChoosePhoto => 'Välj bild';

  @override
  String get addRecordAudio => 'Spela in ljud';

  @override
  String get addAudioFile => 'Ljudfil';

  @override
  String get recordingTitle => 'Spelar in';

  @override
  String get recordingHelp =>
      'Prata som vanligt. Inspelningen stannar på den här telefonen tills den laddats upp.';

  @override
  String get recordingReviewTitle => 'Din inspelning';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sekunder. Lyssna och behåll den eller spela in igen.',
      one: '1 sekund. Lyssna och behåll den eller spela in igen.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Inspelningen stoppad vid maximal längd. Lyssna och behåll den eller spela in igen.';

  @override
  String recordingElapsed(String time) {
    return 'Spelar in, $time';
  }

  @override
  String get recordingStop => 'Stoppa';

  @override
  String get recordingDiscard => 'Kasta';

  @override
  String get recordingAgain => 'Igen';

  @override
  String get voiceOffline =>
      'Den här röstanteckningen spelas upp när du är online igen';

  @override
  String get voiceNote => 'Röstanteckning';

  @override
  String get voiceLoadFailed => 'Kunde inte läsa in';

  @override
  String get attachmentUploading => 'Laddar upp…';

  @override
  String get attachmentUploadFailed => 'Kunde inte ladda upp';

  @override
  String voicePosition(String name) {
    return 'Position i $name';
  }

  @override
  String get pictureAllowPhotos =>
      'Tillåt åtkomst till Bilder i Inställningar för att spara bilder';

  @override
  String get pictureSaved => 'Sparad till Bilder';

  @override
  String get pictureSaveFailed => 'Kunde inte spara bilden';

  @override
  String get pictureOffline => 'Den här bilden visas när du är online igen';

  @override
  String get pictureLoadFailed => 'Kunde inte läsa in bilden';

  @override
  String get pictureSaveToPhotos => 'Spara till Bilder';

  @override
  String attachmentRetry(String name) {
    return 'Försök igen, $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, öppna';
  }

  @override
  String get groupPinned => 'Fästa';

  @override
  String get groupOthers => 'Övriga';

  @override
  String get groupArchived => 'Arkiverade';

  @override
  String get noteBackground => 'Bakgrund';

  @override
  String get notePattern => 'Mönster';

  @override
  String get noteColorDefault => 'Standard';

  @override
  String get patternDots => 'Prickar';

  @override
  String get patternGrid => 'Rutnät';

  @override
  String get patternLines => 'Linjer';

  @override
  String get patternWaves => 'Vågor';

  @override
  String get patternGroceries => 'Hushållsartiklar';

  @override
  String get patternMusic => 'Musik';

  @override
  String get patternTravel => 'Resor';

  @override
  String get patternCode => 'Kod';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewMasonry => 'Mosaik';

  @override
  String get viewGrid => 'Rutnät';

  @override
  String get viewList => 'Lista';

  @override
  String get viewSortBy => 'Sortera efter';

  @override
  String get viewDateEdited => 'Redigeringsdatum';

  @override
  String get viewDateCreated => 'Skapad datum';

  @override
  String get viewTitle => 'Rubrik';

  @override
  String get viewAtoZ => 'A till Ö';

  @override
  String get viewZtoA => 'Ö till A';

  @override
  String get viewNewestFirst => 'Nyaste först';

  @override
  String get viewOldestFirst => 'Äldsta först';

  @override
  String get noteUnsynced => 'Ändringar inte synkade än';

  @override
  String get noteOnThisPhone => 'På den här telefonen';

  @override
  String get noteGone => 'Den här anteckningen är inte längre tillgänglig';

  @override
  String get reminderRemoved => 'Påminnelsen borttagen';

  @override
  String get versionRestored => 'Versionen återställd';

  @override
  String get attachmentPictureAdded => 'Bilden tillagd';

  @override
  String get attachmentVoiceAdded => 'Röstanteckningen tillagd';

  @override
  String get attachmentPictureAddedOffline =>
      'Bilden tillagd. Den laddas upp när du är online igen.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Röstanteckningen tillagd. Den laddas upp när du är online igen.';

  @override
  String get attachmentPictureAddFailed => 'Kunde inte lägga till bilden';

  @override
  String get attachmentVoiceAddFailed =>
      'Kunde inte lägga till röstanteckningen';

  @override
  String get attachmentAudioAdded => 'Ljudfilen tillagd';

  @override
  String get attachmentAudioAddedOffline =>
      'Ljudfilen tillagd. Den laddas upp när du är online igen.';

  @override
  String get attachmentAudioAddFailed => 'Kunde inte lägga till ljudfilen';

  @override
  String get attachmentTooBig =>
      'Kan inte lägga till filer som är större än 50 MB.';

  @override
  String get attachmentAudioDeleted => 'Ljudfilen borttagen';

  @override
  String get audioFileOffline =>
      'Den här ljudfilen spelas upp när du är online igen';

  @override
  String get noteTitleHint => 'Rubrik';

  @override
  String get viewOrder => 'Ordning';

  @override
  String get editorDragHint => 'Dra för att ändra ordning';

  @override
  String get slashMenuLabel => 'Infoga';

  @override
  String get slashNoResults => 'Inga träffar';

  @override
  String get noteColor => 'Färg';

  @override
  String cardChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klara',
      one: '1 klar',
    );
    return '$_temp0';
  }

  @override
  String cardAllChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alla $count klara',
      one: 'Alla 1 klara',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetTitle => 'Ny anteckning';

  @override
  String shareTag(String name) {
    return 'Tagg $name';
  }

  @override
  String get shareSignIn => 'Logga in på Anchor för att spara det du delar.';

  @override
  String get shareOpenApp => 'Öppna Anchor';

  @override
  String get shareNothing => 'Det finns inget här som Anchor kan spara.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filer kunde inte läggas till.',
      one: '1 fil kunde inte läggas till.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filer kan inte läggas till. Anchor lägger till bilder och ljud.',
      one: '1 fil kan inte läggas till. Anchor lägger till bilder och ljud.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filer är större än 50 MB och kan därför inte läggas till.',
      one: '1 fil är större än 50 MB och kan därför inte läggas till.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Bara de första 20 filerna läggs till.';

  @override
  String shareRemoveItem(String name) {
    return 'Ta bort $name';
  }

  @override
  String get widgetNotesName => 'Anteckningar';

  @override
  String get widgetNotesDescription =>
      'Dina anteckningar som kort: alla, de fästa eller en tagg.';

  @override
  String get widgetNoteName => 'Anteckning';

  @override
  String get widgetNoteDescription =>
      'En anteckning på hemskärmen, med en att göra-lista du kan bocka av.';

  @override
  String get widgetCaptureName => 'Snabbregistrering';

  @override
  String get widgetCaptureDescription =>
      'Skriv en anteckning, starta en att göra-lista, ta en bild eller spela in en röstanteckning med ett tryck.';

  @override
  String get widgetRemindersName => 'Påminnelser';

  @override
  String get widgetRemindersDescription =>
      'Dina kommande påminnelser, var och en i anteckningens färg.';

  @override
  String get widgetCaptureNote => 'Anteckning';

  @override
  String get widgetCapturePhoto => 'Bild';

  @override
  String get widgetCaptureVoice => 'Röst';

  @override
  String widgetItemsLeft(int count) {
    return '$count kvar';
  }

  @override
  String widgetItemsChecked(int count) {
    return '$count markerade';
  }

  @override
  String widgetMore(int count) {
    return '$count till';
  }

  @override
  String get widgetSignedOut => 'Logga in för att se dina anteckningar';

  @override
  String get widgetEmpty => 'Inga anteckningar än';

  @override
  String get widgetEmptyHint => 'Tryck på + för att skriva din första.';

  @override
  String get widgetNoteGone => 'Den här anteckningen är inte tillgänglig';

  @override
  String get widgetPickAnotherIos =>
      'Håll kvar för att välja en annan anteckning.';

  @override
  String get widgetPickAnother => 'Tryck för att välja en annan anteckning.';

  @override
  String get widgetViewOnly => 'Endast visning';

  @override
  String get widgetNoReminders => 'Inga påminnelser på gång';

  @override
  String get widgetAddItem => 'Lägg till en punkt';

  @override
  String get widgetShow => 'Visa';

  @override
  String get widgetShowAll => 'Alla anteckningar';

  @override
  String get widgetShowPinned => 'Fästa anteckningar';

  @override
  String get widgetShowTag => 'Anteckningar med en tagg';

  @override
  String get widgetTag => 'Tagg';

  @override
  String get widgetChooseNotes => 'Välj vad widgeten visar';

  @override
  String get widgetChooseNote => 'Välj en anteckning';

  @override
  String get widgetTickItem => 'Bocka av en punkt';

  @override
  String get widgetNewChecklist => 'Ny att göra-lista';

  @override
  String get widgetRecordVoiceNote => 'Spela in en röstanteckning';

  @override
  String get widgetSetupNoteHint => 'Den visas på din hemskärm.';

  @override
  String get widgetSetupNotesTitle => 'Anteckningswidget';

  @override
  String get widgetShowAllHint => 'I samma ordning som din lista';

  @override
  String get widgetShowPinnedHint => 'Bara anteckningarna du fäst';

  @override
  String get widgetShowTagHint => 'Bara anteckningarna med den taggen';

  @override
  String get widgetNoTags => 'Du har inga taggar än.';

  @override
  String get widgetNotLoaded => 'Dina anteckningar visas här';

  @override
  String get widgetNoPinned => 'Inga fästa anteckningar';

  @override
  String get widgetNoPinnedHint => 'Fäst en anteckning för att se den här.';

  @override
  String get widgetNoTagged => 'Inga anteckningar med den här taggen';

  @override
  String get widgetChecked => 'Markerad';

  @override
  String get widgetNotChecked => 'Inte markerad';

  @override
  String get nativeCameraUse =>
      'Anchor använder kameran för att ta bilder till dina anteckningar och din profilbild.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor använder mikrofonen för att spela in röstanteckningar.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor använder ditt bildbibliotek för att lägga till bilder i anteckningar och för att välja din profilbild.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor sparar bilder från dina anteckningar i ditt bildbibliotek.';

  @override
  String get nativeMusicUse =>
      'Anchor använder ditt musikbibliotek för att lägga till ljudfiler i anteckningar.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor ansluter till din server när den finns i ditt lokala nätverk.';

  @override
  String get settingsLanguage => 'Språk';

  @override
  String get languageName => 'Svenska';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
