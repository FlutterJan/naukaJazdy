import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_protocol_generator.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_competitor_live_comparison_modal.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

/// Obecny dostawca kodów/materiałów teoretycznych używany przez szkołę jazdy.
enum OskCompetitorTier {
  traditionalWithBook(
    label: 'Tradycyjne kody z podręcznikiem ~25 zł/os.',
    shortLabel: 'Kody + podręcznik (~25 zł/os.)',
    pricePerStudentPln: 25,
  ),
  standardOnlineCodes(
    label: 'Standardowe kody online ~18 zł/os.',
    shortLabel: 'Standard online (~18 zł/os.)',
    pricePerStudentPln: 18,
  );

  final String label;
  final String shortLabel;
  final int pricePerStudentPln;

  const OskCompetitorTier({
    required this.label,
    required this.shortLabel,
    required this.pricePerStudentPln,
  });
}

/// Wariant rozliczenia Platformy Nauka Jazdy OSK.
enum OskOurPricingPlan {
  schoolSubscription(
    label: 'Abonament Szkoły 149 zł/mies. (bez limitu kursantów)',
    shortLabel: 'Abonament 149 zł/mies.',
  ),
  codePackage(
    label: 'Pakiet Kodów 9,90 zł/os.',
    shortLabel: 'Pakiet Kodów 9,90 zł/os.',
  );

  final String label;
  final String shortLabel;

  const OskOurPricingPlan({
    required this.label,
    required this.shortLabel,
  });
}

/// Wynik kalkulacji oszczędności rocznych dla szkoły jazdy (OSK).
@immutable
class OskB2bSavingsQuote {
  final int monthlyStudents;
  final OskCompetitorTier competitorTier;
  final OskOurPricingPlan pricingPlan;
  final int competitorAnnualCostPln;
  final int ourAnnualCostPln;
  final int annualSavingsPln;

  const OskB2bSavingsQuote({
    required this.monthlyStudents,
    required this.competitorTier,
    required this.pricingPlan,
    required this.competitorAnnualCostPln,
    required this.ourAnnualCostPln,
    required this.annualSavingsPln,
  });

  /// Wylicza roczne koszty oraz czystą oszczędność szkoły jazdy.
  factory OskB2bSavingsQuote.calculate({
    required int monthlyStudents,
    required OskCompetitorTier competitorTier,
    OskOurPricingPlan pricingPlan = OskOurPricingPlan.schoolSubscription,
  }) {
    final int clampedStudents = monthlyStudents.clamp(10, 200);
    final int competitorAnnual =
        clampedStudents * 12 * competitorTier.pricePerStudentPln;
    final int ourAnnual = switch (pricingPlan) {
      OskOurPricingPlan.schoolSubscription => 149 * 12,
      OskOurPricingPlan.codePackage =>
        (clampedStudents * 12 * 9.90).round(),
    };
    final int savings = competitorAnnual - ourAnnual;

    return OskB2bSavingsQuote(
      monthlyStudents: clampedStudents,
      competitorTier: competitorTier,
      pricingPlan: pricingPlan,
      competitorAnnualCostPln: competitorAnnual,
      ourAnnualCostPln: ourAnnual,
      annualSavingsPln: savings,
    );
  }

  /// Formatuje kwotę całkowitą w złotych z polskim separatorem tysięcy (np. `13 500`).
  static String formatPlnNumber(int amount) {
    final bool negative = amount < 0;
    final String digits = amount.abs().toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final int remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[i]);
    }
    return negative ? '-$buffer' : buffer.toString();
  }

  String get formattedCompetitorAnnual =>
      '${formatPlnNumber(competitorAnnualCostPln)} zł / rok';

  String get formattedOurAnnual =>
      '${formatPlnNumber(ourAnnualCostPln)} zł / rok';

  String get formattedSavingsHeadline {
    final String sign = annualSavingsPln >= 0 ? '+' : '';
    return '$sign${formatPlnNumber(annualSavingsPln)} zł zostaje w kieszeni OSK każdego roku!';
  }
}

/// Wiersz tabeli porównawczej „Dlaczego Szkoły Jazdy Przechodzą do Nas”.
@immutable
class OskB2bComparisonRow {
  final String featureTitle;
  final String legacySystemsText;
  final String ourPlatformText;
  final IconData icon;

  const OskB2bComparisonRow({
    required this.featureTitle,
    required this.legacySystemsText,
    required this.ourPlatformText,
    required this.icon,
  });
}

/// Ekran Prezentacji B2B dla Właścicieli Szkół Jazdy (OSK) wraz z Kalkulatorem Oszczędności,
/// tabelą porównawczą 1:1 oraz 3 ścieżkami natychmiastowego uruchomienia.
class OskB2bSalesPitchDemoScreen extends ConsumerStatefulWidget {
  const OskB2bSalesPitchDemoScreen({super.key});

  static const int minMonthlyStudents = 10;
  static const int maxMonthlyStudents = 200;
  static const int defaultMonthlyStudents = 45;

  static const List<OskB2bComparisonRow> comparisonRows = <OskB2bComparisonRow>[
    OskB2bComparisonRow(
      featureTitle: 'AI Instruktor 24/7 tłumaczący skrzyżowania',
      legacySystemsText: 'Brak — kursant zostaje sam z suchą podstawą prawną.',
      ourPlatformText:
          'W cenie — AI Instruktor tłumaczy każde pytanie, znak i skrzyżowanie 24/7.',
      icon: Icons.auto_awesome_rounded,
    ),
    OskB2bComparisonRow(
      featureTitle:
          'Bramka Top 100 Pułapek podnosząca zdawalność szkoły w rankingu Starostwa',
      legacySystemsText: 'Brak analizy pułapek i błędów konkretnego OSK.',
      ourPlatformText:
          'Dedykowana bramka Top 100 Pułapek WORD + mapa błędów całej szkoły.',
      icon: Icons.trending_up_rounded,
    ),
    OskB2bComparisonRow(
      featureTitle: 'Oficjalne Znaki 1:1 SVG + Tablica Wykładowcy na rzutnik',
      legacySystemsText: 'Pikselowe obrazki bez trybu sali wykładowej.',
      ourPlatformText:
          '359 znaków SVG 1:1 wg Dz.U. + Tryb Wykładowcy 16:9 ze wskaźnikiem laserowym.',
      icon: Icons.present_to_all_rounded,
    ),
    OskB2bComparisonRow(
      featureTitle: '4 języki (PL/UA/EN/DE) w cenie bez dopłat',
      legacySystemsText:
          'Wysokie dopłaty za każdy język obcy lub brak słownika WORD.',
      ourPlatformText:
          'PL / UA / EN / DE + słownik 100 pojęć i komend egzaminacyjnych w cenie.',
      icon: Icons.translate_rounded,
    ),
    OskB2bComparisonRow(
      featureTitle:
          'Protokoły Egzaminu Wewnętrznego A4 i Raport AI dla Instruktora przed 1. jazdą',
      legacySystemsText:
          'Ręczne wypisywanie dokumentów i brak diagnozy przed wyjazdem na miasto.',
      ourPlatformText:
          'Automatyczny Protokół A4 (SHA-256), Teczka Starostwa oraz Raport AI przed 1. jazdą.',
      icon: Icons.description_rounded,
    ),
  ];

  @override
  ConsumerState<OskB2bSalesPitchDemoScreen> createState() =>
      _OskB2bSalesPitchDemoScreenState();
}

class _OskB2bSalesPitchDemoScreenState
    extends ConsumerState<OskB2bSalesPitchDemoScreen> {
  int _monthlyStudents = OskB2bSalesPitchDemoScreen.defaultMonthlyStudents;
  OskCompetitorTier _competitorTier = OskCompetitorTier.traditionalWithBook;
  OskOurPricingPlan _pricingPlan = OskOurPricingPlan.schoolSubscription;

  OskB2bSavingsQuote get _quote => OskB2bSavingsQuote.calculate(
        monthlyStudents: _monthlyStudents,
        competitorTier: _competitorTier,
        pricingPlan: _pricingPlan,
      );

  void _navigateBack() {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/dashboard');
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _launchLiveDemo() {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/osk-admin');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OskAdminPortalScreen(),
      ),
    );
  }

  void _openFreeTrialCodesCreator() {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _OskB2bTrialPackageDialog(
          onOpenPrintCards: (
            OskAdminSchoolProfile school,
            List<OskAdminVoucherRecord> records,
            String schoolPhone,
          ) {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => OskVoucherPrintPreviewScreen(
                  school: school,
                  records: records,
                  initialSchoolPhone: schoolPhone,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openSampleProtocolAndQrDialog() {
    const OskAdminSchoolProfile previewSchool = OskAdminSchoolProfile(
      schoolCode: 'OSK-PODGLAD',
      schoolName: 'Twoja Szkoła Jazdy OSK (Wzór wydruku)',
      registryNumber: '00000000',
      city: 'Twoje miasto',
      address: 'Adres ośrodka szkolenia kierowców',
      leadInstructorName: 'Kierownik OSK',
      wordCenterName: 'WORD',
      accentColorHex: 0xFF2563EB,
    );
    final DateTime now = DateTime.now();
    final List<OskAdminVoucherRecord> sampleVouchers =
        List<OskAdminVoucherRecord>.generate(
      8,
      (int index) => OskAdminVoucherRecord(
        code: OskVoucherService.generateBatchVoucherCode(
          schoolId: 'WZOR',
          sequenceIndex: index + 1,
          category: LicenseCategory.b,
          durationDays: 180,
          salt: 1000 + index,
        ),
        category: 'B',
        durationDays: 180,
        status: OskAdminVoucherStatus.free,
        createdAt: now,
      ),
    );
    final OskExamProtocolDocument sampleProtocol = _buildSampleProtocolDocument(
      schoolName: previewSchool.schoolName,
      schoolCode: previewSchool.schoolCode,
    );

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: <Widget>[
              Icon(Icons.print_rounded, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Przykładowe Dokumenty OSK do Druku A4',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Wybierz gotowy podgląd dokumentu wygenerowanego przez platformę:',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                _SampleDocOptionTile(
                  key: const Key('b2b_sample_protocol_option'),
                  icon: Icons.assignment_turned_in_rounded,
                  accentColor: colors.primary,
                  title: 'Protokół Egzaminu Wewnętrznego A4 + Raport AI',
                  subtitle:
                      '32 pytania egzaminacyjne, podpis SHA-256 i zalecenia AI przed 1. jazdą.',
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OskExamProtocolScreen(
                          document: sampleProtocol,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _SampleDocOptionTile(
                  key: const Key('b2b_sample_qr_cards_option'),
                  icon: Icons.qr_code_2_rounded,
                  accentColor: colors.success,
                  title: 'Arkusz A4 Kart Startowych QR (2×4 = 8 kart)',
                  subtitle:
                      'Gotowe do wycięcia karty dla kursantów z logo OSK i wektorowym kodem QR.',
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OskVoucherPrintPreviewScreen(
                          school: previewSchool,
                          records: sampleVouchers,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
          ],
        );
      },
    );
  }

  OskExamProtocolDocument _buildSampleProtocolDocument({
    required String schoolName,
    required String schoolCode,
  }) {
    final DateTime now = DateTime(2026, 11, 22, 12, 30);
    final List<OskInternalExamQuestionRecord> questionRecords =
        List<OskInternalExamQuestionRecord>.generate(32, (int index) {
      final bool isBasic = index < 20;
      final int points = isBasic
          ? (index % 3 == 0 ? 3 : (index % 2 == 0 ? 2 : 1))
          : (index % 2 == 0 ? 3 : 2);
      final String correct = isBasic
          ? (index % 2 == 0 ? 'T' : 'N')
          : <String>['A', 'B', 'C'][index % 3];
      final bool isMistake = index == 14 || index == 27;
      final String studentAns = isMistake
          ? (isBasic ? (correct == 'T' ? 'N' : 'T') : 'A')
          : correct;
      return OskInternalExamQuestionRecord(
        questionId: 1001 + index,
        officialNumber: 1001 + index,
        officialQuestionCode: 'WORD-2026-${1001 + index}',
        points: points,
        selectedAnswer: studentAns,
        correctAnswer: correct,
        isCorrect: !isMistake,
      );
    });

    final OskInternalExamAttemptRecord attempt = OskInternalExamAttemptRecord(
      attemptId: 'DEMO-PROTO-2026-001',
      attemptedAt: now,
      score: 70,
      maxScore: 74,
      durationSeconds: 1094,
      questions: questionRecords,
    );

    final Map<int, int> completedScores = <int, int>{
      for (int m = 1; m <= 15; m++) m: m % 3 == 0 ? 90 : 100,
    };

    final OskStudentCourseProgress progress = OskStudentCourseProgress(
      studentFullName: 'Jan Kowalski (Przykład)',
      pkkNumber: '12345678901234567890',
      oskSchoolName: schoolName,
      oskAccessCode: '$schoolCode-DEMO',
      moduleQuizBestScores: completedScores,
      activeStudySecondsPerModule: <int, int>{
        for (int m = 1; m <= 15; m++) m: 5400,
      },
      internalExamAttempts: <OskInternalExamAttemptRecord>[attempt],
    );

    return const OskExamProtocolGenerator().generate(
      progress: progress,
      attempt: attempt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          key: const Key('b2b_back_button'),
          tooltip: 'Wróć',
          onPressed: _navigateBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          'Oferta Partnerska dla Szkół Jazdy (OSK)',
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleLarge.copyWith(
            color: colors.textPrimary,
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filled(
              key: const Key('b2b_topbar_live_demo_button'),
              tooltip: PlatformRemoteConfigService.instance.enableB2bDemoPreview
                  ? 'Uruchom Live Demo OSK'
                  : 'Zaloguj się lub zarejestruj swój OSK',
              onPressed: _launchLiveDemo,
              icon: Icon(
                PlatformRemoteConfigService.instance.enableB2bDemoPreview
                    ? Icons.play_arrow_rounded
                    : Icons.admin_panel_settings_rounded,
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool isDesktop = constraints.maxWidth >= 1024;
          final double horizontalPadding = isDesktop ? 32 : 16;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeroBanner(colors, isDesktop),
                    const SizedBox(height: 24),
                    _buildCalculatorSection(
                      colors: colors,
                      isDesktop: isDesktop,
                      animDuration: animDuration,
                    ),
                    const SizedBox(height: 24),
                    _buildComparisonTableSection(colors, isDesktop),
                    const SizedBox(height: 24),
                    _buildCtaSection(colors, isDesktop),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroBanner(AppColorExtension colors, bool isDesktop) {
    return Semantics(
      header: true,
      child: Container(
        key: const Key('b2b_hero_banner'),
        padding: EdgeInsets.all(isDesktop ? 32 : 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              colors.primary,
              AppColors.secondaryDark,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.primary.withValues(alpha: 0.24),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                'OFERTA PARTNERSKA DLA WŁAŚCICIELI I KIEROWNIKÓW OSK',
                style: AppTypography.labelMedium.copyWith(
                  color: Colors.white,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Zastąp przestarzałe płyty i drogie kody nowoczesną Platformą OSK z AI Instruktorem (Laptop + iPhone + Android)',
              style: (isDesktop
                      ? AppTypography.displayMedium
                      : AppTypography.headlineLarge)
                  .copyWith(
                color: Colors.white,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Kompletny ekosystem dla Twojej szkoły jazdy: 30-godzinny e-learning z nadzorem czasu art. 23, oficjalna baza 3 549 pytań WORD 2026, 359 znaków SVG 1:1, Tablica Wykładowcy na rzutnik, Panel Kierownika i Teczka Kontrolna dla Starostwa.',
              style: AppTypography.bodyLarge.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            const Wrap(
              spacing: 12,
              runSpacing: 10,
              children: <Widget>[
                _HeroMetricChip(
                  icon: Icons.bolt_rounded,
                  label: 'Wdrożenie w 60 sekund',
                ),
                _HeroMetricChip(
                  icon: Icons.verified_rounded,
                  label: '3 549 pytań WORD 2026',
                ),
                _HeroMetricChip(
                  icon: Icons.language_rounded,
                  label: 'PL / UA / EN / DE w cenie',
                ),
                _HeroMetricChip(
                  icon: Icons.qr_code_2_rounded,
                  label: 'Druk kart QR i protokołów A4',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatorSection({
    required AppColorExtension colors,
    required bool isDesktop,
    required Duration animDuration,
  }) {
    final OskB2bSavingsQuote quote = _quote;

    final Widget controlsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Kalkulator Oszczędności Twojej Szkoły Jazdy',
          style: AppTypography.headlineSmall.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Policz w 5 sekund, ile tysięcy złotych rocznie zostaje w budżecie OSK po przejściu na naszą platformę.',
          style: AppTypography.bodyMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            Text(
              'Ilu kursantów miesięcznie szkoli Twój OSK?',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            Container(
              key: const Key('b2b_students_count_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$_monthlyStudents kursantów / mies.',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            IconButton.outlined(
              key: const Key('b2b_students_decrement_button'),
              tooltip: 'Zmniejsz liczbę kursantów',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _monthlyStudents >
                      OskB2bSalesPitchDemoScreen.minMonthlyStudents
                  ? () => setState(() => _monthlyStudents -= 1)
                  : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            Expanded(
              child: Semantics(
                label: 'Suwak liczby kursantów miesięcznie',
                value: '$_monthlyStudents kursantów',
                child: Slider(
                  key: const Key('b2b_students_slider'),
                  value: _monthlyStudents.toDouble(),
                  min: OskB2bSalesPitchDemoScreen.minMonthlyStudents.toDouble(),
                  max: OskB2bSalesPitchDemoScreen.maxMonthlyStudents.toDouble(),
                  divisions: OskB2bSalesPitchDemoScreen.maxMonthlyStudents -
                      OskB2bSalesPitchDemoScreen.minMonthlyStudents,
                  label: '$_monthlyStudents / mies.',
                  onChanged: (double value) {
                    setState(() {
                      _monthlyStudents = value.round();
                    });
                  },
                ),
              ),
            ),
            IconButton.outlined(
              key: const Key('b2b_students_increment_button'),
              tooltip: 'Zwiększ liczbę kursantów',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _monthlyStudents <
                      OskB2bSalesPitchDemoScreen.maxMonthlyStudents
                  ? () => setState(() => _monthlyStudents += 1)
                  : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                '10 / mies.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            Flexible(
              child: Text(
                '200 / mies.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Obecny dostawca szkoły jazdy:',
          style: AppTypography.titleSmall.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: OskCompetitorTier.values.map((OskCompetitorTier tier) {
            final bool selected = _competitorTier == tier;
            return ChoiceChip(
              key: Key('b2b_competitor_${tier.name}'),
              selected: selected,
              showCheckmark: true,
              labelPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              label: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isDesktop ? 480 : 210,
                ),
                child: Text(
                  tier.label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              onSelected: (_) {
                setState(() => _competitorTier = tier);
              },
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: 18),
        Text(
          'Rozliczenie w Nauka Jazdy OSK:',
          style: AppTypography.titleSmall.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: OskOurPricingPlan.values.map((OskOurPricingPlan plan) {
            final bool selected = _pricingPlan == plan;
            return ChoiceChip(
              key: Key('b2b_plan_${plan.name}'),
              selected: selected,
              showCheckmark: true,
              labelPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              label: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isDesktop ? 480 : 210,
                ),
                child: Text(
                  plan.label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              onSelected: (_) {
                setState(() => _pricingPlan = plan);
              },
            );
          }).toList(growable: false),
        ),
      ],
    );

    final Widget resultsColumn = AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.successSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.success.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CostSummaryRow(
            key: const Key('b2b_competitor_annual_cost'),
            label: 'Koszt u konkurencji rocznie:',
            value: quote.formattedCompetitorAnnual,
            valueColor: colors.error,
            isStrikethrough: true,
          ),
          const SizedBox(height: 14),
          _CostSummaryRow(
            key: const Key('b2b_our_annual_cost'),
            label:
                'Koszt w Nauka Jazdy OSK (Pakiet Kodów 9,90 zł lub Abonament Szkoły 149 zł/mies.):',
            value: quote.formattedOurAnnual,
            valueColor: colors.textPrimary,
          ),
          const SizedBox(height: 18),
          Divider(color: colors.success.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            '💰 Czysta oszczędność Twojej Szkoły Jazdy:',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: animDuration,
            child: Text(
              quote.formattedSavingsHeadline,
              key: ValueKey<String>(
                'savings_${quote.annualSavingsPln}',
              ),
              style: (isDesktop
                      ? AppTypography.displaySmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                color: colors.success,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Kalkulacja dla $_monthlyStudents kursantów/mies. (${_monthlyStudents * 12} osób/rok) przy stawce ${_competitorTier.pricePerStudentPln} zł/os. u obecnego dostawcy.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );

    return Container(
      key: const Key('b2b_calculator_card'),
      padding: EdgeInsets.all(isDesktop ? 28 : 18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 6, child: controlsColumn),
                const SizedBox(width: 28),
                Expanded(flex: 5, child: resultsColumn),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                controlsColumn,
                const SizedBox(height: 20),
                resultsColumn,
              ],
            ),
    );
  }

  Widget _buildComparisonTableSection(
    AppColorExtension colors,
    bool isDesktop,
  ) {
    return Container(
      key: const Key('b2b_comparison_section'),
      padding: EdgeInsets.all(isDesktop ? 28 : 18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Dlaczego Szkoły Jazdy Przechodzą do Nas',
                    style: AppTypography.headlineSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Porównanie 1:1 ze starymi systemami płytowymi i tradycyjnymi portalami z kodami.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const Key('b2b_open_live_comparison_btn'),
                onPressed: () => showOskCompetitorLiveComparisonModal(context),
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: const Text('▶ Porównywarka na żywo (5 scenariuszy)'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(220, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (isDesktop)
            _buildDesktopComparisonTable(colors)
          else
            _buildMobileComparisonCards(colors),
        ],
      ),
    );
  }

  Widget _buildDesktopComparisonTable(AppColorExtension colors) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Container(
            color: colors.surfaceElevated,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: Text(
                    'Funkcja Platformy',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Stare systemy na rynku',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Nauka Jazdy OSK 2026',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0;
              i < OskB2bSalesPitchDemoScreen.comparisonRows.length;
              i++)
            _buildDesktopComparisonRow(
              colors: colors,
              row: OskB2bSalesPitchDemoScreen.comparisonRows[i],
              isEven: i.isEven,
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopComparisonRow({
    required AppColorExtension colors,
    required OskB2bComparisonRow row,
    required bool isEven,
  }) {
    return Container(
      color: isEven ? colors.card : colors.background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(row.icon, size: 20, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    row.featureTitle,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.close_rounded, size: 18, color: colors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    row.legacySystemsText,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.check_circle_rounded,
                    size: 18, color: colors.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    row.ourPlatformText,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileComparisonCards(AppColorExtension colors) {
    return Column(
      children: OskB2bSalesPitchDemoScreen.comparisonRows
          .map((OskB2bComparisonRow row) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(row.icon, size: 20, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      row.featureTitle,
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.close_rounded, size: 16, color: colors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Stare systemy: ${row.legacySystemsText}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.check_circle_rounded,
                      size: 16, color: colors.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Nauka Jazdy OSK: ${row.ourPlatformText}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildCtaSection(AppColorExtension colors, bool isDesktop) {
    return Container(
      key: const Key('b2b_cta_section'),
      padding: EdgeInsets.all(isDesktop ? 28 : 18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Przetestuj Platformę w Swojej Szkole Jazdy Teraz',
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bez umowy i zobowiązań — uruchom panel na żywo, wygeneruj 10 kodów startowych PRO lub zobacz gotowe wydruki A4.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 56,
            child: FilledButton(
              key: const Key('b2b_cta_live_demo'),
              onPressed: _launchLiveDemo,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                PlatformRemoteConfigService.instance.enableB2bDemoPreview
                    ? '▶ Uruchom Na Żywo Panel Kierownika OSK (Podgląd B2B)'
                    : '▶ Zaloguj się lub Zarejestruj swój OSK w Panelu',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isDesktop)
            Row(
              children: <Widget>[
                Expanded(child: _buildSecondaryTrialButton(colors)),
                const SizedBox(width: 12),
                Expanded(child: _buildSecondaryProtocolQrButton(colors)),
              ],
            )
          else ...<Widget>[
            _buildSecondaryTrialButton(colors),
            const SizedBox(height: 12),
            _buildSecondaryProtocolQrButton(colors),
          ],
        ],
      ),
    );
  }

  Widget _buildSecondaryTrialButton(AppColorExtension colors) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        key: const Key('b2b_cta_free_trial_codes'),
        onPressed: _openFreeTrialCodesCreator,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.success,
          side: BorderSide(color: colors.success, width: 1.5),
          backgroundColor: colors.successSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          '🎁 Wygeneruj 10 Darmowych Kodów Startowych PRO dla Swojej Szkoły',
          textAlign: TextAlign.center,
          style: AppTypography.titleSmall.copyWith(
            color: colors.success,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryProtocolQrButton(AppColorExtension colors) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        key: const Key('b2b_cta_sample_protocol_qr'),
        onPressed: _openSampleProtocolAndQrDialog,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          side: BorderSide(color: colors.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          '🖨️ Zobacz Przykładowy Protokół Egzaminu Wewnętrznego A4 i Karty QR',
          textAlign: TextAlign.center,
          style: AppTypography.titleSmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _HeroMetricChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroMetricChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelLarge.copyWith(
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CostSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool isStrikethrough;

  const _CostSummaryRow({
    super.key,
    required this.label,
    required this.value,
    required this.valueColor,
    this.isStrikethrough = false,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.headlineSmall.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w800,
            decoration: isStrikethrough ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}

class _SampleDocOptionTile extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SampleDocOptionTile({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Kreator pakietu próbnego 10 darmowych kodów startowych PRO dla OSK.
class _OskB2bTrialPackageDialog extends ConsumerStatefulWidget {
  final void Function(
    OskAdminSchoolProfile school,
    List<OskAdminVoucherRecord> records,
    String schoolPhone,
  ) onOpenPrintCards;

  const _OskB2bTrialPackageDialog({
    required this.onOpenPrintCards,
  });

  @override
  ConsumerState<_OskB2bTrialPackageDialog> createState() =>
      _OskB2bTrialPackageDialogState();
}

class _OskB2bTrialPackageDialogState
    extends ConsumerState<_OskB2bTrialPackageDialog> {
  final TextEditingController _schoolNameController = TextEditingController(
    text: 'OSK Twoja Szkoła Jazdy',
  );
  final TextEditingController _phoneController = TextEditingController(
    text: '+48 500 600 700',
  );
  String _selectedCategory = 'B';
  List<OskAdminVoucherRecord>? _generatedRecords;
  OskAdminSchoolProfile? _generatedSchool;

  @override
  void dispose() {
    _schoolNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _generate10FreeCodes() {
    final String rawName = _schoolNameController.text.trim();
    final String schoolName =
        rawName.isEmpty ? 'OSK Szkoła Partnerska' : rawName;
    final String schoolCode =
        OskAdminStateService.normalizeSchoolShortCode(schoolName);

    final OskInstructorAuthController notifier =
        ref.read(oskAdminStateProvider.notifier);
    final List<OskAdminVoucherRecord> batch = notifier.generateStudentVouchers(
      count: 10,
      category: _selectedCategory,
      durationDays: 90,
      groupName: 'Pakiet Startowy PRO ($schoolCode)',
    );

    final OskAdminSchoolProfile profile =
        OskAdminState.initial().school.copyWith(
              schoolName: schoolName,
              schoolCode: schoolCode,
            );

    setState(() {
      _generatedRecords = batch;
      _generatedSchool = profile;
    });
  }

  Future<void> _copyAllCodes() async {
    final List<OskAdminVoucherRecord>? records = _generatedRecords;
    if (records == null || records.isEmpty) return;
    final String payload =
        records.map((OskAdminVoucherRecord r) => r.code).join('\n');
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Skopiowano ${records.length} kodów startowych PRO.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final List<OskAdminVoucherRecord>? records = _generatedRecords;

    return AlertDialog(
      key: const Key('b2b_trial_package_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: <Widget>[
          Icon(Icons.card_giftcard_rounded, color: colors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Kreator 10 Darmowych Kodów Startowych PRO',
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (records == null) ...<Widget>[
                Text(
                  'Wpisz nazwę swojej szkoły jazdy, aby wygenerować paczkę 10 aktywnych kodów startowych PRO (ważnych 90 dni) gotowych do przekazania kursantom.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('b2b_trial_school_name_input'),
                  controller: _schoolNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nazwa Twojej Szkoły Jazdy (OSK)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('b2b_trial_school_phone_input'),
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Telefon kontaktowy na karty QR',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Kategoria prawa jazdy:',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: <String>['B', 'A', 'C', 'D', 'T'].map((String c) {
                    return ChoiceChip(
                      key: Key('b2b_trial_cat_$c'),
                      label: Text('Kat. $c'),
                      selected: _selectedCategory == c,
                      onSelected: (_) {
                        setState(() => _selectedCategory = c);
                      },
                    );
                  }).toList(growable: false),
                ),
              ] else ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.success.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'Wygenerowano ${records.length} darmowych kodów PRO (Kat. $_selectedCategory, 90 dni) dla ${_generatedSchool?.schoolName}.',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.success,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('b2b_trial_generated_codes_list'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: records
                        .asMap()
                        .entries
                        .map((MapEntry<int, OskAdminVoucherRecord> entry) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${entry.key + 1}. ${entry.value.code}',
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Zamknij'),
        ),
        if (records == null)
          FilledButton.icon(
            key: const Key('b2b_trial_generate_submit_button'),
            onPressed: _generate10FreeCodes,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Generuj 10 Kodów PRO'),
          )
        else ...<Widget>[
          OutlinedButton.icon(
            key: const Key('b2b_trial_copy_all_button'),
            onPressed: _copyAllCodes,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Kopiuj wszystkie'),
          ),
          FilledButton.icon(
            key: const Key('b2b_trial_open_qr_cards_button'),
            onPressed: () {
              final OskAdminSchoolProfile? school = _generatedSchool;
              if (school != null) {
                final String phone = _phoneController.text.trim().isEmpty
                    ? '+48 500 600 700'
                    : _phoneController.text.trim();
                widget.onOpenPrintCards(school, records, phone);
              }
            },
            icon: const Icon(Icons.qr_code_2_rounded, size: 18),
            label: const Text('Drukuj Karty QR A4'),
          ),
        ],
      ],
    );
  }
}
