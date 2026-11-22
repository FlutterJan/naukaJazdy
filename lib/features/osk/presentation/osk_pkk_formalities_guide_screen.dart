import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Model pojedynczego kroku formalnego na ścieżce PKK 2026.
@immutable
class OskPkkFormalStep {
  final int stepNumber;
  final String id;
  final String title;
  final String subtitle;
  final String costLabel;
  final String durationLabel;
  final String legalBasis;
  final List<String> details;
  final String tipText;
  final IconData icon;

  const OskPkkFormalStep({
    required this.stepNumber,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.costLabel,
    required this.durationLabel,
    required this.legalBasis,
    required this.details,
    required this.tipText,
    required this.icon,
  });
}

/// Model szybkiego FAQ odpowiadającego na najczęstsze telefony do biura OSK.
@immutable
class OskPkkFaqItem {
  final String id;
  final String question;
  final String answer;
  final int relatedStepNumber;

  const OskPkkFaqItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.relatedStepNumber,
  });
}

/// Kompletny katalog 7 kroków formalnych PKK 2026 oraz FAQ biura OSK.
class OskPkkFormalitiesCatalog {
  OskPkkFormalitiesCatalog._();

  static const String storageKey = 'osk_pkk_formalities_checklist_v1';

  static const List<OskPkkFormalStep> steps = <OskPkkFormalStep>[
    OskPkkFormalStep(
      stepNumber: 1,
      id: 'step_1_medical',
      title: 'Orzeczenie lekarskie o braku przeciwwskazań do kierowania pojazdem',
      subtitle: 'Badanie u lekarza uprawnionego do badań kierowców',
      costLabel: '200 zł',
      durationLabel: '15–30 min (od ręki)',
      legalBasis:
          'Art. 75 ustawy o kierujących pojazdami + Rozporządzenie MZ (stawka ustawowa 200 zł)',
      details: <String>[
        'Ustawowa cena badania lekarskiego dla kandydata na kierowcę wynosi 200 zł.',
        'Zakres badania obejmuje: wzrok (ostrość, pole widzenia, rozpoznawanie barw, widzenie zmierzchowe), słuch, równowagę i układ nerwowy oraz poziom cukru (badanie glikemii).',
        'Jeśli nosisz okulary lub soczewki, zabierz je na badanie — lekarz wpisze odpowiedni kod ograniczenia (np. 01.01 lub 01.06).',
      ],
      tipText:
          'Orzeczenie lekarskie jest ważne maksymalnie przez 15 lat (lub krócej, jeśli lekarz wskaże termin kolejnego badania).',
      icon: Icons.medical_services_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 2,
      id: 'step_2_photo_consent',
      title: 'Zdjęcie biometryczne 35 × 45 mm (+ zgoda rodziców przed 18. r.ż.)',
      subtitle: 'Aktualna kolorowa fotografia do prawa jazdy oraz ewentualna zgoda opiekuna',
      costLabel: 'ok. 35–50 zł',
      durationLabel: 'Od ręki u fotografa',
      legalBasis:
          'Rozporządzenie MI w sprawie wydawania dokumentów + art. 21 ust. 2 ustawy (kurs 3 mies. przed 18. urodzinami)',
      details: <String>[
        'Wymiary fotografii: dokładnie 35 × 45 mm, kolorowa, ostra, na jasnym tle, na wprost, wykonana nie wcześniej niż 6 miesięcy przed złożeniem wniosku.',
        'Osoba rozpoczynająca kurs kat. B na 3 miesiące przed 18. urodzinami (od 17 lat i 9 miesięcy) musi dołączyć pisemną zgodę rodziców lub opiekunów prawnych.',
        'Zgodę podpisuje się przy urzędniku w Wydziale Komunikacji albo z poświadczeniem podpisu.',
      ],
      tipText:
          'Poproś fotografa o „zdjęcie do prawa jazdy 35×45 mm na wprost” — zdjęcie profilowe z dawnych lat nie jest już akceptowane.',
      icon: Icons.photo_camera_front_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 3,
      id: 'step_3_pkk_number',
      title: 'Wyrobienie numeru PKK w Wydziale Komunikacji lub przez ePUAP',
      subtitle: 'Profil Kandydata na Kierowcę — indywidualny 20-cyfrowy numer',
      costLabel: '0 zł (bezpłatnie)',
      durationLabel: 'Od ręki lub do 2 dni roboczych',
      legalBasis:
          'Art. 10 ust. 1 i 3 ustawy o kierujących pojazdami (Wydział Komunikacji Starostwa / Urzędu Miasta / ePUAP)',
      details: <String>[
        'Złóż wniosek w Wydziale Komunikacji Starostwa Powiatowego lub Urzędu Miasta właściwego dla miejsca zamieszkania — albo online przez ePUAP (gov.pl).',
        'Do wniosku dołącz: orzeczenie lekarskie, zdjęcie 35 × 45 mm, dowód osobisty/paszport/mDowód (oraz zgodę rodzica, jeśli nie masz 18 lat).',
        'Wydanie numeru PKK jest całkowicie bezpłatne (0 zł). W urzędzie otrzymasz 20-cyfrowy numer PKK od ręki, a przez ePUAP do 2 dni roboczych.',
      ],
      tipText:
          'Zapisz 20-cyfrowy numer PKK w profilu kursanta — przekażesz go swojemu OSK przy zapisie na kurs.',
      icon: Icons.badge_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 4,
      id: 'step_4_osk_theory',
      title:
          'Zapis do OSK, przekazanie PKK, 30h teorii + 4h pierwszej pomocy + Egzamin Wewnętrzny Teoretyczny',
      subtitle: 'Część teoretyczna połączona ze statusem OskCourseRoadmapScreen',
      costLabel: 'W cenie kursu OSK',
      durationLabel: '30h teorii + 4h RKO',
      legalBasis:
          'Art. 23 ustawy o kierujących pojazdami + Rozporządzenie w sprawie szkolenia osób ubiegających się o uprawnienia',
      details: <String>[
        'Przekaż 20-cyfrowy numer PKK oraz numer PESEL do biura szkoły jazdy (OSK pobierze Twój profil do systemu).',
        'Ukończ obowiązkowe 30 godzin lekcyjnych teorii (15 modułów e-wykładów) oraz 4 godziny zajęć z pierwszej pomocy przedmedycznej.',
        'Zdaj Oficjalny Egzamin Wewnętrzny Teoretyczny OSK (min. 68 / 74 pkt), aby odblokować „Przepustkę do Auta”.',
      ],
      tipText:
          'Twój postęp wykładów i egzaminu wewnętrznego w aplikacji automatycznie synchronizuje się z tym krokiem.',
      icon: Icons.school_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 5,
      id: 'step_5_practical_and_close_pkk',
      title:
          '30h jazd praktycznych + Egzamin Wewnętrzny Praktyczny i aktualizacja PKK przez kierownika OSK',
      subtitle: 'Dopiero po zamknięciu PKK przez szkołę zapiszesz się na egzamin w WORD',
      costLabel: 'W cenie kursu OSK',
      durationLabel: '30h zegarowych jazd',
      legalBasis:
          'Art. 27 ust. 1 i 4 ustawy o kierujących pojazdami — aktualizacja profilu PKK po ukończeniu szkolenia',
      details: <String>[
        'Zrealizuj minimum 30 godzin zegarowych jazd praktycznych (kat. B) na placu manewrowym i w ruchu drogowym oraz zdaj Egzamin Wewnętrzny Praktyczny.',
        'Po pozytywnym egzaminie wewnętrznym kierownik OSK wprowadza informację o ukończeniu szkolenia i zamyka/aktualizuje Twój profil PKK w systemie.',
        'UWAGA: Dopiero po aktualizacji PKK przez OSK profil odblokowuje się w systemie Info-Car i umożliwia rezerwację terminu w WORD!',
      ],
      tipText:
          'Jeśli Info-Car pokazuje komunikat o braku ukończonego szkolenia, skontaktuj się z biurem OSK, aby kierownik zaktualizował PKK.',
      icon: Icons.directions_car_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 6,
      id: 'step_6_word_exam',
      title: 'Zapis na egzamin państwowy w WORD (stacjonarnie lub w Info-Car)',
      subtitle: 'Rezerwacja terminu teorii i praktyki oraz dokumenty na egzamin',
      costLabel: 'Teoria: 55 zł · Praktyka: 222 zł',
      durationLabel: 'Teoria 25 min · Praktyka ~40 min',
      legalBasis:
          'Art. 56a ustawy o kierujących pojazdami + uchwały sejmików województw (stawki egzaminacyjne WORD 2026)',
      details: <String>[
        'Zapisz się przez portal info-car.pl (podając numer PKK i PESEL) lub osobiście w Biurze Obsługi Klienta WORD.',
        'Aktualne opłaty egzaminacyjne kat. B: część teoretyczna ok. 50–55 zł (najczęściej 55 zł), część praktyczna ok. 200–222 zł (najczęściej 222 zł).',
        'Co zabrać na egzamin do WORD: ważny dowód osobisty, paszport albo mDowód w aplikacji mObywatel (oraz okulary/soczewki, jeśli są wymagane w orzeczeniu).',
      ],
      tipText:
          'mDowód w aplikacji mObywatel jest w pełni honorowany podczas weryfikacji tożsamości przed egzaminem w WORD.',
      icon: Icons.fact_check_outlined,
    ),
    OskPkkFormalStep(
      stepNumber: 7,
      id: 'step_7_mobywatel_plastic',
      title:
          'Tymczasowe Elektroniczne Prawo Jazdy w mObywatelu + opłata 100,50 zł za plastik',
      subtitle: 'Natychmiastowe uprawnienia po zdanym egzaminie i odbiór dokumentu w Starostwie',
      costLabel: '100,50 zł (wydanie plastiku)',
      durationLabel: 'mObywatel: od razu · Plastik: ~7–14 dni',
      legalBasis:
          'Ustawa o aplikacji mObywatel (Tymczasowe Prawo Jazdy na 30 dni) + opłata za wydanie dokumentu 100,50 zł',
      details: <String>[
        'Tymczasowe Elektroniczne Prawo Jazdy w aplikacji mObywatel pojawia się natychmiast po zatwierdzeniu wyniku pozytywnego przez egzaminatora WORD w systemie!',
        'Tymczasowe prawo jazdy w mObywatelu uprawnia do legalnego kierowania pojazdem na terenie Polski przez 30 dni od dnia zdania egzaminu.',
        'Opłać 100,50 zł w Starostwie / Urzędzie Miasta (lub online w Info-Car) za wydanie plastikowego prawa jazdy — dokument będzie gotowy zwykle w 7–14 dni roboczych.',
      ],
      tipText:
          'Status produkcji plastikowego dokumentu sprawdzisz online na info-car.pl po numerze PESEL i PKK.',
      icon: Icons.phone_android_outlined,
    ),
  ];

  static const List<OskPkkFaqItem> faqItems = <OskPkkFaqItem>[
    OskPkkFaqItem(
      id: 'faq_pkk',
      question: 'Skąd wziąć numer PKK?',
      answer:
          'Numer PKK (20 cyfr) wydaje bezpłatnie (0 zł) Wydział Komunikacji Starostwa Powiatowego lub Urzędu Miasta właściwy dla miejsca zamieszkania — od ręki na miejscu lub do 2 dni roboczych przez ePUAP. Potrzebujesz orzeczenia lekarskiego i zdjęcia 35 × 45 mm.',
      relatedStepNumber: 3,
    ),
    OskPkkFaqItem(
      id: 'faq_doctor',
      question: 'Ile kosztuje lekarz?',
      answer:
          'Ustawowa cena badania lekarskiego dla kandydata na kierowcę wynosi 200 zł. Badanie obejmuje wzrok, słuch, równowagę oraz pomiar poziomu cukru.',
      relatedStepNumber: 1,
    ),
    OskPkkFaqItem(
      id: 'faq_infocar',
      question: 'Kiedy mój profil PKK odblokuje się w Info-Car?',
      answer:
          'Profil PKK odblokuje się do zapisu na egzamin państwowy w Info-Car dopiero po ukończeniu 30h teorii, 30h jazd praktycznych, zdaniu egzaminu wewnętrznego i zaktualizowaniu (zamknięciu) PKK przez kierownika OSK.',
      relatedStepNumber: 5,
    ),
    OskPkkFaqItem(
      id: 'faq_mobywatel',
      question: 'Kiedy pojawi się tymczasowe prawo jazdy w mObywatelu?',
      answer:
          'Natychmiast po zatwierdzeniu pozytywnego wyniku egzaminu praktycznego przez egzaminatora WORD w systemie teleinformatycznym. Ważne jest przez 30 dni w Polsce, a plastikowy dokument odbierzesz po opłaceniu 100,50 zł.',
      relatedStepNumber: 7,
    ),
  ];
}

/// Interaktywny Przewodnik Formalności PKK Krok po Kroku („Od Zera do Odbioru Prawa Jazdy w mObywatelu – Przewodnik PKK 2026”).
class OskPkkFormalitiesGuideScreen extends ConsumerStatefulWidget {
  final SharedPreferences? prefsOverride;
  final OskCourseRepository? courseRepository;
  final DrivingLessonsRepository? drivingLessonsRepository;

  const OskPkkFormalitiesGuideScreen({
    super.key,
    this.prefsOverride,
    this.courseRepository,
    this.drivingLessonsRepository,
  });

  @override
  ConsumerState<OskPkkFormalitiesGuideScreen> createState() =>
      _OskPkkFormalitiesGuideScreenState();
}

class _OskPkkFormalitiesGuideScreenState
    extends ConsumerState<OskPkkFormalitiesGuideScreen> {
  late final OskCourseRepository _courseRepo;
  late final DrivingLessonsRepository _lessonsRepo;
  SharedPreferences? _prefs;
  Set<String> _completedStepIds = <String>{};
  int? _expandedStepNumber = 1;
  String? _selectedFaqId = OskPkkFormalitiesCatalog.faqItems.first.id;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _courseRepo = widget.courseRepository ?? OskCourseRepository.instance;
    _lessonsRepo =
        widget.drivingLessonsRepository ?? DrivingLessonsRepository.instance;
    _courseRepo.setCurriculum(
      OskCourseCurriculumCatalog.fullCategoryBCurriculum,
    );
    _initStateAsync();
  }

  Future<void> _initStateAsync() async {
    final SharedPreferences? injected = widget.prefsOverride;
    final SharedPreferences resolvedPrefs =
        injected ?? await SharedPreferences.getInstance();

    if (!_courseRepo.isInitialized) {
      await _courseRepo.ensureInitialized(prefs: resolvedPrefs);
    } else if (injected != null) {
      _courseRepo.syncFromPrefs(resolvedPrefs);
    }

    if (!_lessonsRepo.isInitialized) {
      await _lessonsRepo.ensureInitialized(prefs: resolvedPrefs);
    } else if (injected != null) {
      _lessonsRepo.syncFromPrefs(resolvedPrefs);
    }

    final Set<String> loaded = _loadCompletedSteps(resolvedPrefs);

    if (!mounted) return;
    setState(() {
      _prefs = resolvedPrefs;
      _completedStepIds = loaded;
      _isLoading = false;
    });
  }

  Set<String> _loadCompletedSteps(SharedPreferences prefs) {
    final String? raw = prefs.getString(OskPkkFormalitiesCatalog.storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return <String>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toSet();
      }
    } catch (_) {
      // Ignorujemy uszkodzony zapis i zaczynamy od pustej listy.
    }
    return <String>{};
  }

  Future<void> _persistCompletedSteps(Set<String> ids) async {
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(
      OskPkkFormalitiesCatalog.storageKey,
      jsonEncode(ids.toList()..sort()),
    );
  }

  Future<void> _toggleStep(OskPkkFormalStep step) async {
    HapticService.selectionClick();
    final Set<String> next = Set<String>.from(_completedStepIds);
    final bool nowChecked;
    if (next.contains(step.id)) {
      next.remove(step.id);
      nowChecked = false;
    } else {
      next.add(step.id);
      nowChecked = true;
    }

    setState(() {
      _completedStepIds = next;
      if (nowChecked && step.stepNumber < OskPkkFormalitiesCatalog.steps.length) {
        _expandedStepNumber = step.stepNumber + 1;
      }
    });
    await _persistCompletedSteps(next);
  }

  Future<void> _resetChecklist() async {
    HapticService.lightImpact();
    setState(() {
      _completedStepIds = <String>{};
      _expandedStepNumber = 1;
    });
    await _persistCompletedSteps(<String>{});
  }

  void _navigateToRoute(String route) {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return ValueListenableBuilder<OskStudentCourseProgress>(
      valueListenable: _courseRepo.progressNotifier,
      builder: (context, courseProgress, _) {
        final int completedCount = _completedStepIds.length;
        final int totalCount = OskPkkFormalitiesCatalog.steps.length;
        final double progressRatio =
            totalCount == 0 ? 0.0 : completedCount / totalCount;

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.card,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Przewodnik PKK 2026',
              style: AppTypography.titleLarge,
            ),
            actions: <Widget>[
              if (completedCount > 0)
                TextButton.icon(
                  key: const Key('pkk_reset_checklist_button'),
                  onPressed: _resetChecklist,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Resetuj'),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: FocusTraversalGroup(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 28 : 16,
                      vertical: 20,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1320),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildHeroHeader(
                              colors: colors,
                              completedCount: completedCount,
                              totalCount: totalCount,
                              progressRatio: progressRatio,
                              courseProgress: courseProgress,
                              animDuration: animDuration,
                            ),
                            const SizedBox(height: 20),
                            if (isDesktop)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    flex: 7,
                                    child: _buildTimelineSteps(
                                      colors: colors,
                                      courseProgress: courseProgress,
                                      animDuration: animDuration,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        _buildCourseSyncSummaryCard(
                                          colors: colors,
                                          courseProgress: courseProgress,
                                        ),
                                        const SizedBox(height: 16),
                                        _buildCostsSummaryCard(colors: colors),
                                        const SizedBox(height: 16),
                                        _buildFaqCard(
                                          colors: colors,
                                          animDuration: animDuration,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            else ...<Widget>[
                              _buildCourseSyncSummaryCard(
                                colors: colors,
                                courseProgress: courseProgress,
                              ),
                              const SizedBox(height: 16),
                              _buildTimelineSteps(
                                colors: colors,
                                courseProgress: courseProgress,
                                animDuration: animDuration,
                              ),
                              const SizedBox(height: 16),
                              _buildCostsSummaryCard(colors: colors),
                              const SizedBox(height: 16),
                              _buildFaqCard(
                                colors: colors,
                                animDuration: animDuration,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildHeroHeader({
    required AppColorExtension colors,
    required int completedCount,
    required int totalCount,
    required double progressRatio,
    required OskStudentCourseProgress courseProgress,
    required Duration animDuration,
  }) {
    final String pkk = courseProgress.pkkNumber.trim();
    final bool hasPkk = pkk.isNotEmpty;

    return Container(
      key: const Key('pkk_hero_header'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'STAN PRAWNY 2026 · CHECKLISTA KURSANTA',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hasPkk)
                Container(
                  key: const Key('pkk_assigned_number_badge'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Twój PKK: $pkk',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Od Zera do Odbioru Prawa Jazdy w mObywatelu – Przewodnik PKK 2026',
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Przejdź krok po kroku od badań lekarskich i numeru PKK, przez 30h teorii i 30h jazd w OSK, aż po egzamin w WORD i tymczasowe prawo jazdy w aplikacji mObywatel.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progressRatio),
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 10,
                        backgroundColor: colors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          completedCount == totalCount
                              ? colors.success
                              : colors.primary,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '$completedCount / $totalCount kroków',
                key: const Key('pkk_progress_counter'),
                style: AppTypography.titleSmall.copyWith(
                  color: completedCount == totalCount
                      ? colors.success
                      : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineSteps({
    required AppColorExtension colors,
    required OskStudentCourseProgress courseProgress,
    required Duration animDuration,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: OskPkkFormalitiesCatalog.steps.map((step) {
        final bool isDone = _completedStepIds.contains(step.id);
        final bool isExpanded = _expandedStepNumber == step.stepNumber;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildStepCard(
            step: step,
            isDone: isDone,
            isExpanded: isExpanded,
            colors: colors,
            courseProgress: courseProgress,
            animDuration: animDuration,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStepCard({
    required OskPkkFormalStep step,
    required bool isDone,
    required bool isExpanded,
    required AppColorExtension colors,
    required OskStudentCourseProgress courseProgress,
    required Duration animDuration,
  }) {
    final Color borderColor = isDone
        ? colors.success.withValues(alpha: 0.55)
        : (isExpanded ? colors.primary.withValues(alpha: 0.6) : colors.border);

    return AnimatedContainer(
      key: Key('pkk_step_card_${step.stepNumber}'),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: isExpanded ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            key: Key('pkk_step_header_${step.stepNumber}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                _expandedStepNumber =
                    isExpanded ? null : step.stepNumber;
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Semantics(
                    label: 'Oznacz krok ${step.stepNumber} jako ukończony',
                    checked: isDone,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Checkbox(
                        key: Key('pkk_step_checkbox_${step.stepNumber}'),
                        value: isDone,
                        activeColor: colors.success,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        onChanged: (_) => _toggleStep(step),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDone
                                    ? colors.success.withValues(alpha: 0.14)
                                    : colors.primary.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'KROK ${step.stepNumber}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDone
                                      ? colors.success
                                      : colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _buildMetaPill(
                              colors: colors,
                              label: step.costLabel,
                              icon: Icons.payments_outlined,
                            ),
                            _buildMetaPill(
                              colors: colors,
                              label: step.durationLabel,
                              icon: Icons.schedule_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          step.title,
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          step.subtitle,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Divider(color: colors.border, height: 1),
                  const SizedBox(height: 14),
                  ...step.details.map(
                    (detail) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Icon(
                              Icons.circle,
                              size: 6,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              detail,
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            step.tipText,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Podstawa prawna: ${step.legalBasis}',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (step.stepNumber == 4) ...<Widget>[
                    const SizedBox(height: 12),
                    _buildStep4RoadmapStatusBox(
                      colors: colors,
                      courseProgress: courseProgress,
                    ),
                  ],
                  if (step.stepNumber == 5) ...<Widget>[
                    const SizedBox(height: 12),
                    _buildStep5PracticalStatusBox(colors: colors),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  int _completedModulesCount(OskStudentCourseProgress courseProgress) {
    return _courseRepo.curriculum.modules
        .where(
          (m) =>
              (courseProgress.moduleQuizBestScores[m.moduleNumber] ?? 0) >=
              m.passingQuizScorePercent,
        )
        .length;
  }

  Widget _buildStep4RoadmapStatusBox({
    required AppColorExtension colors,
    required OskStudentCourseProgress courseProgress,
  }) {
    final int completedModules = _completedModulesCount(courseProgress);
    final int totalModules = _courseRepo.curriculum.modules.length;
    final bool examPassed = courseProgress.hasPassedInternalExam;

    return Container(
      key: const Key('pkk_step4_roadmap_status'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Status w OskCourseRoadmapScreen',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Moduły teorii: $completedModules / $totalModules · Egzamin wewnętrzny: ${examPassed ? "Zdany (${courseProgress.bestInternalExamScore}/74 pkt)" : "Do zaliczenia"}',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          FilledButton.icon(
            key: const Key('pkk_open_roadmap_button'),
            onPressed: () => _navigateToRoute('/osk/course'),
            icon: const Icon(Icons.route_outlined, size: 18),
            label: const Text('Otwórz Kurs OSK'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep5PracticalStatusBox({required AppColorExtension colors}) {
    final double completedHours = _lessonsRepo.entries.fold<double>(
      0.0,
      (sum, entry) => sum + entry.durationHours,
    );
    final double targetHours = _lessonsRepo.targetHours;

    return Container(
      key: const Key('pkk_step5_practical_status'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.secondary.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Dziennik Jazd Praktycznych',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.secondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Wyjeżdżone godziny: ${completedHours.toStringAsFixed(1)} / ${targetHours.toStringAsFixed(0)} h',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            key: const Key('pkk_open_lessons_button'),
            onPressed: () => _navigateToRoute('/driving-lessons'),
            icon: const Icon(Icons.event_note_outlined, size: 18),
            label: const Text('Dziennik 30h Jazd'),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseSyncSummaryCard({
    required AppColorExtension colors,
    required OskStudentCourseProgress courseProgress,
  }) {
    final int completedModules = _completedModulesCount(courseProgress);
    final int totalModules = _courseRepo.curriculum.modules.length;
    final bool examPassed = courseProgress.hasPassedInternalExam;

    return Container(
      key: const Key('pkk_course_sync_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.sync_rounded, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Synchronizacja z Twoim Kursem OSK',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildSyncStatusRow(
            colors: colors,
            label: 'Teoria (30h / 15 modułów)',
            value: '$completedModules / $totalModules',
            isOk: courseProgress.areAllModulesCompleted,
          ),
          const SizedBox(height: 8),
          _buildSyncStatusRow(
            colors: colors,
            label: 'Egzamin Wewnętrzny OSK',
            value: examPassed ? 'Zdany' : 'W toku',
            isOk: examPassed,
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStatusRow({
    required AppColorExtension colors,
    required String label,
    required String value,
    required bool isOk,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: (isOk ? colors.success : colors.warning)
                .withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value,
            style: AppTypography.labelSmall.copyWith(
              color: isOk ? colors.success : colors.warning,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCostsSummaryCard({required AppColorExtension colors}) {
    return Container(
      key: const Key('pkk_costs_summary_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.account_balance_wallet_outlined,
                  color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Opłaty Urzędowe i Badania 2026',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCostRow(colors, 'Orzeczenie lekarskie', '200,00 zł'),
          _buildCostRow(colors, 'Zdjęcie biometryczne 35×45 mm', 'ok. 40,00 zł'),
          _buildCostRow(colors, 'Wyrobienie numeru PKK', '0,00 zł'),
          _buildCostRow(colors, 'Egzamin teoretyczny WORD', '55,00 zł'),
          _buildCostRow(colors, 'Egzamin praktyczny WORD (kat. B)', '222,00 zł'),
          _buildCostRow(colors, 'Wydanie plastiku w Starostwie', '100,50 zł'),
          Divider(color: colors.border, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Łącznie poza ceną kursu OSK',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'ok. 617,50 zł',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(AppColorExtension colors, String label, String amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Text(
            amount,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqCard({
    required AppColorExtension colors,
    required Duration animDuration,
  }) {
    return Container(
      key: const Key('pkk_faq_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.help_outline_rounded, color: colors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Najczęstsze pytania do biura OSK',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...OskPkkFormalitiesCatalog.faqItems.map((item) {
            final bool isSelected = _selectedFaqId == item.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                key: Key('pkk_faq_${item.id}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    _selectedFaqId = isSelected ? null : item.id;
                    _expandedStepNumber = item.relatedStepNumber;
                  });
                },
                child: AnimatedContainer(
                  duration: animDuration,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primary.withValues(alpha: 0.08)
                        : colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? colors.primary.withValues(alpha: 0.4)
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              item.question,
                              style: AppTypography.labelLarge.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            isSelected
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        ],
                      ),
                      if (isSelected) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          item.answer,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMetaPill({
    required AppColorExtension colors,
    required String label,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: colors.textSecondary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
