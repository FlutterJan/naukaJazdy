import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_document_scaffold.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dedykowany ekran Polityki Prywatności (App Store Guideline 5.1.1 / Privacy Nutrition Label).
class PrivacyPolicyScreen extends StatefulWidget {
  static const String policyReferenceUrl =
      'https://github.com/JanZamojskiMobile/nauka-jazdy-privacy';

  final PlatformLegalConfigService? legalConfigService;

  const PrivacyPolicyScreen({
    super.key,
    this.legalConfigService,
  });

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  PlatformLegalConfigService get _legalService =>
      widget.legalConfigService ?? PlatformLegalConfigService.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_legalService.load());
  }

  List<String> _buildAdministratorBullets(PlatformLegalEntityConfig config) {
    if (!config.isConfigured) {
      return const <String>[
        'Dane Administratora Danych Osobowych są pobierane bezpośrednio z konfiguracji usługi (platform_config/legal_entity).',
        'Połącz się z internetem, aby pobrać aktualne dane kontaktowe podmiotu prowadzącego aplikację.',
      ];
    }
    return <String>[
      'Administrator: ${config.publisherName}',
      if (config.legalForm.isNotEmpty) 'Forma prawna: ${config.legalForm}',
      if (config.nip.isNotEmpty) 'NIP: ${config.nip}',
      if (config.address.isNotEmpty) 'Adres korespondencyjny: ${config.address}',
      if (config.effectiveRodoEmail.isNotEmpty)
        'Kontakt w sprawach RODO i prywatności: ${config.effectiveRodoEmail}',
      if (config.supportEmail.isNotEmpty &&
          config.supportEmail != config.effectiveRodoEmail)
        'Wsparcie techniczne: ${config.supportEmail}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ListenableBuilder(
      listenable: _legalService,
      builder: (BuildContext context, _) {
        final PlatformLegalEntityConfig legalConfig = _legalService.current;
        return LegalDocumentScaffold(
          key: const Key('privacy_policy_screen'),
          title: T.t('Polityka Prywatności'),
          heroIcon: CupertinoIcons.lock_shield_fill,
          accentColor: colors.success,
          badgeText: T.t('App Store: Data Not Collected • Tryb offline'),
          headline: 'Twoje dane nauki pozostają wyłącznie na Twoim urządzeniu',
          subtitle:
              'Informacje o Administratorze, lokalnym przechowywaniu postępów nauki, braku sprzedaży danych osobowych i opcjonalnej synchronizacji w chmurze.',
          referenceUrlTitle: 'Adres referencyjny Polityki Prywatności (offline)',
          referenceUrl: PrivacyPolicyScreen.policyReferenceUrl,
          children: <Widget>[
            LegalSectionCard(
              key: const Key('privacy_policy_administrator_card'),
              icon: CupertinoIcons.building_2_fill,
              iconColor: colors.primary,
              heading: '1. Administrator Danych Osobowych',
              bullets: _buildAdministratorBullets(legalConfig),
            ),
            LegalSectionCard(
              icon: CupertinoIcons.device_phone_portrait,
              iconColor: colors.success,
              heading: '2. 100% lokalne przechowywanie postępów (Offline)',
              paragraphs: const <String>[
                'Aplikacja Nauka Jazdy - testy i wiedza działa w modelu offline-first. Cały Twój postęp edukacyjny jest zapisywany lokalnie w pamięci urządzenia (SharedPreferences oraz lokalna pamięć podręczna aplikacji).',
              ],
              bullets: const <String>[
                'Rozwiązane pytania, statystyki gotowości, historia egzaminów WORD oraz powtórki SuperMemo SM-2 są przechowywane lokalnie.',
                'W przypadku dobrowolnej synchronizacji konta (B2C lub kursant OSK) postępy oraz uprawnienia PRO są synchronizowane w chmurze Firebase (region europe-central2 — Warszawa).',
                'Samodzielna nauka offline nie wymaga zakładania konta, podawania adresu e-mail ani numeru telefonu.',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.hand_raised_fill,
              iconColor: colors.primary,
              heading: '3. Zero trackerów reklamowych, ATT i danych wrażliwych',
              paragraphs: const <String>[
                'W aplikacji nie stosujemy reklam, brokerów danych ani SDK śledzących aktywność użytkownika między aplikacjami i witrynami (NSPrivacyTracking = false, bez komunikatu App Tracking Transparency / ATT).',
              ],
              bullets: const <String>[
                'Nie zbieramy danych wrażliwych (lokalizacji GPS, kontaktów, zdjęć, nagrań mikrofonu ani identyfikatora reklamowego IDFA).',
                'Zgodnie z etykietą prywatności App Store („Data Not Collected”) aplikacja nie gromadzi ani nie profiluje danych osobowych użytkowników w celach marketingowych.',
                'Lokalny dziennik błędów (AppLogger) przechowuje wyłącznie techniczne komunikaty diagnostyczne w pamięci RAM urządzenia bez danych osobowych (PII).',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.bell_fill,
              iconColor: colors.warning,
              heading: '4. Powiadomienia lokalne i kopie zapasowe (.json)',
              bullets: const <String>[
                'Przypomnienia o codziennej nauce, ochronie passy i odliczaniu do egzaminu WORD planowane są w całości lokalnie na urządzeniu w strefie czasowej Europe/Warsaw — bez serwera push i tokenów śledzących.',
                'Eksport i przywracanie kopii zapasowej postępów (plik .json) odbywa się wyłącznie po Twojej ręcznej akcji przez systemowe menu udostępniania (Pliki / iCloud Drive / AirDrop / Schowek).',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.sparkles,
              iconColor: colors.primary,
              heading: '5. Multimedia pytań, AI Instruktor i płatności Apple/Google',
              bullets: const <String>[
                'Obrazy i filmy pytań pobierane z sieci (lub opcjonalnej paczki wideo offline) dotyczą wyłącznie statycznych materiałów edukacyjnych bez przekazywania danych konta.',
                'Wirtualny AI Instruktor domyślnie generuje wyjaśnienia lokalnie (regułowo w trybie offline). Wyłącznie w konfiguracji z aktywnym API modelu Gemini treść wybranego pytania i zapytanie kursanta mogą zostać wysłane przez bezpieczne proxy Cloud Functions bez zbędnych danych osobowych.',
                'Zakup i przywracanie planu PRO realizują bezpośrednio Apple App Store (StoreKit 2) oraz Google Play — aplikacja otrzymuje jedynie potwierdzenie uprawnień bez dostępu do danych karty płatniczej.',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.trash_fill,
              iconColor: colors.error,
              heading: '6. Pełna kontrola i prawo do usunięcia danych',
              paragraphs: const <String>[
                'W dowolnym momencie możesz trwale skasować wszystkie lokalnie zapisane postępy, historię egzaminów, dziennik jazd oraz pliki wideo offline za pomocą przycisku „Wyczyść wszystkie postępy i dane lokalne” w zakładce Profil.',
              ],
            ),
          ],
        );
      },
    );
  }
}
