import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_document_scaffold.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dedykowany ekran Regulaminu Usługi, Subskrypcji i EULA (App Store 3.1.2 & 2.1).
class TermsOfUseScreen extends StatefulWidget {
  static const String appleStandardEulaUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

  final PlatformLegalConfigService? legalConfigService;

  const TermsOfUseScreen({
    super.key,
    this.legalConfigService,
  });

  @override
  State<TermsOfUseScreen> createState() => _TermsOfUseScreenState();
}

class _TermsOfUseScreenState extends State<TermsOfUseScreen> {
  PlatformLegalConfigService get _legalService =>
      widget.legalConfigService ?? PlatformLegalConfigService.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_legalService.load());
  }

  List<String> _buildProviderBullets(PlatformLegalEntityConfig config) {
    if (!config.isConfigured) {
      return const <String>[
        'Dane Usługodawcy / Administratora platformy są pobierane z konfiguracji usługi (platform_config/legal_entity).',
        'Połącz się z internetem, aby wyświetlić aktualne dane podmiotu prowadzącego usługę.',
      ];
    }
    return <String>[
      'Usługodawca / Administrator: ${config.publisherName}',
      if (config.legalForm.isNotEmpty) 'Forma prawna: ${config.legalForm}',
      if (config.nip.isNotEmpty) 'NIP: ${config.nip}',
      if (config.address.isNotEmpty) 'Adres korespondencyjny: ${config.address}',
      if (config.supportEmail.isNotEmpty)
        'Kontakt i reklamacje: ${config.supportEmail}',
      if (config.vatExemptionNote.isNotEmpty)
        'Informacja podatkowa: ${config.vatExemptionNote}',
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
          key: const Key('terms_of_use_screen'),
          title: T.t('Regulamin Usługi i Subskrypcji'),
          heroIcon: CupertinoIcons.doc_text_fill,
          accentColor: colors.primary,
          badgeText: T.t('Regulamin (Terms of Use / EULA)'),
          headline: 'Zasady korzystania z usługi i subskrypcji Nauka Jazdy PRO',
          subtitle:
              'Przejrzyste warunki odnawialnych planów subskrypcyjnych, płatności StoreKit / Google Play oraz standardowej umowy licencyjnej użytkownika końcowego.',
          referenceUrlTitle: 'Oficjalny link licencyjny Terms of Use / EULA',
          referenceUrl: TermsOfUseScreen.appleStandardEulaUrl,
          children: <Widget>[
            LegalSectionCard(
              key: const Key('terms_of_use_administrator_card'),
              icon: CupertinoIcons.building_2_fill,
              iconColor: colors.primary,
              heading: '1. Usługodawca i Administrator Platformy',
              bullets: _buildProviderBullets(legalConfig),
            ),
            LegalSectionCard(
              icon: CupertinoIcons.book_fill,
              iconColor: colors.primary,
              heading: '2. Przedmiot i charakter usługi',
              paragraphs: const <String>[
                'Aplikacja Nauka Jazdy - testy i wiedza służy do nauki przepisów ruchu drogowego i przygotowania do państwowego egzaminu teoretycznego na prawo jazdy (w tym symulacji WORD i powtórek SM-2).',
                'Aplikacja ma charakter wyłącznie edukacyjny i pomocniczy — korzystanie z niej nie gwarantuje zdania egzaminu państwowego i nie zastępuje oficjalnych kursów w Ośrodkach Szkolenia Kierowców.',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.creditcard_fill,
              iconColor: colors.primary,
              heading: '3. Plany Nauka Jazdy PRO i ceny',
              paragraphs: const <String>[
                'Podstawowa nauka w ramach bezpłatnych limitów dziennych jest dostępna bez opłat. Pełny dostęp można odblokować w ramach jednego z planów:',
              ],
              bullets: const <String>[
                'Plan Miesięczny PRO (prawko_pro_monthly): 7,99 PLN / mies. — automatycznie odnawiana subskrypcja miesięczna.',
                'Plan Kwartalny PRO (prawko_pro_quarterly): 19,99 PLN / 3 mies. — automatycznie odnawiana subskrypcja co 3 miesiące.',
                'Dostęp Bezterminowy PRO (prawko_pro_lifetime): 29,99 PLN — jednorazowy zakup (non-consumable) bez cyklicznego odnawiania.',
                'Ceny w innych krajach i walutach mogą zostać przeliczone przez App Store / Google Play według tabeli cenowej sklepu przed potwierdzeniem zakupu.',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.arrow_2_circlepath_circle_fill,
              iconColor: colors.warning,
              heading:
                  '4. Automatyczne odnawianie, anulowanie i zwroty (App Store)',
              bullets: const <String>[
                'Płatność zostanie pobrana z konta Apple ID lub Google Play użytkownika w momencie potwierdzenia zakupu.',
                'Subskrypcje miesięczne (7,99 PLN/mies.) i kwartalne (19,99 PLN/3 mies.) odnawiają się automatycznie na kolejny taki sam okres, chyba że automatyczne odnawianie zostanie wyłączone co najmniej 24 godziny przed końcem bieżącego okresu rozliczeniowego.',
                'Konto zostaje obciążone opłatą za odnowienie w ciągu 24 godzin przed końcem bieżącego okresu rozliczeniowego w wysokości wybranego planu.',
                'Subskrypcją można zarządzać oraz ją anulować w dowolnym momencie w Ustawieniach konta App Store (Subskrypcje) lub Google Play.',
                'Niewykorzystana część ewentualnego okresu próbnego przepada z chwilą zakupu subskrypcji. Zwroty płatności realizuje bezpośrednio Apple Support / Google Play zgodnie z regulaminem sklepu.',
                'Przycisk „Przywróć zakupy (Restore Purchases)” umożliwia bezpłatne odtworzenie aktywnego planu PRO na tym samym koncie sklepu.',
              ],
            ),
            LegalSectionCard(
              icon: CupertinoIcons.checkmark_shield_fill,
              iconColor: colors.success,
              heading: '5. Licencja użytkownika końcowego (EULA)',
              paragraphs: const <String>[
                'Regulamin korzystania z subskrypcji i usług Nauka Jazdy PRO zgodny z Apple Standard EULA oraz wytycznymi App Store 3.1.2.',
                'Wszelkie prawa do interfejsu, kodu źródłowego, algorytmu powtórek SM-2 oraz opracowanych wyjaśnień i materiałów w aplikacji są chronione prawem autorskim. Użytkownik otrzymuje niewyłączną, nieprzenoszalną licencję do użytku osobistego na własnych urządzeniach.',
              ],
            ),
          ],
        );
      },
    );
  }
}
