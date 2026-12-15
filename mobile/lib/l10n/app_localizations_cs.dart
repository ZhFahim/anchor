// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get appName => 'Anchor Notes';

  @override
  String get commonBack => 'Zpět';

  @override
  String get commonCancel => 'Zrušit';

  @override
  String get commonClose => 'Zavřít';

  @override
  String get commonDone => 'Hotovo';

  @override
  String get commonMenu => 'Nabídka';

  @override
  String get commonCloseMenu => 'Zavřít nabídku';

  @override
  String get commonShowPassword => 'Zobrazit heslo';

  @override
  String get commonHidePassword => 'Skrýt heslo';

  @override
  String get commonSelectedNotes => 'Vybrané poznámky';

  @override
  String get commonPlay => 'Přehrát';

  @override
  String get commonPause => 'Pozastavit';

  @override
  String commonPlayItem(String name) {
    return 'Přehrát $name';
  }

  @override
  String commonPauseItem(String name) {
    return 'Pozastavit $name';
  }

  @override
  String commonSwitchOn(String label) {
    return '$label, zapnuto';
  }

  @override
  String commonSwitchOff(String label) {
    return '$label, vypnuto';
  }

  @override
  String get formOffline =>
      'Jsi offline. Pro pokračování se připoj k internetu.';

  @override
  String get linkInvalid => 'Neplatný odkaz';

  @override
  String get linkCantOpen => 'Odkaz se nepodařilo otevřít';

  @override
  String get densityDefault => 'Výchozí';

  @override
  String get densityCompact => 'Kompaktní';

  @override
  String get noteFontSans => 'Bezpatkové';

  @override
  String get noteFontSerif => 'Patkové';

  @override
  String get noteFontMono => 'Neproporcionální';

  @override
  String get textSizeSmall => 'Malá';

  @override
  String get textSizeDefault => 'Výchozí';

  @override
  String get textSizeLarge => 'Velká';

  @override
  String get errorOffline => 'Bez připojení k internetu.';

  @override
  String get errorTimeout => 'Server odpovídal příliš dlouho.';

  @override
  String get errorCertificate => 'Certifikát serveru není důvěryhodný.';

  @override
  String get errorCancelled => 'Požadavek byl zrušen.';

  @override
  String get errorSignInAgain => 'Pro pokračování se znovu přihlas.';

  @override
  String get errorForbidden => 'Na to nemáš oprávnění.';

  @override
  String get errorNotFound => 'Položka nebyla nalezena.';

  @override
  String get errorIncompatible =>
      'Tato aplikace a tvůj server nejsou kompatibilní. Pro pokračování je aktualizuj.';

  @override
  String get errorCheckInput => 'Zkontroluj zadané údaje.';

  @override
  String get errorGeneric => 'Něco selhalo. Zkus to znovu.';

  @override
  String get errorServer => 'Na serveru došlo k chybě. Zkus to znovu později.';

  @override
  String get commonSave => 'Uložit';

  @override
  String get commonSaving => 'Ukládání…';

  @override
  String get commonUndo => 'Vrátit zpět';

  @override
  String get fieldName => 'Jméno';

  @override
  String get fieldNameHint => 'Tvoje jméno';

  @override
  String get fieldEmail => 'E-mail';

  @override
  String get fieldEmailHint => 'ty@example.com';

  @override
  String get fieldPassword => 'Heslo';

  @override
  String get fieldCurrentPassword => 'Aktuální heslo';

  @override
  String get fieldNewPassword => 'Nové heslo';

  @override
  String passwordHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Minimálně $count znaků.',
      many: 'Minimálně $count znaku.',
      few: 'Minimálně $count znaky.',
      one: 'Minimálně 1 znak.',
    );
    return '$_temp0';
  }

  @override
  String get authEnterName => 'Zadej své jméno.';

  @override
  String get authEnterEmail => 'Zadej svou e-mailovou adresu.';

  @override
  String get authEnterValidEmail => 'Zadej platnou e-mailovou adresu.';

  @override
  String get authEnterPassword => 'Zadej své heslo.';

  @override
  String get authEnterCurrentPassword => 'Zadej své aktuální heslo.';

  @override
  String authPasswordTooShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Použij alespoň $count znaků.',
      many: 'Použij alespoň $count znaku.',
      few: 'Použij alespoň $count znaky.',
      one: 'Použij alespoň 1 znak.',
    );
    return '$_temp0';
  }

  @override
  String get authIncorrectCredentials => 'Nesprávný e-mail nebo heslo.';

  @override
  String get authPasswordless =>
      'Tento účet nepoužívá heslo. Místo toho se přihlaš pomocí svého poskytovatele identity.';

  @override
  String get authPendingApproval => 'Tvůj účet čeká na schválení správcem.';

  @override
  String authPasswordSignInOff(String provider) {
    return 'Přihlašování pomocí e-mailu a hesla je vypnuté. Přihlaš se pomocí $provider.';
  }

  @override
  String authPasswordSignUpOff(String provider) {
    return 'Registrace pomocí e-mailu a hesla je vypnutá. Zaregistruj se pomocí $provider.';
  }

  @override
  String get authPasswordSignInOffHere =>
      'Přihlašování pomocí e-mailu a hesla je na tomto serveru vypnuté.';

  @override
  String get authPasswordSignUpOffHere =>
      'Registrace pomocí e-mailu a hesla je na tomto serveru vypnutá.';

  @override
  String get authRegistrationClosed => 'Tento server nepřijímá nové účty.';

  @override
  String get authEmailTaken => 'Účet s tímto e-mailem už existuje.';

  @override
  String get authLastAdmin =>
      'Jsi jediný správce na tomto serveru. Nejdřív udělej správcem někoho jiného.';

  @override
  String get authWrongCurrentPassword => 'Aktuální heslo je nesprávné.';

  @override
  String get authSamePassword => 'Nové heslo musí být jiné než aktuální.';

  @override
  String get authUnreachable =>
      'Nepodařilo se připojit k serveru. Zkontroluj připojení a zkus to znovu.';

  @override
  String get authProviderNotSetUp =>
      'Přihlašování přes poskytovatele identity není na tomto serveru nastavené.';

  @override
  String get authProviderFailed =>
      'Nepodařilo se přihlásit pomocí poskytovatele identity. Zkus to znovu.';

  @override
  String authProviderFailedWith(String detail) {
    return 'Nepodařilo se přihlásit pomocí poskytovatele identity: $detail';
  }

  @override
  String get authSignIn => 'Přihlásit se';

  @override
  String get authSigningIn => 'Přihlašování…';

  @override
  String authContinueWith(String provider) {
    return 'Pokračovat pomocí $provider';
  }

  @override
  String authOpeningProvider(String provider) {
    return 'Otevírání $provider…';
  }

  @override
  String get authWelcomeBack => 'Vítej zpět';

  @override
  String get authSignInToAnchor => 'Přihlaš se a pokračuj do aplikace Anchor.';

  @override
  String authSignInTo(String server) {
    return 'Přihlaš se k serveru $server';
  }

  @override
  String get authOfflineSignIn =>
      'Jsi offline. Pro přihlášení se připoj k internetu.';

  @override
  String get authNewToAnchor => 'Nemáš ještě účet?';

  @override
  String get authCreateAnAccount => 'Vytvořit účet';

  @override
  String get authOr => 'nebo';

  @override
  String get authCreateAccount => 'Vytvořit účet';

  @override
  String get authCreatingAccount => 'Vytváření účtu…';

  @override
  String get authCreateYourAccount => 'Vytvoř si účet';

  @override
  String get authApprovalNeeded =>
      'Než se budeš moct přihlásit, musí tvůj účet schválit správce.';

  @override
  String get authRegisterSubtitle => 'Začni si zaznamenávat své myšlenky.';

  @override
  String get authAlreadyHaveAccount => 'Už máš účet?';

  @override
  String authWelcomeName(String name) {
    return 'Vítej v aplikaci Anchor, $name';
  }

  @override
  String get authWaitingTitle => 'Čekání na schválení';

  @override
  String get authWaitingMessage =>
      'Než se budeš moct přihlásit, musí tvůj účet schválit správce.';

  @override
  String get authBackToSignIn => 'Zpět k přihlášení';

  @override
  String get authTwoFactorTitle => 'Zkontroluj aplikaci pro ověřování';

  @override
  String authTwoFactorSubtitle(String email) {
    return 'Zadej 6místný kód pro účet $email.';
  }

  @override
  String get authTwoFactorSubtitleNoEmail =>
      'Zadej 6místný kód z aplikace pro ověřování.';

  @override
  String get authTwoFactorCodeLabel => 'Kód z aplikace pro ověřování';

  @override
  String get authVerify => 'Ověřit';

  @override
  String get authVerifying => 'Ověřování…';

  @override
  String get authUseRecoveryCode => 'Místo toho použít záložní kód';

  @override
  String get authUseAuthenticatorCode =>
      'Místo toho použít kód z aplikace pro ověřování';

  @override
  String get authRecoveryTitle => 'Použít záložní kód';

  @override
  String get authRecoverySubtitle =>
      'Zadej jeden z kódů, které sis uložil při zapnutí dvoufázového ověření. Každý funguje jen jednou.';

  @override
  String get fieldRecoveryCode => 'Záložní kód';

  @override
  String get authRecoveryCodeHint => 'xxxxx-xxxxx';

  @override
  String get authEnterCode => 'Zadej 6místný kód.';

  @override
  String get authEnterRecoveryCode => 'Zadej záložní kód.';

  @override
  String get authCodeIncorrect =>
      'Kód nefungoval. Zkontroluj ho a zkus to znovu.';

  @override
  String get authRecoveryCodeIncorrect =>
      'Záložní kód nefungoval. Zkontroluj ho a zkus to znovu.';

  @override
  String get authTwoFactorUnavailable =>
      'Dvoufázové ověření máš zapnuté, ale server teď nemůže ověřovat kódy. Kontaktuj správce.';

  @override
  String get twoFactorRequiredByAdmin =>
      'Správce vyžaduje dvoufázové ověření, takže musí zůstat zapnuté.';

  @override
  String get twoFactorSetupEnded => 'Nastavení bylo ukončeno. Začni znovu.';

  @override
  String get authCodeExpired =>
      'Přihlášení trvalo příliš dlouho. Přihlas se znovu.';

  @override
  String authCodeLocked(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Příliš mnoho chybných kódů. Zkus to znovu za $minutes minut.',
      many: 'Příliš mnoho chybných kódů. Zkus to znovu za $minutes minuty.',
      few: 'Příliš mnoho chybných kódů. Zkus to znovu za $minutes minuty.',
      one: 'Příliš mnoho chybných kódů. Zkus to znovu za 1 minutu.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeOffline =>
      'Jsi offline. Pro ověření kódu se připoj k internetu.';

  @override
  String get twoFactorTitle => 'Dvoufázové ověření';

  @override
  String get twoFactorHelp =>
      'Při každém přihlášení heslem zadáš kód z aplikace pro ověřování.';

  @override
  String get twoFactorApp => 'Aplikace pro ověřování';

  @override
  String get twoFactorOn => 'Zapnuto';

  @override
  String get twoFactorOff => 'Vypnuto';

  @override
  String twoFactorAppDetails(String turnedOn, String lastUsed) {
    return 'Zapnuto $turnedOn. $lastUsed.';
  }

  @override
  String get twoFactorNeverUsed => 'Zatím nepoužito';

  @override
  String get twoFactorLastUsedToday => 'Naposledy použito dnes';

  @override
  String get twoFactorLastUsedYesterday => 'Naposledy použito včera';

  @override
  String twoFactorLastUsedOn(String date) {
    return 'Naposledy použito $date';
  }

  @override
  String get twoFactorRecoveryCodes => 'Záložní kódy';

  @override
  String get twoFactorRecoveryCodesHelp =>
      'Použij jeden, pokud ztratíš přístup k aplikaci pro ověřování.';

  @override
  String twoFactorRecoveryCodesLeft(int count, int total) {
    return 'Zbývá $count z $total';
  }

  @override
  String get twoFactorRequiredNotice =>
      'Správce vyžaduje dvoufázové ověření. Pro další přihlašování ho zapni.';

  @override
  String get twoFactorSetUp => 'Nastavit';

  @override
  String get twoFactorReplace => 'Nahradit aplikaci pro ověřování';

  @override
  String get twoFactorNewCodes => 'Získat nové záložní kódy';

  @override
  String get twoFactorTurnOff => 'Vypnout dvoufázové ověření';

  @override
  String get twoFactorLoadFailed =>
      'Nastavení dvoufázového ověření se nepodařilo načíst.';

  @override
  String get twoFactorOffline =>
      'Jsi offline. Pro změnu dvoufázového ověření se připoj k internetu.';

  @override
  String get twoFactorUnavailable =>
      'Dvoufázové ověření není na tomto serveru dostupné.';

  @override
  String get twoFactorTurnOnTitle => 'Zapnout dvoufázové ověření';

  @override
  String get twoFactorPasswordHint => 'Pro pokračování zadej své heslo.';

  @override
  String get twoFactorReplaceTitle => 'Nahradit aplikaci pro ověřování';

  @override
  String get twoFactorReplaceHint =>
      'Zadej své heslo a kód z aktuální aplikace. Jakmile zapneš novou, stará přestane fungovat.';

  @override
  String get twoFactorTurnOffTitle => 'Vypnout dvoufázové ověření';

  @override
  String get twoFactorTurnOffText =>
      'Budeš se přihlašovat jen heslem. Záložní kódy přestanou fungovat.';

  @override
  String get twoFactorNewCodesTitle => 'Nové záložní kódy';

  @override
  String get twoFactorNewCodesText =>
      'Staré kódy přestanou fungovat, jakmile získáš nové.';

  @override
  String get twoFactorContinue => 'Pokračovat';

  @override
  String get twoFactorChecking => 'Kontrola…';

  @override
  String get twoFactorTurningOff => 'Vypínání…';

  @override
  String get twoFactorGettingCodes => 'Získávání kódů…';

  @override
  String get twoFactorTurnedOff => 'Dvoufázové ověření vypnuto';

  @override
  String get twoFactorSetupTitle => 'Nastavit aplikaci pro ověřování';

  @override
  String get twoFactorSetupText =>
      'Aplikace pro ověřování bude každých 30 sekund zobrazovat nový kód.';

  @override
  String get twoFactorEnrollText =>
      'Pro další používání aplikace Anchor správce vyžaduje dvoufázové ověření. Nastavení zabere asi minutu.';

  @override
  String get twoFactorSetupLoadFailed => 'Nastavení se nepodařilo spustit.';

  @override
  String get twoFactorAddToApp => 'Přidej Anchor do aplikace pro ověřování';

  @override
  String get twoFactorOpenApp => 'Otevřít aplikaci pro ověřování';

  @override
  String get twoFactorNoApp =>
      'Neotevřela se žádná aplikace pro ověřování. Zadej klíč do své aplikace ručně.';

  @override
  String get twoFactorOrEnterKey => 'Nebo zadej do aplikace tento klíč';

  @override
  String get twoFactorCopyKey => 'Kopírovat klíč';

  @override
  String get twoFactorKeyCopied => 'Klíč zkopírován';

  @override
  String get twoFactorEnterCode => 'Pak zadej 6místný kód z aplikace';

  @override
  String get twoFactorSignsOutOthers =>
      'Zapnutím se odhlásíš ze všech ostatních zařízení.';

  @override
  String get twoFactorTurnOn => 'Zapnout';

  @override
  String get twoFactorTurningOn => 'Zapínání…';

  @override
  String get twoFactorCodesTitle => 'Ulož si záložní kódy';

  @override
  String get twoFactorCodesIntro =>
      'Když ztratíš telefon, každý z těchto kódů ti umožní jedno přihlášení.';

  @override
  String get twoFactorCodesReplaced =>
      'Tyto kódy nahrazují původní. Každý ti umožní jedno přihlášení.';

  @override
  String get twoFactorCodesShownOnce => 'Už je znovu neukážeme.';

  @override
  String get twoFactorCodesCopied => 'Kódy zkopírovány';

  @override
  String get twoFactorCodesShare => 'Sdílet';

  @override
  String get twoFactorCodesSaved => 'Mám tyto kódy bezpečně uložené';

  @override
  String get twoFactorCodesFileTitle => 'Záložní kódy pro aplikaci Anchor';

  @override
  String get twoFactorCodesFileHint =>
      'Každý kód funguje jen jednou. Ulož je na bezpečné místo.';

  @override
  String get authProviderEmailUnverified =>
      'Poskytovatel identity neověřil tuto e-mailovou adresu, takže se přes něj nemůžeš přihlásit k účtu, který ji používá. Ověř ji u něj, nebo se přihlas e-mailem a heslem.';

  @override
  String get authProviderEmailLinkedElsewhere =>
      'Tento e-mail je už u tvého poskytovatele identity propojený s jiným účtem.';

  @override
  String get deleteAccountTitle => 'Smazat účet';

  @override
  String get deleteAccountWarning => 'Nelze vrátit zpět.';

  @override
  String get deleteAccountMessage =>
      'Z tohoto serveru se trvale smaže tvůj účet i s poznámkami, štítky, přílohami a připomínkami. Tvé sdílené poznámky už nebudou dostupné ostatním.';

  @override
  String get deleteAccountExport =>
      'Pokud chceš zachovat kopii poznámek, nejdřív je exportuj v Nastavení na webu.';

  @override
  String get deleteAccountPasswordHelp => 'Pro potvrzení zadej heslo.';

  @override
  String get deleteAccountConfirm => 'Smazat účet';

  @override
  String get deleteAccountDeleting => 'Mazání…';

  @override
  String get deleteAccountDone => 'Účet smazán';

  @override
  String get deleteAccountOffline =>
      'Jsi offline. Pro smazání účtu se připoj k internetu.';

  @override
  String get deleteAccountDialogTitle => 'Smazat účet?';

  @override
  String get deleteAccountDialogMessage =>
      'Z tohoto serveru se trvale smaže tvůj účet i s poznámkami.';

  @override
  String get passwordTitle => 'Heslo';

  @override
  String get passwordChange => 'Změnit heslo';

  @override
  String get passwordChanging => 'Měním…';

  @override
  String get passwordChanged => 'Heslo změněno';

  @override
  String get passwordOffline =>
      'Jsi offline. Pro změnu hesla se připoj k internetu.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSaved => 'Profil uložen';

  @override
  String get profileOffline =>
      'Jsi offline. Pro změnu profilu se připoj k internetu.';

  @override
  String get profilePhoto => 'Profilová fotka';

  @override
  String get profilePhotoVisible => 'Vidí ji lidé, se kterými sdílíš poznámky.';

  @override
  String get profileTakePhoto => 'Pořídit fotku';

  @override
  String get profileChoosePhoto => 'Vybrat fotku';

  @override
  String get profileRemovePhoto => 'Odebrat fotku';

  @override
  String get profilePhotoUpdated => 'Fotka aktualizována';

  @override
  String get profilePhotoUpdateFailed => 'Fotku se nepodařilo aktualizovat';

  @override
  String get profilePhotoRemoved => 'Fotka odebrána';

  @override
  String get profilePhotoRemoveFailed => 'Fotku se nepodařilo odebrat';

  @override
  String get profileEmailAdminOnly => 'E-mail může změnit jen správce.';

  @override
  String get profileChangePhoto => 'Změnit profilovou fotku';

  @override
  String get commonContinue => 'Pokračovat';

  @override
  String commonExpandedItem(String label) {
    return '$label, rozbaleno';
  }

  @override
  String commonCollapsedItem(String label) {
    return '$label, sbaleno';
  }

  @override
  String get serverTitle => 'Server';

  @override
  String get serverWelcome => 'Vítej v aplikaci Anchor';

  @override
  String get serverSubtitle => 'Začni zadáním adresy serveru.';

  @override
  String get serverAddress => 'Adresa serveru';

  @override
  String get serverAddressHint => 'notes.example.com';

  @override
  String get serverConnecting => 'Připojování…';

  @override
  String get serverAdvanced => 'Pokročilé';

  @override
  String get serverSelfSigned => 'Povolit certifikáty podepsané svým držitelem';

  @override
  String get serverSelfSignedWarning =>
      'Používej jen se serverem, který spravuješ. Anchor nemůže ověřit jeho identitu.';

  @override
  String get serverCustomHeaders => 'Vlastní hlavičky';

  @override
  String get serverCustomHeadersHint =>
      'Posílají se s každým požadavkem. Pro proxy před tvým serverem, například Cloudflare Access.';

  @override
  String get serverAddHeader => 'Přidat hlavičku';

  @override
  String get serverRemoveHeader => 'Odebrat hlavičku';

  @override
  String serverRemoveNamedHeader(String name) {
    return 'Odebrat $name';
  }

  @override
  String get serverHeaderRemoved => 'Hlavička odebrána';

  @override
  String get serverHeaderNameLabel => 'Název hlavičky';

  @override
  String get serverHeaderValueLabel => 'Hodnota hlavičky';

  @override
  String get serverShowHeaderValue => 'Zobrazit hodnotu';

  @override
  String get serverHideHeaderValue => 'Skrýt hodnotu';

  @override
  String get serverHeaderNameHint => 'Název';

  @override
  String get serverHeaderValueHint => 'Hodnota';

  @override
  String serverHeaderLimit(int max) {
    return 'Nejvýše $max hlaviček.';
  }

  @override
  String get serverHeaderMissingName => 'Zadej název hlavičky.';

  @override
  String get serverHeaderInvalidName => 'Zadej platný název hlavičky.';

  @override
  String get serverHeaderInvalidValue => 'Zadej platnou hodnotu hlavičky.';

  @override
  String get serverHeaderReserved => 'Tuto hlavičku nastavuje sám Anchor.';

  @override
  String get serverHeaderDuplicate => 'Tato hlavička už je přidaná.';

  @override
  String get serverSelfHosted => 'Anchor vyžaduje server s vlastním hostingem.';

  @override
  String get serverEnterAddress => 'Zadej adresu serveru.';

  @override
  String get serverEnterValidAddress => 'Zadej platnou adresu serveru.';

  @override
  String get serverConnectFailed =>
      'Nepodařilo se připojit k serveru. Zkus to znovu.';

  @override
  String serverNotAnchor(String host) {
    return '$host není server Anchor. Zkontroluj adresu.';
  }

  @override
  String serverUntrusted(String host) {
    return 'Certifikát pro $host se nepodařilo ověřit. Pokud je podepsaný svým držitelem, zapni v části „Pokročilé“ volbu „Povolit certifikáty podepsané svým držitelem“.';
  }

  @override
  String serverUnreachableNoScheme(String host) {
    return 'Server $host je nedostupný. Zkontroluj adresu nebo přidej http://, pokud nepoužívá https://.';
  }

  @override
  String serverUnreachable(String host) {
    return 'Server $host je nedostupný. Zkontroluj adresu a připojení.';
  }

  @override
  String get serverConnectAnyway => 'Přesto se připojit';

  @override
  String serverLinkLabel(String host) {
    return 'Server $host. Změnit server';
  }

  @override
  String get commonMore => 'Více';

  @override
  String get commonCopy => 'Kopírovat';

  @override
  String get commonSelect => 'Vybrat';

  @override
  String get commonSelectAll => 'Vybrat vše';

  @override
  String get commonDeselectAll => 'Odznačit vše';

  @override
  String get commonStopSelecting => 'Ukončit výběr';

  @override
  String commonSelectedCount(int count) {
    return 'Vybráno: $count';
  }

  @override
  String get settingsTitle => 'Nastavení';

  @override
  String settingsProfileCard(String name, String email) {
    return '$name, $email. Profil';
  }

  @override
  String get settingsAppearance => 'Vzhled';

  @override
  String get settingsDensity => 'Hustota';

  @override
  String get settingsDensityHelp =>
      'Kompaktní režim zobrazí na obrazovce více poznámek.';

  @override
  String get settingsTheme => 'Motiv';

  @override
  String get themeLight => 'Světlý';

  @override
  String get themeDark => 'Tmavý';

  @override
  String get themeAutomatic => 'Automaticky';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsFont => 'Písmo';

  @override
  String get settingsTextSize => 'Velikost textu';

  @override
  String get settingsMoveChecked => 'Přesunout zaškrtnuté položky dolů';

  @override
  String get settingsMoveCheckedHelp =>
      'Zaškrtnuté položky se přesunou pod nezaškrtnuté.';

  @override
  String get settingsPreviewTitle => 'Víkend v Lisabonu';

  @override
  String get settingsPreviewText =>
      'Sbal se nalehko. Kopce jsou strmé a po deváté bývají tramvaje plné.';

  @override
  String get settingsAccount => 'Účet';

  @override
  String get settingsPassword => 'Heslo';

  @override
  String settingsPasswordManaged(String provider) {
    return 'Tvoje heslo spravuje $provider.';
  }

  @override
  String get settingsPasswordManagedElsewhere =>
      'Heslo spravuje služba, přes kterou se přihlašuješ.';

  @override
  String get settingsSignOut => 'Odhlásit se';

  @override
  String get settingsDeleteAccount => 'Smazat účet';

  @override
  String get settingsSigningOut => 'Odhlašování…';

  @override
  String get settingsSignOutTitle => 'Odhlásit se?';

  @override
  String settingsSignOutMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count změn ještě nebylo synchronizováno. Zůstanou v telefonu a synchronizují se po opětovném přihlášení.',
      many:
          '$count změny ještě nebylo synchronizováno. Zůstanou v telefonu a synchronizují se po opětovném přihlášení.',
      few:
          '$count změny ještě nebyly synchronizovány. Zůstanou v telefonu a synchronizují se po opětovném přihlášení.',
      one:
          '1 změna ještě nebyla synchronizována. Zůstane v telefonu a synchronizuje se po opětovném přihlášení.',
      zero:
          'Poznámky zůstanou v telefonu a po opětovném přihlášení se zase synchronizují.',
    );
    return '$_temp0';
  }

  @override
  String get settingsHelp => 'Nápověda';

  @override
  String get settingsLogs => 'Logy';

  @override
  String get settingsLogsHelp => 'Podrobnosti o aktivitě pro řešení problémů';

  @override
  String get settingsSupport => 'Podpořit Anchor';

  @override
  String get settingsSupportHelp => 'Kup vývojáři kávu';

  @override
  String get settingsOffline => 'Offline. Změny se ukládají v tomto telefonu.';

  @override
  String settingsSyncPaused(String reason) {
    return 'Synchronizace pozastavena. $reason';
  }

  @override
  String settingsCantReach(String host) {
    return 'Server $host není dostupný';
  }

  @override
  String settingsConnectedTo(String host) {
    return 'Připojeno k $host';
  }

  @override
  String settingsConnectedToVersion(String host, String version) {
    return 'Připojeno k $host · Verze serveru $version';
  }

  @override
  String settingsAppVersion(String version) {
    return 'Anchor $version';
  }

  @override
  String get settingsAppNameShort => 'Anchor';

  @override
  String get settingsTagline => 'Tvoje myšlenky v bezpečí.';

  @override
  String get logsTitle => 'Logy';

  @override
  String get logsMenuHelp =>
      'Kopírovat vše a Uložit do souboru zahrnují i dřívější relace.';

  @override
  String get logsCopyAll => 'Kopírovat vše';

  @override
  String get logsSaveToFile => 'Uložit do souboru';

  @override
  String get logsClear => 'Vymazat logy';

  @override
  String get logsCopiedAll => 'Logy zkopírovány včetně dřívějších relací';

  @override
  String get logsCopiedNewest =>
      'Nejnovější logy zkopírovány. Všechny získáš volbou Uložit do souboru.';

  @override
  String get logsClearTitle => 'Vymazat logy?';

  @override
  String get logsClearMessage =>
      'Všechny logy v tomto telefonu budou smazány. Akci nelze vrátit zpět.';

  @override
  String get logsCleared => 'Logy vymazány';

  @override
  String get logsSaveDialog => 'Uložit logy';

  @override
  String logsSaved(String name) {
    return 'Uloženo: $name';
  }

  @override
  String get logsSaveFailed => 'Logy se nepodařilo uložit';

  @override
  String logsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count logů zkopírováno',
      many: '$count logu zkopírováno',
      few: '$count logy zkopírovány',
      one: '1 log zkopírován',
    );
    return '$_temp0';
  }

  @override
  String get logsSelectTitle => 'Vybrat logy';

  @override
  String get logsSearch => 'Hledat v logech';

  @override
  String get logsSelected => 'Vybrané logy';

  @override
  String get logsLevel => 'Úroveň logu';

  @override
  String get logsAll => 'Vše';

  @override
  String get logsErrors => 'Chyby';

  @override
  String get logsWarnings => 'Varování';

  @override
  String get logsInfo => 'Info';

  @override
  String get logsDebug => 'Ladění';

  @override
  String get logsSessionNote =>
      'Zobrazuje se jen tato relace. Kopírovat vše a Uložit do souboru zahrnují i dřívější relace.';

  @override
  String get logsNoMatches => 'Žádné odpovídající logy';

  @override
  String get logsNoMatchesHelp => 'Zkus jiné slovo nebo zobraz všechny úrovně.';

  @override
  String get logsEmpty => 'Zatím žádné logy';

  @override
  String get logsEmptyHelp => 'Zde se zobrazí aktivita z této relace.';

  @override
  String get logLevelError => 'Chyba';

  @override
  String get logLevelWarning => 'Varování';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelDebug => 'Ladění';

  @override
  String get commonToday => 'Dnes';

  @override
  String get commonTomorrow => 'Zítra';

  @override
  String get commonNotNow => 'Teď ne';

  @override
  String get commonLater => 'Později';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpenSettings => 'Otevřít nastavení';

  @override
  String get reminderTitle => 'Připomínka';

  @override
  String get reminderSheetSubtitle => 'Na tomto telefonu ti přijde oznámení.';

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
    return 'Připomínka: $when';
  }

  @override
  String reminderSpokenLate(String when) {
    return 'Připomínka po termínu: $when';
  }

  @override
  String get reminderLaterToday => 'Dnes později';

  @override
  String get reminderNextWeek => 'Příští týden';

  @override
  String get reminderNone => 'Bez připomínky';

  @override
  String get reminderPickTime => 'Vyber datum a čas';

  @override
  String get reminderTimePassed => 'Tento čas už uplynul';

  @override
  String reminderInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count minut',
      many: 'Za $count minuty',
      few: 'Za $count minuty',
      one: 'Za 1 minutu',
    );
    return '$_temp0';
  }

  @override
  String reminderInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count hodin',
      many: 'Za $count hodiny',
      few: 'Za $count hodiny',
      one: 'Za 1 hodinu',
    );
    return '$_temp0';
  }

  @override
  String reminderInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Za $count dní',
      many: 'Za $count dne',
      few: 'Za $count dny',
      one: 'Za 1 den',
    );
    return '$_temp0';
  }

  @override
  String get reminderRepeatsDaily => 'Opakuje se každý den';

  @override
  String reminderRepeatsWeekly(String weekday) {
    return 'Opakuje se každý týden ($weekday)';
  }

  @override
  String reminderRepeatsMonthly(int day) {
    return 'Opakuje se měsíčně $day. den v měsíci';
  }

  @override
  String reminderRepeatsMonthlyEnd(int day) {
    return 'Opakuje se měsíčně $day. den nebo poslední den měsíce';
  }

  @override
  String reminderRepeatsYearly(String date) {
    return 'Opakuje se každý rok $date';
  }

  @override
  String get repeatOnce => 'Jednou';

  @override
  String get repeatDaily => 'Denně';

  @override
  String get repeatWeekly => 'Týdně';

  @override
  String get repeatMonthly => 'Měsíčně';

  @override
  String get repeatYearly => 'Ročně';

  @override
  String get reminderWhen => 'Kdy';

  @override
  String get reminderPickDate => 'Vyber datum';

  @override
  String get reminderDate => 'Datum';

  @override
  String get reminderTime => 'Čas';

  @override
  String get reminderRepeat => 'Opakovat';

  @override
  String get reminderRemove => 'Odebrat';

  @override
  String get reminderSetFailed => 'Připomínku se nepodařilo nastavit';

  @override
  String get reminderNotifyTitle => 'Povolit oznámení?';

  @override
  String get reminderNotifyMessage =>
      'Anchor potřebuje oprávnění k zasílání oznámení, aby ti na tomto telefonu zazněly připomínky.';

  @override
  String get reminderExactTitle => 'Povolit přesné budíky?';

  @override
  String get reminderExactMessage =>
      'Android může připomínky kvůli úspoře baterie zpožďovat. Povol přesné budíky, aby zazněly včas.';

  @override
  String get reminderNotificationsOff =>
      'Oznámení jsou vypnutá. Zapni je v nastavení telefonu.';

  @override
  String get monthPrevious => 'Předchozí měsíc';

  @override
  String get monthNext => 'Další měsíc';

  @override
  String get reminderChannelName => 'Připomínky';

  @override
  String get reminderChannelDescription => 'Připomínky nastavené u poznámek';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek',
      many: '$count poznámky',
      few: '$count poznámky',
      one: '1 poznámka',
    );
    return '$_temp0';
  }

  @override
  String get tagsTitle => 'Štítky';

  @override
  String get tagNotesTitle => 'Přidat štítky';

  @override
  String get tagSaveFailed => 'Štítek se nepodařilo uložit';

  @override
  String get tagUpdateFailed => 'Štítky se nepodařilo aktualizovat';

  @override
  String tagNameTaken(String name) {
    return 'Štítek „$name“ už existuje.';
  }

  @override
  String tagCreateNamed(String name) {
    return 'Vytvořit „$name“';
  }

  @override
  String tagAdded(String tag) {
    return '$tag, přidáno';
  }

  @override
  String tagNotAdded(String tag) {
    return '$tag, nepřidáno';
  }

  @override
  String tagAddedToSome(String tag) {
    return '$tag, přidáno k některým poznámkám';
  }

  @override
  String get tagSearchOrCreate => 'Hledat nebo vytvořit štítek';

  @override
  String get tagsEmpty => 'Zatím žádné štítky. Nový vytvoříš zadáním názvu.';

  @override
  String tagSheetLabel(String name) {
    return 'Štítek $name';
  }

  @override
  String get tagColor => 'Barva';

  @override
  String get tagRename => 'Přejmenovat štítek';

  @override
  String get tagDelete => 'Smazat štítek';

  @override
  String tagDeleteTitle(String name) {
    return 'Smazat štítek „$name“?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Štítek se odebere z $count poznámek. Tvé poznámky se nesmažou.',
      many: 'Štítek se odebere z $count poznámky. Tvé poznámky se nesmažou.',
      few: 'Štítek se odebere z $count poznámek. Tvé poznámky se nesmažou.',
      one: 'Štítek se odebere z 1 poznámky. Tvé poznámky se nesmažou.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteUnused => 'Tento štítek není u žádné poznámky.';

  @override
  String tagDeleted(String name) {
    return 'Štítek „$name“ byl smazán';
  }

  @override
  String get tagNew => 'Nový štítek';

  @override
  String get tagNamePreview => 'název štítku';

  @override
  String get tagNameHint => 'Název štítku';

  @override
  String get tagCreate => 'Vytvořit štítek';

  @override
  String get tagRenameAction => 'Přejmenovat';

  @override
  String get colorRed => 'Červená';

  @override
  String get colorPink => 'Růžová';

  @override
  String get colorPurple => 'Fialová';

  @override
  String get colorDeepPurple => 'Tmavě fialová';

  @override
  String get colorIndigo => 'Indigová';

  @override
  String get colorBlue => 'Modrá';

  @override
  String get colorLightBlue => 'Světle modrá';

  @override
  String get colorCyan => 'Azurová';

  @override
  String get colorTeal => 'Petrolejová';

  @override
  String get colorGreen => 'Zelená';

  @override
  String get colorLightGreen => 'Světle zelená';

  @override
  String get colorLime => 'Limetková';

  @override
  String get colorAmber => 'Jantarová';

  @override
  String get colorOrange => 'Oranžová';

  @override
  String get colorDeepOrange => 'Tmavě oranžová';

  @override
  String get colorBrown => 'Hnědá';

  @override
  String get colorBlueGrey => 'Modrošedá';

  @override
  String get colorYellow => 'Žlutá';

  @override
  String get syncSignedOutLead => 'Odhlášeno.';

  @override
  String get syncSignedOutText =>
      'Pro synchronizaci poznámek se znovu přihlas.';

  @override
  String get syncSignInAgainTitle => 'Znovu se přihlásit';

  @override
  String get syncSignInAgainMessage =>
      'Poznámky zůstanou v tomto telefonu a po přihlášení se synchronizují.';

  @override
  String get syncServerOutdatedLead => 'Aktualizuj server.';

  @override
  String get syncServerOutdatedText =>
      'Je příliš starý pro synchronizaci s touto aplikací.';

  @override
  String get syncServerOutdatedTitle => 'Aktualizuj server';

  @override
  String get syncServerOutdatedMessage =>
      'Tvůj server Anchor je příliš starý pro synchronizaci s touto aplikací. Pro pokračování ho aktualizuj.';

  @override
  String get syncAppOutdatedLead => 'Aktualizuj Anchor.';

  @override
  String get syncAppOutdatedText =>
      'Tato aplikace je příliš stará pro synchronizaci s tvým serverem.';

  @override
  String get syncAppOutdatedTitle => 'Aktualizuj Anchor';

  @override
  String get syncAppOutdatedMessage =>
      'Tato aplikace je příliš stará pro synchronizaci s tvým serverem Anchor. Pro pokračování aplikaci aktualizuj.';

  @override
  String syncPausedMessage(String reason) {
    return '$reason Poznámky zatím zůstanou v tomto telefonu.';
  }

  @override
  String get reminderAdd => 'Přidat připomínku';

  @override
  String get commonYesterday => 'Včera';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lidí',
      many: '$count člověka',
      few: '$count lidé',
      one: '1 člověk',
    );
    return '$_temp0';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slov',
      many: '$count slova',
      few: '$count slova',
      one: '1 slovo',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectTitle => 'Vybrat poznámky';

  @override
  String get noteUntitled => 'Bez názvu';

  @override
  String namesTwo(String first, String second) {
    return '$first a $second';
  }

  @override
  String namesMore(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first, $second a $count dalších',
      many: '$first, $second a $count dalšího',
      few: '$first, $second a $count další',
      one: '$first, $second a $count další',
    );
    return '$_temp0';
  }

  @override
  String get shareOnlyYou => 'Tuto poznámku vidíš jen ty.';

  @override
  String get shareLoadFailed => 'Nepodařilo se načíst lidi s přístupem.';

  @override
  String shareSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sdíleno s $count osobami.',
      many: 'Sdíleno s $count osobou.',
      few: 'Sdíleno s $count osobami.',
      one: 'Sdíleno s 1 osobou.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sdíleno s $count osobami. Po připojení uvidíš, kdo má přístup.',
      many: 'Sdíleno s $count osobou. Po připojení uvidíš, kdo má přístup.',
      few: 'Sdíleno s $count osobami. Po připojení uvidíš, kdo má přístup.',
      one: 'Sdíleno s 1 osobou. Po připojení uvidíš, kdo má přístup.',
    );
    return '$_temp0';
  }

  @override
  String shareSharedWithNames(String names) {
    return 'Sdíleno s $names';
  }

  @override
  String shareSharedWithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sdíleno s $count osobami',
      many: 'Sdíleno s $count osobou',
      few: 'Sdíleno s $count osobami',
      one: 'Sdíleno s 1 osobou',
    );
    return '$_temp0';
  }

  @override
  String get shareCanView => 'Může číst';

  @override
  String get shareCanEdit => 'Může upravovat';

  @override
  String dayTodayAt(String time) {
    return 'Dnes v $time';
  }

  @override
  String dayYesterdayAt(String time) {
    return 'Včera v $time';
  }

  @override
  String dayOnAt(String date, String time) {
    return '$date v $time';
  }

  @override
  String get editedToday => 'Upraveno dnes';

  @override
  String get editedYesterday => 'Upraveno včera';

  @override
  String editedOn(String date) {
    return 'Upraveno $date';
  }

  @override
  String get editedJustNow => 'Upraveno právě teď';

  @override
  String editedMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Upraveno před $count min',
      many: 'Upraveno před $count min',
      few: 'Upraveno před $count min',
      one: 'Upraveno před 1 min',
    );
    return '$_temp0';
  }

  @override
  String editedTodayAt(String time) {
    return 'Upraveno dnes v $time';
  }

  @override
  String editedYesterdayAt(String time) {
    return 'Upraveno včera v $time';
  }

  @override
  String editedOnAt(String date, String time) {
    return 'Upraveno $date v $time';
  }

  @override
  String trashRule(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Poznámky se tady smažou po $count dnech.',
      many: 'Poznámky se tady smažou po $count dni.',
      few: 'Poznámky se tady smažou po $count dnech.',
      one: 'Poznámky se tady smažou po 1 dni.',
    );
    return '$_temp0';
  }

  @override
  String trashEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Poznámky, které smažeš, tu zůstanou $count dní.',
      many: 'Poznámky, které smažeš, tu zůstanou $count dne.',
      few: 'Poznámky, které smažeš, tu zůstanou $count dny.',
      one: 'Poznámky, které smažeš, tu zůstanou 1 den.',
    );
    return '$_temp0';
  }

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zbývá $count dní',
      many: 'Zbývá $count dne',
      few: 'Zbývají $count dny',
      one: 'Zbývá 1 den',
    );
    return '$_temp0';
  }

  @override
  String trashDeletesOn(String date) {
    return 'Smaže se $date.';
  }

  @override
  String trashDeletesAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smaže se po $count dnech.',
      many: 'Smaže se po $count dni.',
      few: 'Smaže se po $count dnech.',
      one: 'Smaže se po 1 dni.',
    );
    return '$_temp0';
  }

  @override
  String historyKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Při každé změně poznámky se uloží verze a uchová se $count dní.',
      many: 'Při každé změně poznámky se uloží verze a uchová se $count dne.',
      few: 'Při každé změně poznámky se uloží verze a uchová se $count dny.',
      one: 'Při každé změně poznámky se uloží verze a uchová se 1 den.',
    );
    return '$_temp0';
  }

  @override
  String historyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Úpravy starší než $count dní se odstraňují.',
      many: 'Úpravy starší než $count dne se odstraňují.',
      few: 'Úpravy starší než $count dny se odstraňují.',
      one: 'Úpravy starší než 1 den se odstraňují.',
    );
    return '$_temp0';
  }

  @override
  String get historyEarlier => 'Předchozí verze';

  @override
  String get historyNotSaved => 'Neuloženo';

  @override
  String get historyBeforeRestore => 'Před obnovením';

  @override
  String get historySomeone => 'Někdo';

  @override
  String get historyYou => 'Ty';

  @override
  String get navNotes => 'Poznámky';

  @override
  String get navArchive => 'Archiv';

  @override
  String get navTrash => 'Koš';

  @override
  String drawerAccount(String name) {
    return '$name, Nastavení';
  }

  @override
  String shareNowCanView(String person) {
    return '$person teď může číst';
  }

  @override
  String shareNowCanEdit(String person) {
    return '$person teď může upravovat';
  }

  @override
  String get revisionComparedCurrent => 'Porovnáno s aktuální verzí';

  @override
  String revisionComparedTodayAt(String time) {
    return 'Porovnáno s dnešní verzí z $time';
  }

  @override
  String revisionComparedYesterdayAt(String time) {
    return 'Porovnáno se včerejší verzí z $time';
  }

  @override
  String revisionComparedOnAt(String date, String time) {
    return 'Porovnáno s verzí z $date v $time';
  }

  @override
  String get listArchiveLine => 'Skryté z Poznámek';

  @override
  String listTrashLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazáno po $count dnech',
      many: 'Smazáno po $count dni',
      few: 'Smazáno po $count dnech',
      one: 'Smazáno po 1 dni',
    );
    return '$_temp0';
  }

  @override
  String get listOfflineSaved => 'Offline · změny jsou uloženy v telefonu';

  @override
  String listOfflineChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Offline · $count změn k synchronizaci',
      many: 'Offline · $count změny k synchronizaci',
      few: 'Offline · $count změny k synchronizaci',
      one: 'Offline · 1 změna k synchronizaci',
    );
    return '$_temp0';
  }

  @override
  String get listSyncFailed => 'Synchronizace selhala';

  @override
  String listTitleMenu(String title) {
    return '$title, otevřít nabídku';
  }

  @override
  String get searchNotes => 'Hledat v poznámkách';

  @override
  String get searchArchive => 'Hledat v archivu';

  @override
  String get searchTrash => 'Hledat v koši';

  @override
  String get actionTag => 'Štítek';

  @override
  String get actionPin => 'Připnout';

  @override
  String get actionUnpin => 'Odepnout';

  @override
  String get actionShare => 'Sdílet';

  @override
  String get actionHistory => 'Historie verzí';

  @override
  String get actionUncheckAll => 'Odznačit vše';

  @override
  String get actionDeleteChecked => 'Smazat zaškrtnuté';

  @override
  String get actionArchive => 'Archivovat';

  @override
  String get actionUnarchive => 'Zrušit archivaci';

  @override
  String get actionDelete => 'Smazat';

  @override
  String get actionRemove => 'Odebrat';

  @override
  String get actionRestore => 'Obnovit';

  @override
  String get actionDeletePermanently => 'Smazat trvale';

  @override
  String notesPinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek připnuto',
      many: '$count poznámky připnuto',
      few: '$count poznámky připnuty',
      one: 'Poznámka připnuta',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek odepnuto',
      many: '$count poznámky odepnuto',
      few: '$count poznámky odepnuty',
      one: 'Poznámka odepnuta',
    );
    return '$_temp0';
  }

  @override
  String notesArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek archivováno',
      many: '$count poznámky archivováno',
      few: '$count poznámky archivovány',
      one: 'Poznámka archivována',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek vráceno z archivu',
      many: '$count poznámky vráceno z archivu',
      few: '$count poznámky vráceny z archivu',
      one: 'Poznámka vrácena z archivu',
    );
    return '$_temp0';
  }

  @override
  String itemsUnchecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odškrtnuto $count položek',
      many: 'Odškrtnuto $count položky',
      few: 'Odškrtnuty $count položky',
      one: 'Odškrtnuta 1 položka',
    );
    return '$_temp0';
  }

  @override
  String checkedItemsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazáno $count zaškrtnutých položek',
      many: 'Smazáno $count zaškrtnuté položky',
      few: 'Smazány $count zaškrtnuté položky',
      one: 'Smazána 1 zaškrtnutá položka',
    );
    return '$_temp0';
  }

  @override
  String notesRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek obnoveno',
      many: '$count poznámky obnoveno',
      few: '$count poznámky obnoveny',
      one: 'Poznámka obnovena',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedForever(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek trvale smazáno',
      many: '$count poznámky trvale smazáno',
      few: '$count poznámky trvale smazány',
      one: 'Poznámka trvale smazána',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek přesunuto do koše',
      many: '$count poznámky přesunuto do koše',
      few: '$count poznámky přesunuty do koše',
      one: 'Poznámka přesunuta do koše',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedFromYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek odebráno z tvých poznámek',
      many: '$count poznámky odebráno z tvých poznámek',
      few: '$count poznámky odebrány z tvých poznámek',
      one: 'Poznámka odebrána z tvých poznámek',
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
      other: '$count poznámek přesunuto do koše.',
      many: '$count poznámky přesunuto do koše.',
      few: '$count poznámky přesunuty do koše.',
      one: '1 poznámka přesunuta do koše.',
    );
    return '$_temp0';
  }

  @override
  String notesRemovedPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count odebráno z tvých poznámek.',
      many: '$count odebráno z tvých poznámek.',
      few: '$count odebrány z tvých poznámek.',
      one: '1 odebrána z tvých poznámek.',
    );
    return '$_temp0';
  }

  @override
  String get notesRemoveSharedTitle =>
      'Odebrat tuto poznámku z tvých poznámek?';

  @override
  String get notesRemoveSharedMessage =>
      'Pokud ji chceš znovu vidět, vlastník ti ji musí znovu nasdílet.';

  @override
  String notesDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Smazat $count poznámek?',
      many: 'Smazat $count poznámky?',
      few: 'Smazat $count poznámky?',
      one: 'Smazat 1 poznámku?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteSharedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count poznámek sdílených s tebou bude odebráno z tvých poznámek. Znovu je uvidíš jen tehdy, když ti je jejich vlastníci znovu nasdílí.',
      many:
          '$count poznámky sdílené s tebou bude odebráno z tvých poznámek. Znovu je uvidíš jen tehdy, když ti je jejich vlastníci znovu nasdílí.',
      few:
          '$count poznámky sdílené s tebou budou odebrány z tvých poznámek. Znovu je uvidíš jen tehdy, když ti je jejich vlastníci znovu nasdílí.',
      one:
          'Poznámka sdílená s tebou bude odebrána z tvých poznámek. Znovu ji uvidíš jen tehdy, když ti ji vlastník znovu nasdílí.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteForeverOneTitle => 'Trvale smazat tuto poznámku?';

  @override
  String notesDeleteForeverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trvale smazat $count poznámek?',
      many: 'Trvale smazat $count poznámky?',
      few: 'Trvale smazat $count poznámky?',
      one: 'Trvale smazat 1 poznámku?',
    );
    return '$_temp0';
  }

  @override
  String notesDeleteForeverMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Smazání nelze vrátit zpět. Lidé, kterým je sdílíš, k nim také ztratí přístup.',
      many:
          'Smazání nelze vrátit zpět. Lidé, kterým je sdílíš, k nim také ztratí přístup.',
      few:
          'Smazání nelze vrátit zpět. Lidé, kterým je sdílíš, k nim také ztratí přístup.',
      one:
          'Smazání nelze vrátit zpět. Lidé, kterým ji sdílíš, k ní také ztratí přístup.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyAction => 'Vysypat koš';

  @override
  String get trashNothing => 'Není co smazat';

  @override
  String get trashEmptyTitle => 'Vysypat koš?';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poznámek bude trvale smazáno. Akci nelze vrátit zpět.',
      many: '$count poznámky bude trvale smazáno. Akci nelze vrátit zpět.',
      few: '$count poznámky budou trvale smazány. Akci nelze vrátit zpět.',
      one: '1 poznámka bude trvale smazána. Akci nelze vrátit zpět.',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptied => 'Koš vysypán';

  @override
  String get listViewOptions => 'Možnosti zobrazení';

  @override
  String searchTag(String tag) {
    return 'Hledat #$tag';
  }

  @override
  String searchNoResults(String query) {
    return 'Žádné výsledky pro „$query“';
  }

  @override
  String get searchNoResultsHelp => 'Zkontroluj pravopis nebo zkus jiná slova.';

  @override
  String get archiveEmptyTitle => 'Žádné archivované poznámky';

  @override
  String get archiveEmptyHelp =>
      'Archivuj poznámky, které chceš zachovat, ale nepotřebuješ je vídět každý den.';

  @override
  String get trashEmptyStateTitle => 'Koš je prázdný';

  @override
  String tagEmptyTitle(String tag) {
    return 'Žádné poznámky se štítkem #$tag';
  }

  @override
  String get tagEmptyHelp =>
      'Poznámky, které tu vytvoříš, dostanou tento štítek.';

  @override
  String get notesLoading => 'Načítání poznámek';

  @override
  String get notesEmptyTitle => 'Zatím žádné poznámky';

  @override
  String get notesEmptyHelp =>
      'Klepni na tlačítko „Nová poznámka“ a napiš svou první poznámku.';

  @override
  String get notesLoadFailedTitle => 'Poznámky se nepodařilo načíst';

  @override
  String get notesLoadFailedHelp => 'Zkontroluj připojení a zkus to znovu.';

  @override
  String get notesLoadPausedHelp =>
      'Po synchronizaci se tady zobrazí tvé poznámky.';

  @override
  String get noteNew => 'Nová poznámka';

  @override
  String get cardNotSynced => 'Zatím nesynchronizováno';

  @override
  String cardPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count obrázků',
      many: '$count obrázku',
      few: '$count obrázky',
      one: '1 obrázek',
    );
    return '$_temp0';
  }

  @override
  String shareSharedBy(String name) {
    return 'Sdílí $name';
  }

  @override
  String get actionSharing => 'Sdílení';

  @override
  String get actionMoveToTrash => 'Přesunout do koše';

  @override
  String get actionRemoveFromMine => 'Odebrat z mých poznámek';

  @override
  String get readOnlyInTrash => 'V koši.';

  @override
  String get readOnlyViewOnly => 'Jen ke čtení.';

  @override
  String get readOnlyOwnerEdits => 'Upravovat ji může jen vlastník.';

  @override
  String readOnlySharedBy(String name) {
    return 'Sdílí $name.';
  }

  @override
  String get noteArchived => 'Archivováno';

  @override
  String get tagAdd => 'Přidat štítek';

  @override
  String tagRemoveNamed(String tag) {
    return 'Odebrat štítek „$tag“';
  }

  @override
  String get starterList => 'Seznam';

  @override
  String get starterAttachment => 'Obrázek nebo zvuk';

  @override
  String get attachmentPictureDeleted => 'Obrázek smazán';

  @override
  String get attachmentVoiceDeleted => 'Hlasová poznámka smazána';

  @override
  String get attachmentAddLabel => 'Přidat obrázek nebo zvuk';

  @override
  String get attachmentAdd => 'Přidat';

  @override
  String get pullOffline => 'Jsi offline. Změny jsou uložené v tomto telefonu.';

  @override
  String get pullSyncing => 'Synchronizace…';

  @override
  String get pullUpToDate => 'Vše je aktuální';

  @override
  String get pullFailed =>
      'Synchronizace se nezdařila. Změny jsou uložené v tomto telefonu.';

  @override
  String get searchClear => 'Vymazat hledání';

  @override
  String get lineText => 'Text';

  @override
  String get lineH1 => 'Nadpis 1';

  @override
  String get lineH2 => 'Nadpis 2';

  @override
  String get lineH3 => 'Nadpis 3';

  @override
  String get lineChecklist => 'Zaškrtávací seznam';

  @override
  String get lineBullet => 'Odrážkový seznam';

  @override
  String get lineNumbered => 'Číslovaný seznam';

  @override
  String get lineQuote => 'Citace';

  @override
  String get lineCode => 'Blok kódu';

  @override
  String get editorLink => 'Odkaz';

  @override
  String get slashWordsChecklist =>
      'todo to-do task checkbox list úkol úkoly checklist seznam zaškrtávací políčko';

  @override
  String get slashWordsH1 => 'h1 title nadpis titulek';

  @override
  String get slashWordsH2 => 'h2 subtitle subheading podnadpis';

  @override
  String get slashWordsH3 => 'h3 subheading podnadpis';

  @override
  String get slashWordsBullet =>
      'unordered ul dashes odrážky odrážkový seznam pomlčky';

  @override
  String get slashWordsNumbered => 'ordered ol číslovaný seznam čísla';

  @override
  String get slashWordsQuote => 'blockquote citation citace citovat';

  @override
  String get slashWordsCode => 'pre snippet kód blok';

  @override
  String get slashWordsText =>
      'paragraph plain normal body odstavec prostý normální text';

  @override
  String get slashWordsLink => 'url web address odkaz adresa web';

  @override
  String get slashWordsAttachment =>
      'image img photo file voice recording attachment obrázek foto fotka soubor hlas nahrávka příloha';

  @override
  String get barFormatting => 'Formátování';

  @override
  String get barList => 'Seznam';

  @override
  String get barSelected => 'Vybraný text';

  @override
  String get barStyles => 'Styly textu';

  @override
  String get barColors => 'Barvy zvýraznění';

  @override
  String get barLineStyles => 'Styly řádků';

  @override
  String get toolOutdent => 'Zmenšit odsazení';

  @override
  String get toolIndent => 'Zvětšit odsazení';

  @override
  String get toolBold => 'Tučně';

  @override
  String get toolItalic => 'Kurzíva';

  @override
  String get toolUnderline => 'Podtržení';

  @override
  String get toolStrikethrough => 'Přeškrtnutí';

  @override
  String get toolHighlight => 'Zvýraznění';

  @override
  String get toolRemoveHighlight => 'Zrušit zvýraznění';

  @override
  String get toolRedo => 'Znovu';

  @override
  String get toolHideKeyboard => 'Skrýt klávesnici';

  @override
  String get editorEmptyItem => 'Prázdná položka';

  @override
  String get editorLinkCopied => 'Odkaz zkopírován';

  @override
  String editorCheckedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaškrtnutých položek',
      many: '$count zaškrtnuté položky',
      few: '$count zaškrtnuté položky',
      one: '$count zaškrtnutá položka',
    );
    return '$_temp0';
  }

  @override
  String get linkAdd => 'Přidat odkaz';

  @override
  String get linkEdit => 'Upravit odkaz';

  @override
  String get linkTextHint => 'Text';

  @override
  String get commonOpen => 'Otevřít';

  @override
  String get commonEdit => 'Upravit';

  @override
  String get commonRemove => 'Odebrat';

  @override
  String get editorSlashHint => 'Napiš / pro další možnosti';

  @override
  String get editorPlaceholder => 'Začni psát';

  @override
  String get commonTryAgain => 'Zkusit znovu';

  @override
  String get historyCurrent => 'Aktuální verze';

  @override
  String get historySavedOnPhone => 'Uloženo v tomto telefonu';

  @override
  String get historyNoChanges => 'Žádné změny';

  @override
  String get historyEmptyTitle => 'Zatím žádné předchozí verze';

  @override
  String get historyFetchFailed =>
      'Nepodařilo se načíst verze z tvých dalších zařízení.';

  @override
  String get historyOffline =>
      'Verze z tvých dalších zařízení uvidíš po připojení k internetu.';

  @override
  String diffAdded(int count) {
    return 'Přidáno: $count';
  }

  @override
  String diffRemoved(int count) {
    return 'Odebráno: $count';
  }

  @override
  String diffChanged(int count) {
    return 'Změněno: $count';
  }

  @override
  String diffLinesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count přidaných řádků',
      many: '$count přidaného řádku',
      few: '$count přidané řádky',
      one: '1 přidaný řádek',
    );
    return '$_temp0';
  }

  @override
  String diffLinesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count odebraných řádků',
      many: '$count odebraného řádku',
      few: '$count odebrané řádky',
      one: '1 odebraný řádek',
    );
    return '$_temp0';
  }

  @override
  String diffLinesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count změněných řádků',
      many: '$count změněného řádku',
      few: '$count změněné řádky',
      one: '1 změněný řádek',
    );
    return '$_temp0';
  }

  @override
  String diffShowUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zobrazit $count řádků beze změny',
      many: 'Zobrazit $count řádku beze změny',
      few: 'Zobrazit $count řádky beze změny',
      one: 'Zobrazit 1 řádek beze změny',
    );
    return '$_temp0';
  }

  @override
  String diffUnchanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count řádků beze změny',
      many: '$count řádku beze změny',
      few: '$count řádky beze změny',
      one: '1 řádek beze změny',
    );
    return '$_temp0';
  }

  @override
  String get diffAddedMark => 'Přidáno:';

  @override
  String get diffRemovedMark => 'Odebráno:';

  @override
  String get diffChangedMark => 'Změněno:';

  @override
  String get diffCheckedMark => 'Zaškrtnuto:';

  @override
  String get diffUncheckedMark => 'Nezaškrtnuto:';

  @override
  String get diffRemovedTitle => 'Odebraný název:';

  @override
  String get diffAddedTitle => 'Přidaný název:';

  @override
  String get revisionNotSavedLead => 'Neuloženo.';

  @override
  String get revisionNotSavedText =>
      'Úpravu nešlo uložit, protože se poznámka předtím změnila na jiném zařízení. Obnov ji nebo zkopíruj, co potřebuješ.';

  @override
  String get revisionAlreadyMatches => 'Poznámka už odpovídá této verzi';

  @override
  String get revisionRestoreFailed => 'Tuto verzi se nepodařilo obnovit';

  @override
  String get revisionRestoring => 'Obnovování…';

  @override
  String get revisionBackToList => 'Zpět na seznam verzí';

  @override
  String get revisionNewer => 'Novější verze';

  @override
  String get revisionOlder => 'Starší verze';

  @override
  String revisionPosition(int index, int count) {
    return '$index z $count';
  }

  @override
  String get revisionGone => 'Tato verze už není k dispozici.';

  @override
  String get revisionSameAsNext => 'Stejný text jako v následující verzi.';

  @override
  String get revisionSameAsCurrent => 'Stejný text jako v aktuální verzi.';

  @override
  String get revisionEmpty => 'Tato verze je prázdná.';

  @override
  String shareFailed(String name) {
    return 'Sdílení s $name se nezdařilo';
  }

  @override
  String shareAccessFor(String name) {
    return 'Přístup pro $name';
  }

  @override
  String shareRevoked(String name) {
    return '$name už nemá přístup';
  }

  @override
  String shareRevokeFailed(String name) {
    return 'Přístup pro $name se nepodařilo odebrat';
  }

  @override
  String shareChangeFailed(String name) {
    return 'Přístup pro $name se nepodařilo změnit';
  }

  @override
  String get shareSubtitle =>
      'Lidé, které přidáš, uvidí tuto poznámku ve svém seznamu.';

  @override
  String get shareOffline => 'Ke sdílení poznámky se připoj k internetu.';

  @override
  String get shareSearchHint => 'Přidej lidi podle jména nebo e-mailu';

  @override
  String get shareNoMatches =>
      'Nikdo nenalezen. Přidat lze jen lidi s účtem na tomto serveru.';

  @override
  String get shareRecent => 'Nedávné kontakty';

  @override
  String get sharePeople => 'Lidé';

  @override
  String shareAddPerson(String name) {
    return 'Přidat $name';
  }

  @override
  String get shareWithAccess => 'Lidé s přístupem';

  @override
  String shareYou(String name) {
    return '$name (ty)';
  }

  @override
  String get shareOwner => 'Vlastník';

  @override
  String shareChangeAccess(String permission, String name) {
    return '$permission. Změnit přístup pro $name';
  }

  @override
  String get commonOffline => 'Offline';

  @override
  String commonDeleteItem(String name) {
    return 'Smazat $name';
  }

  @override
  String commonPosition(int index, int count) {
    return '$index z $count';
  }

  @override
  String get addToNote => 'Přidat do poznámky';

  @override
  String get addAudioFormats =>
      'Anchor podporuje zvuk ve formátech MP3, WAV, M4A, OGG a AAC';

  @override
  String get addPhotoUnsupported =>
      'Tuto fotku nelze přidat. Zkus JPEG nebo PNG.';

  @override
  String get addMicDenied =>
      'Pro nahrávání povol v Nastavení přístup k mikrofonu';

  @override
  String get addTakePhoto => 'Pořídit fotku';

  @override
  String get addChoosePhoto => 'Vybrat fotku';

  @override
  String get addRecordAudio => 'Nahrát zvuk';

  @override
  String get addAudioFile => 'Zvukový soubor';

  @override
  String get recordingTitle => 'Nahrávání';

  @override
  String get recordingHelp =>
      'Mluv normálně. Nahrávka zůstane v tomto telefonu, dokud se nenahraje.';

  @override
  String get recordingReviewTitle => 'Tvá nahrávka';

  @override
  String recordingReviewHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count sekund. Poslechni si nahrávku a pak ji ulož nebo nahraj znovu.',
      many:
          '$count sekundy. Poslechni si nahrávku a pak ji ulož nebo nahraj znovu.',
      few:
          '$count sekundy. Poslechni si nahrávku a pak ji ulož nebo nahraj znovu.',
      one: '1 sekunda. Poslechni si nahrávku a pak ji ulož nebo nahraj znovu.',
    );
    return '$_temp0';
  }

  @override
  String get recordingStoppedAtLimit =>
      'Nahrávání se zastavilo při maximální délce. Nahrávku si poslechni a pak ji ulož nebo nahraj znovu.';

  @override
  String recordingElapsed(String time) {
    return 'Nahrávání, $time';
  }

  @override
  String get recordingStop => 'Zastavit';

  @override
  String get recordingDiscard => 'Zahodit';

  @override
  String get recordingAgain => 'Znovu';

  @override
  String get voiceOffline => 'Hlasovou poznámku půjde přehrát, až budeš online';

  @override
  String get voiceNote => 'Hlasová poznámka';

  @override
  String get voiceLoadFailed => 'Nepodařilo se načíst';

  @override
  String get attachmentUploading => 'Nahrávání…';

  @override
  String get attachmentUploadFailed => 'Nahrávání se nezdařilo';

  @override
  String voicePosition(String name) {
    return 'Pozice přehrávání: $name';
  }

  @override
  String get pictureAllowPhotos =>
      'V Nastavení povol přístup k Fotkám, aby šlo ukládat obrázky';

  @override
  String get pictureSaved => 'Uloženo do Fotek';

  @override
  String get pictureSaveFailed => 'Obrázek se nepodařilo uložit';

  @override
  String get pictureOffline => 'Obrázek se zobrazí, až budeš online';

  @override
  String get pictureLoadFailed => 'Obrázek se nepodařilo načíst';

  @override
  String get pictureSaveToPhotos => 'Uložit do Fotek';

  @override
  String attachmentRetry(String name) {
    return 'Zkusit znovu, $name';
  }

  @override
  String pictureOpen(String name) {
    return '$name, otevřít';
  }

  @override
  String get groupPinned => 'Připnuté';

  @override
  String get groupOthers => 'Ostatní';

  @override
  String get groupArchived => 'Archivované';

  @override
  String get noteBackground => 'Pozadí';

  @override
  String get notePattern => 'Vzor';

  @override
  String get noteColorDefault => 'Výchozí';

  @override
  String get patternDots => 'Puntíky';

  @override
  String get patternGrid => 'Mřížka';

  @override
  String get patternLines => 'Linky';

  @override
  String get patternWaves => 'Vlny';

  @override
  String get patternGroceries => 'Nákupy';

  @override
  String get patternMusic => 'Hudba';

  @override
  String get patternTravel => 'Cestování';

  @override
  String get patternCode => 'Kód';

  @override
  String get viewLayout => 'Rozložení';

  @override
  String get viewMasonry => 'Masonry';

  @override
  String get viewGrid => 'Mřížka';

  @override
  String get viewList => 'Seznam';

  @override
  String get viewSortBy => 'Seřadit podle';

  @override
  String get viewDateEdited => 'Datum úpravy';

  @override
  String get viewDateCreated => 'Datum vytvoření';

  @override
  String get viewTitle => 'Název';

  @override
  String get viewAtoZ => 'A–Z';

  @override
  String get viewZtoA => 'Z–A';

  @override
  String get viewNewestFirst => 'Od nejnovějších';

  @override
  String get viewOldestFirst => 'Od nejstarších';

  @override
  String get noteUnsynced => 'Změny ještě nejsou synchronizované';

  @override
  String get noteOnThisPhone => 'V tomto telefonu';

  @override
  String get noteGone => 'Tato poznámka už není dostupná';

  @override
  String get reminderRemoved => 'Připomínka odebrána';

  @override
  String get versionRestored => 'Verze obnovena';

  @override
  String get attachmentPictureAdded => 'Obrázek přidán';

  @override
  String get attachmentVoiceAdded => 'Hlasová poznámka přidána';

  @override
  String get attachmentPictureAddedOffline =>
      'Obrázek přidán. Nahraje se, až budeš online.';

  @override
  String get attachmentVoiceAddedOffline =>
      'Hlasová poznámka přidána. Nahraje se, až budeš online.';

  @override
  String get attachmentPictureAddFailed => 'Obrázek se nepodařilo přidat';

  @override
  String get attachmentVoiceAddFailed =>
      'Hlasovou poznámku se nepodařilo přidat';

  @override
  String get attachmentAudioAdded => 'Zvukový soubor přidán';

  @override
  String get attachmentAudioAddedOffline =>
      'Zvukový soubor přidán. Nahraje se, až budeš online.';

  @override
  String get attachmentAudioAddFailed => 'Zvukový soubor se nepodařilo přidat';

  @override
  String get attachmentTooBig => 'Soubory větší než 50 MB nelze přidat.';

  @override
  String get attachmentAudioDeleted => 'Zvukový soubor smazán';

  @override
  String get audioFileOffline =>
      'Zvukový soubor půjde přehrát, až budeš online';

  @override
  String get noteTitleHint => 'Název';

  @override
  String get viewOrder => 'Pořadí';

  @override
  String get editorDragHint => 'Přetažením změníš pořadí';

  @override
  String get slashMenuLabel => 'Vložit';

  @override
  String get slashNoResults => 'Žádné výsledky';

  @override
  String get noteColor => 'Barva';

  @override
  String cardChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hotových',
      many: '$count hotové',
      few: '$count hotové',
      one: '1 hotová',
    );
    return '$_temp0';
  }

  @override
  String cardAllChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Všech $count hotových',
      many: 'Všech $count hotové',
      few: 'Všechny $count hotové',
      one: '1 z 1 hotová',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetTitle => 'Nová poznámka';

  @override
  String shareTag(String name) {
    return 'Štítek $name';
  }

  @override
  String get shareSignIn => 'Přihlaš se do Anchoru a ulož sdílený obsah.';

  @override
  String get shareOpenApp => 'Otevřít Anchor';

  @override
  String get shareNothing => 'Není tu nic, co by Anchor mohl uložit.';

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souborů se nepodařilo přidat.',
      many: '$count souboru se nepodařilo přidat.',
      few: '$count soubory se nepodařily přidat.',
      one: '1 soubor se nepodařilo přidat.',
    );
    return '$_temp0';
  }

  @override
  String shareUnsupported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souborů nelze přidat. Anchor podporuje obrázky a zvuk.',
      many: '$count souboru nelze přidat. Anchor podporuje obrázky a zvuk.',
      few: '$count soubory nelze přidat. Anchor podporuje obrázky a zvuk.',
      one: '1 soubor nelze přidat. Anchor podporuje obrázky a zvuk.',
    );
    return '$_temp0';
  }

  @override
  String shareTooBig(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souborů přesahuje 50 MB, takže je nelze přidat.',
      many: '$count souboru přesahuje 50 MB, takže je nelze přidat.',
      few: '$count soubory přesahují 50 MB, takže je nelze přidat.',
      one: '1 soubor přesahuje 50 MB, takže jej nelze přidat.',
    );
    return '$_temp0';
  }

  @override
  String get shareOverLimit => 'Přidá se jen prvních 20 souborů.';

  @override
  String shareRemoveItem(String name) {
    return 'Odebrat $name';
  }

  @override
  String get widgetNotesName => 'Poznámky';

  @override
  String get widgetNotesDescription =>
      'Poznámky jako karty: všechny, připnuté nebo s jedním štítkem.';

  @override
  String get widgetNoteName => 'Poznámka';

  @override
  String get widgetNoteDescription =>
      'Jedna poznámka na domovské obrazovce se zaškrtávacím seznamem, kde můžeš zaškrtávat položky.';

  @override
  String get widgetCaptureName => 'Rychlé vytvoření';

  @override
  String get widgetCaptureDescription =>
      'Jedním klepnutím napiš poznámku, vytvoř zaškrtávací seznam, pořiď fotku nebo nahraj hlasovou poznámku.';

  @override
  String get widgetRemindersName => 'Připomínky';

  @override
  String get widgetRemindersDescription =>
      'Nejbližší připomínky, každá v barvě své poznámky.';

  @override
  String get widgetCaptureNote => 'Poznámka';

  @override
  String get widgetCapturePhoto => 'Fotka';

  @override
  String get widgetCaptureVoice => 'Hlas';

  @override
  String widgetItemsLeft(int count) {
    return 'Zbývá: $count';
  }

  @override
  String widgetItemsChecked(int count) {
    return 'Zaškrtnuto: $count';
  }

  @override
  String widgetMore(int count) {
    return '$count navíc';
  }

  @override
  String get widgetSignedOut => 'Přihlaš se a zobraz poznámky';

  @override
  String get widgetEmpty => 'Zatím žádné poznámky';

  @override
  String get widgetEmptyHint => 'Klepnutím na + napíšeš první poznámku.';

  @override
  String get widgetNoteGone => 'Poznámka není dostupná';

  @override
  String get widgetPickAnotherIos =>
      'Klepni a podrž, pak vyber jinou poznámku.';

  @override
  String get widgetPickAnother => 'Klepnutím vybereš jinou poznámku.';

  @override
  String get widgetViewOnly => 'Jen pro čtení';

  @override
  String get widgetNoReminders => 'Žádné nadcházející připomínky';

  @override
  String get widgetAddItem => 'Přidat položku';

  @override
  String get widgetShow => 'Zobrazit';

  @override
  String get widgetShowAll => 'Všechny poznámky';

  @override
  String get widgetShowPinned => 'Připnuté poznámky';

  @override
  String get widgetShowTag => 'Poznámky se štítkem';

  @override
  String get widgetTag => 'Štítek';

  @override
  String get widgetChooseNotes => 'Vyber, co widget zobrazí';

  @override
  String get widgetChooseNote => 'Vyber poznámku';

  @override
  String get widgetTickItem => 'Zaškrtnout položku';

  @override
  String get widgetNewChecklist => 'Nový zaškrtávací seznam';

  @override
  String get widgetRecordVoiceNote => 'Nahrát hlasovou poznámku';

  @override
  String get widgetSetupNoteHint => 'Zobrazí se na domovské obrazovce.';

  @override
  String get widgetSetupNotesTitle => 'Widget poznámek';

  @override
  String get widgetShowAllHint => 'Ve stejném pořadí jako v seznamu';

  @override
  String get widgetShowPinnedHint => 'Jen tvoje připnuté poznámky';

  @override
  String get widgetShowTagHint => 'Jen poznámky s vybraným štítkem';

  @override
  String get widgetNoTags => 'Zatím nemáš žádné štítky.';

  @override
  String get widgetNotLoaded => 'Tady se zobrazí tvoje poznámky';

  @override
  String get widgetNoPinned => 'Žádné připnuté poznámky';

  @override
  String get widgetNoPinnedHint => 'Připni poznámku, aby se tady zobrazila.';

  @override
  String get widgetNoTagged => 'Žádné poznámky s tímto štítkem';

  @override
  String get widgetChecked => 'Zaškrtnuto';

  @override
  String get widgetNotChecked => 'Nezaškrtnuto';

  @override
  String get nativeCameraUse =>
      'Anchor používá fotoaparát k focení snímků pro poznámky a profilovou fotku.';

  @override
  String get nativeMicrophoneUse =>
      'Anchor používá mikrofon k nahrávání hlasových poznámek.';

  @override
  String get nativePhotoLibraryUse =>
      'Anchor používá knihovnu fotek k přidávání obrázků do poznámek a výběru profilové fotky.';

  @override
  String get nativePhotoLibraryAddUse =>
      'Anchor ukládá obrázky z tvých poznámek do knihovny fotek.';

  @override
  String get nativeMusicUse =>
      'Anchor používá hudební knihovnu k přidávání zvukových souborů do poznámek.';

  @override
  String get nativeLocalNetworkUse =>
      'Anchor se připojuje k tvému serveru, když je v místní síti.';

  @override
  String get settingsLanguage => 'Jazyk';

  @override
  String get languageName => 'Čeština';

  @override
  String get sentenceSeparator => '. ';

  @override
  String get listSeparator => ', ';

  @override
  String get detailSeparator => ' · ';
}
