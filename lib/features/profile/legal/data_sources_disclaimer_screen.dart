import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_document_scaffold.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Dedykowany ekran offline źródeł danych i zastrzeżenia prawnego (brak afiliacji rządowej / PWPW / WORD).
class DataSourcesDisclaimerScreen extends StatelessWidget {
  static const String ministrySourceUrl =
      'https://www.gov.pl/web/infrastruktura';

  static const String polishDisclaimerText =
      'Aplikacja korzysta z oficjalnej, publicznej bazy pytań egzaminacyjnych Ministerstwa Infrastruktury RP. Aplikacja jest niezależnym narzędziem edukacyjnym i nie jest powiązana z organami administracji państwowej ani PWPW/WORD.';

  static const String englishDisclaimerText =
      'This application uses the official, public driving theory exam question database of the Ministry of Infrastructure of the Republic of Poland. This app is an independent educational tool and is not affiliated with, endorsed by, or associated with any government authority, PWPW, or WORD.';

  const DataSourcesDisclaimerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return LegalDocumentScaffold(
      key: const Key('data_sources_disclaimer_screen'),
      title: T.t('Źródła danych i zastrzeżenie prawne'),
      heroIcon: CupertinoIcons.building_2_fill,
      accentColor: colors.warning,
      badgeText: T.t('Niezależna aplikacja edukacyjna • Brak afiliacji rządowej'),
      headline:
          'Źródła publicznych baz pytań i informacja o braku powiązań państwowych',
      subtitle:
          'Pełna transparentność pochodzenia materiałów egzaminacyjnych (PL / EN) zgodna z wytycznymi Apple App Store Review.',
      referenceUrlTitle:
          'Publiczne źródło informacji • Ministry of Infrastructure (gov.pl)',
      referenceUrl: ministrySourceUrl,
      children: <Widget>[
        // Wyraźne dwujęzyczne (PL + EN) zastrzeżenie wymagane przy recenzji App Store
        Container(
          key: const Key('bilingual_disclaimer_banner'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.warningSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.warning.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    CupertinoIcons.exclamationmark_triangle_fill,
                    size: 19,
                    color: colors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Zastrzeżenie Prawne / Legal Disclaimer (PL & EN)',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'PL',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.warning,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                polishDisclaimerText,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(
                'EN (App Store Review Notice)',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.warning,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                englishDisclaimerText,
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        LegalSectionCard(
          icon: CupertinoIcons.doc_plaintext,
          iconColor: colors.primary,
          heading: '1. Publiczne źródła danych / Public Data Sources',
          bullets: const <String>[
            'Pytania egzaminacyjne pochodzą z publicznie udostępnionego zestawu pytań Ministerstwa Infrastruktury RP (gov.pl/web/infrastruktura).',
            'Opisy znaków drogowych, limity prędkości i wykroczenia oparto na publicznie dostępnych polskich aktach prawnych: Ustawie Prawo o ruchu drogowym oraz Rozporządzeniu w sprawie znaków i sygnałów drogowych (isap.sejm.gov.pl).',
            'Exam questions and traffic rules are sourced from publicly available official publications by Poland’s Ministry of Infrastructure and Polish Parliament legal acts (ISAP).',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.nosign,
          iconColor: colors.error,
          heading: '2. Brak afiliacji rządowej / No Government Affiliation',
          paragraphs: const <String>[
            'Aplikacja Nauka Jazdy - testy i wiedza została stworzona przez niezależnego wydawcę wyłącznie w celach edukacyjnych. Nie reprezentuje Ministerstwa Infrastruktury RP, Polskiej Wytwórni Papierów Wartościowych (PWPW), systemu Info-Car ani żadnego Wojewódzkiego Ośrodka Ruchu Drogowego (WORD).',
            'The developer is an independent private entity and does not provide government services or act on behalf of Polish public administration bodies, PWPW, or WORD exam centers.',
          ],
        ),
        LegalSectionCard(
          icon: CupertinoIcons.info_circle_fill,
          iconColor: colors.primary,
          heading: '3. Aktualność i przeznaczenie / Scope & Accuracy',
          paragraphs: const <String>[
            'Dokładamy starań, aby treść pytań, wyjaśnień oraz taryfikatora odpowiadała aktualnemu stanowi prawnemu (2026). Wiążącą podstawą prawną podczas egzaminu państwowego oraz w ruchu drogowym pozostają wyłącznie obowiązujące Dzienniki Ustaw RP.',
          ],
        ),
      ],
    );
  }
}

