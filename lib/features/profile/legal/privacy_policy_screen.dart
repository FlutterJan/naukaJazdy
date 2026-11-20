import 'package:flutter/cupertino.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_document_scaffold.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dedykowany ekran offline Polityki Prywatności (App Store Guideline 5.1.1 / Privacy Nutrition Label).
class PrivacyPolicyScreen extends StatelessWidget {
  static const String policyReferenceUrl =
      'https://github.com/JanZamojskiMobile/nauka-jazdy-privacy';

  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return LegalDocumentScaffold(
      key: const Key('privacy_policy_screen'),
      title: T.t('Polityka Prywatności'),
      heroIcon: CupertinoIcons.lock_shield_fill,
      accentColor: colors.success,
      badgeText: T.t('App Store: Data Not Collected • Tryb offline'),
      headline: 'Twoje dane nauki pozostają wyłącznie na Twoim urządzeniu',
      subtitle:
          'Informacje o lokalnym przechowywaniu postępów nauki, braku sprzedaży danych osobowych i opcjonalnym przetwarzaniu zapytań AI.',
      referenceUrlTitle: 'Adres referencyjny Polityki Prywatności (offline)',
      referenceUrl: policyReferenceUrl,
      children: <Widget>[
        LegalSectionCard(
          icon: CupertinoIcons.device_phone_portrait,
          iconColor: colors.success,
          heading: '1. 100% lokalne przechowywanie postępów (Offline)',
          paragraphs: const <String>[
            'Aplikacja Nauka Jazdy - testy i wiedza działa w modelu offline-first. Cały Twój postęp edukacyjny jest zapisywany wyłącznie w pamięci lokalnej urządzenia (SharedPreferences oraz lokalna pamięć podręczna aplikacji).',
          ],
          bullets: const <String>[
            'Rozwiązane pytania, statystyki gotowości, historia egzaminów WORD oraz powtórki SuperMemo SM-2 są przechowywane lokalnie.',
            'Ulubione pytania, zapisane podpowiedzi, dziennik jazd praktycznych oraz wybrane ustawienia (kategoria, język, motyw, przypomnienia) nie są wysyłane na żaden serwer dewelopera.',
            'Aplikacja nie wymaga zakładania konta, podawania adresu e-mail ani numeru telefonu.',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.hand_raised_fill,
          iconColor: colors.primary,
          heading: '2. Zero trackerów reklamowych, ATT i danych wrażliwych',
          paragraphs: const <String>[
            'W aplikacji nie stosujemy reklam, brokerów danych ani SDK śledzących aktywność użytkownika między aplikacjami i witrynami (NSPrivacyTracking = false, bez komunikatu App Tracking Transparency / ATT).',
          ],
          bullets: const <String>[
            'Nie zbieramy danych wrażliwych (lokalizacji GPS, kontaktów, zdjęć, nagrań mikrofonu ani identyfikatora reklamowego IDFA).',
            'Zgodnie z etykietą prywatności App Store („Data Not Collected”) aplikacja nie gromadzi ani nie profiluje danych osobowych użytkowników.',
            'Lokalny dziennik błędów (AppLogger) przechowuje wyłącznie techniczne komunikaty diagnostyczne w pamięci RAM urządzenia bez danych osobowych (PII).',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.bell_fill,
          iconColor: colors.warning,
          heading: '3. Powiadomienia lokalne i kopie zapasowe (.json)',
          bullets: const <String>[
            'Przypomnienia o codziennej nauce, ochronie passy i odliczaniu do egzaminu WORD planowane są w całości lokalnie na urządzeniu w strefie czasowej Europe/Warsaw — bez serwera push i tokenów śledzących.',
            'Eksport i przywracanie kopii zapasowej postępów (plik .json) odbywa się wyłącznie po Twojej ręcznej akcji przez systemowe menu udostępniania (Pliki / iCloud Drive / AirDrop / Schowek).',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.sparkles,
          iconColor: colors.primary,
          heading: '4. Multimedia pytań, AI Instruktor i płatności Apple/Google',
          bullets: const <String>[
            'Obrazy i filmy pytań pobierane z sieci (lub opcjonalnej paczki wideo offline) dotyczą wyłącznie statycznych materiałów edukacyjnych bez przekazywania danych konta.',
            'Wirtualny AI Instruktor domyślnie generuje wyjaśnienia lokalnie (regułowo w trybie offline). Wyłącznie w konfiguracji z aktywnym API modelu Gemini treść wybranego pytania i zapytanie kursanta mogą zostać wysłane bezpośrednio do API bez identyfikatorów użytkownika.',
            'Zakup i przywracanie planu PRO realizują bezpośrednio Apple App Store (StoreKit) oraz Google Play — aplikacja otrzymuje jedynie potwierdzenie uprawnień bez dostępu do danych karty płatniczej.',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.trash_fill,
          iconColor: colors.error,
          heading: '5. Pełna kontrola i prawo do usunięcia danych',
          paragraphs: const <String>[
            'W dowolnym momencie możesz trwale skasować wszystkie lokalnie zapisane postępy, historię egzaminów, dziennik jazd oraz pliki wideo offline za pomocą przycisku „Wyczyść wszystkie postępy i dane lokalne” w zakładce Profil.',
          ],
        ),
      ],
    );
  }
}
