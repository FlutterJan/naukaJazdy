import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/presets/word_exam_presets.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/screens/custom_exam_builder_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/learning/flashcards_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/learning/session_summary_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/kiosk_exam_station_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_ai_mistake_clinic_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_braking_distance_physics_lab_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_car_pass_qr_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_course_roadmap_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_device_sync_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_first_aid_interactive_trainer_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_interactive_intersection_lab_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_legal_glossary_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_pkk_formalities_guide_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_booking_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_b2b_order_checkout_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_dashboard_warning_lights_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_voice_examiner_simulator_screen.dart';
import 'package:nauka_jazdy/features/practical/presentation/osk_word_exam_cars_guide_screen.dart';
import 'package:nauka_jazdy/features/profile/legal/legal_screens.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/profile/statistics_screen.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/features/signs/road_signs_list_screen.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

int _parseSavedTabIndex(String? tab) {
  return switch (tab) {
    'mistakes' => 1,
    'favorites' => 2,
    'hints' => 3,
    _ => 0,
  };
}

({String title, List<QuestionModel> questions})? _buildMistakeOrSm2ReviewSession({
  required String licenseCode,
  required String mode,
}) {
  final questionRepo = QuestionRepository.instance;
  final progressRepo = ProgressRepository.instance;
  if (!questionRepo.isInitialized || !progressRepo.isInitialized) {
    return null;
  }

  final licenseQuestions = questionRepo.getAllQuestionsForLicense(licenseCode);
  if (mode != 'sm2') {
    final progressMap = progressRepo.getProgressMapForLicense(licenseCode);
    final List<({QuestionModel question, QuestionProgress progress})> mistakes =
        <({QuestionModel question, QuestionProgress progress})>[];
    for (final question in licenseQuestions) {
      final progress = progressMap[question.id];
      if (progress != null &&
          (progress.status == QuestionStatus.wrong ||
              progress.mistakeCount > 0)) {
        mistakes.add((question: question, progress: progress));
      }
    }
    mistakes.sort((a, b) {
      final int wrongCompare =
          (b.progress.status == QuestionStatus.wrong ? 1 : 0)
              .compareTo(a.progress.status == QuestionStatus.wrong ? 1 : 0);
      if (wrongCompare != 0) return wrongCompare;
      final int mistakeCompare =
          b.progress.mistakeCount.compareTo(a.progress.mistakeCount);
      if (mistakeCompare != 0) return mistakeCompare;
      final DateTime aTime =
          a.progress.lastAnsweredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bTime =
          b.progress.lastAnsweredAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    if (mistakes.isNotEmpty) {
      return (
        title: T.t('Moje Błędy'),
        questions: mistakes.map((e) => e.question).toList(growable: false),
      );
    }
  }

  final dueQuestions = SpacedRepetitionService.buildDueReviewQueue(
    licenseCode: licenseCode,
    licenseQuestions: licenseQuestions,
    progressRepo: progressRepo,
  );
  if (dueQuestions.isNotEmpty) {
    return (
      title: T.t('Smart SM-2 na dziś'),
      questions: dueQuestions,
    );
  }

  return null;
}

/// Klucz głównego nawigatora (dla tras pełnoekranowych ukrywających dolny pasek nawigacji).
final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

/// Kolejność 10 kategorii znaków drogowych używana przy trasie `/knowledge/signs/:signCategoryIndex`.
const List<({String id, String titleKey})> roadSignCategoriesOrder = [
  (id: 'mandatory', titleKey: 'Znaki nakazu'),
  (id: 'prohibition', titleKey: 'Znaki zakazu'),
  (id: 'horizontal', titleKey: 'Znaki poziome'),
  (id: 'additional', titleKey: 'Znaki dodatkowe'),
  (id: 'traffic_lights', titleKey: 'Sygnalizacja Świetlna'),
  (id: 'information', titleKey: 'Znaki informacyjne'),
  (id: 'warning', titleKey: 'Znaki ostrzegawcze'),
  (id: 'complementary', titleKey: 'Znaki uzupełniające'),
  (id: 'plates', titleKey: 'Tabliczki do znaków'),
  (id: 'direction', titleKey: 'Znaki kierunkowe'),
];

@immutable
class QuestionRouteArgs {
  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int currentPos;
  final List<int>? questionIds;

  const QuestionRouteArgs({
    required this.kategoriaPrawaJazdy,
    this.index = const <int>[],
    this.currentPos = 0,
    this.questionIds,
  });
}

@immutable
class TestSimulationRouteArgs {
  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int currentPos;
  final int currentScore;
  final List<Map<String, dynamic>> resultsList;
  final ExamSimulationMode examMode;
  final ExamFormat? examFormat;
  final int? suddenDeathInitialBest;
  final DateTime? examStartedAt;
  final bool timerEnabled;
  final Duration? globalTimeLimit;
  final String? customExamTitle;
  final ExamDifficultyMode difficultyMode;
  final bool stressAudioMuted;

  const TestSimulationRouteArgs({
    required this.kategoriaPrawaJazdy,
    required this.index,
    this.currentPos = 0,
    this.currentScore = 0,
    this.resultsList = const <Map<String, dynamic>>[],
    this.examMode = ExamSimulationMode.officialWord,
    this.examFormat,
    this.suddenDeathInitialBest,
    this.examStartedAt,
    this.timerEnabled = true,
    this.globalTimeLimit,
    this.customExamTitle,
    this.difficultyMode = ExamDifficultyMode.standard,
    this.stressAudioMuted = false,
  });
}

@immutable
class TestResultsRouteArgs {
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>> results;
  final Duration? elapsedDuration;
  final int? kategoriaPrawaJazdy;
  final ExamSimulationMode? examMode;
  final ExamFormat examFormat;
  final ExamDifficultyMode difficultyMode;
  final int? suddenDeathBestStreak;
  final bool isNewRecord;

  const TestResultsRouteArgs({
    required this.score,
    required this.totalQuestions,
    required this.results,
    this.elapsedDuration,
    this.kategoriaPrawaJazdy,
    this.examMode,
    this.examFormat = ExamFormat.fullWord,
    this.difficultyMode = ExamDifficultyMode.standard,
    this.suddenDeathBestStreak,
    this.isNewRecord = false,
  });
}

@immutable
class SignsCategoryRouteArgs {
  final String? categoryId;
  final String? title;

  const SignsCategoryRouteArgs({
    this.categoryId,
    this.title,
  });
}

@immutable
class RoadSignQuizRouteArgs {
  final String? categoryFilter;

  const RoadSignQuizRouteArgs({
    this.categoryFilter,
  });
}

/// Provider udostępniający główną konfigurację `GoRouter`.
final appRouterProvider = Provider<GoRouter>((ref) {
  return createAppRouter(ref);
});

/// Tworzy instancję [GoRouter] z `StatefulShellRoute.indexedStack` (5 zakładek)
/// oraz trasami pełnoekranowymi na `rootNavigatorKey`.
GoRouter createAppRouter(Ref ref, {String? initialLocation}) {
  final onboardingNotifier = ValueNotifier<bool>(
    ref.read(appSettingsProvider).onboardingCompleted,
  );
  ref.listen<bool>(
    appSettingsProvider.select((state) => state.onboardingCompleted),
    (_, next) => onboardingNotifier.value = next,
  );
  ref.onDispose(onboardingNotifier.dispose);

  final String resolvedInitial = initialLocation ??
      (onboardingNotifier.value ? '/dashboard' : '/onboarding');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: resolvedInitial,
    refreshListenable: onboardingNotifier,
    redirect: (context, state) {
      final bool completed = onboardingNotifier.value;
      final bool isOnOnboarding = state.matchedLocation == '/onboarding';
      final bool isPublicB2bRoute = state.matchedLocation == '/dla-szkol-jazdy' ||
          state.matchedLocation == '/osk-admin' ||
          state.matchedLocation == '/osk-b2b' ||
          state.matchedLocation == '/osk-b2b/checkout' ||
          state.matchedLocation == '/osk-b2b/proposal';
      if (!completed && !isOnOnboarding && !isPublicB2bRoute) {
        return '/onboarding';
      }
      if (completed && isOnOnboarding) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OnboardingScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          // 0. Start / Pulpit + Twój Kurs OSK
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const DashboardScreen(),
                ),
              ),
              GoRoute(
                path: '/osk/course',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const OskCourseRoadmapScreen(),
                ),
              ),
            ],
          ),

          // 1. Nauka działami + Powtórki
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learn',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const Kategorie(),
                ),
                routes: [
                  GoRoute(
                    path: 'category/:categoryId',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final int categoryId = (int.tryParse(
                                state.pathParameters['categoryId'] ?? '',
                              ) ??
                              0)
                          .clamp(0, 21);
                      final int queryPos = int.tryParse(
                            state.uri.queryParameters['q'] ?? '',
                          ) ??
                          0;

                      final extra = state.extra;
                      final settings = ref.read(appSettingsProvider);
                      final int defaultLicenseIndex =
                          settings.licenseCategory.legacyIndex;

                      if (extra is QuestionRouteArgs) {
                        return _buildAdaptivePage(
                          state: state,
                          child: Question(
                            key: ValueKey(
                              'learn_${categoryId}_${extra.currentPos}',
                            ),
                            kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                            index: extra.index,
                            questionIds: extra.questionIds,
                            akutlanyIndexPyt: extra.currentPos,
                            indexKategorii: categoryId,
                          ),
                        );
                      }

                      final List<int>? extraIds =
                          extra is List<int> ? extra : null;
                      final int startPos = queryPos > 0
                          ? queryPos
                          : ProgressRepository.instance.getLastQuestionIndex(
                              categoryId,
                              defaultLicenseIndex,
                            );

                      final List<int> resolvedIds = extraIds ??
                          QuestionRepository.instance
                              .getQuestionsForThematicCategory(
                                categoryId,
                                settings.licenseCategory.code,
                              )
                              .map((q) => q.id)
                              .toList();

                      return _buildAdaptivePage(
                        state: state,
                        child: Question(
                          key: ValueKey('learn_${categoryId}_$startPos'),
                          kategoriaPrawaJazdy: defaultLicenseIndex,
                          index: const <int>[],
                          questionIds: resolvedIds,
                          akutlanyIndexPyt: startPos,
                          indexKategorii: categoryId,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'saved',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final int tabIndex = _parseSavedTabIndex(
                        state.uri.queryParameters['tab'],
                      );
                      return _buildAdaptivePage(
                        state: state,
                        child: ZapisanePyt(
                          key: ValueKey('saved_tab_$tabIndex'),
                          initialTabIndex: tabIndex,
                        ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'review-session',
                        parentNavigatorKey: rootNavigatorKey,
                        redirect: (context, state) {
                          final licenseCode =
                              ref.read(appSettingsProvider).licenseCategory.code;
                          final mode =
                              state.uri.queryParameters['mode'] ?? 'mistakes';
                          final session = _buildMistakeOrSm2ReviewSession(
                            licenseCode: licenseCode,
                            mode: mode,
                          );
                          if (session == null) {
                            final fallbackTab =
                                state.uri.queryParameters['tab'] ?? 'mistakes';
                            return '/learn/saved?tab=$fallbackTab';
                          }
                          return null;
                        },
                        pageBuilder: (context, state) {
                          final licenseCode =
                              ref.read(appSettingsProvider).licenseCategory.code;
                          final mode =
                              state.uri.queryParameters['mode'] ?? 'mistakes';
                          final session = _buildMistakeOrSm2ReviewSession(
                            licenseCode: licenseCode,
                            mode: mode,
                          );
                          if (session == null) {
                            return _buildAdaptivePage(
                              state: state,
                              child: const ZapisanePyt(initialTabIndex: 1),
                            );
                          }
                          return _buildAdaptivePage(
                            state: state,
                            child: ReviewQuestionSessionScreen(
                              sessionTitle: session.title,
                              questions: session.questions,
                              licenseCode: licenseCode,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'traps',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const ExamTrapsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'search',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: QuestionSearchScreen(
                        initialQuery: state.uri.queryParameters['q'] ?? '',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'flashcards',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const FlashcardsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'congratulations',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      if (extra is SessionSummaryArgs) {
                        return _buildAdaptivePage(
                          state: state,
                          child: SessionSummaryScreen(
                            categoryIndex: extra.categoryIndex,
                            licenseIndex: extra.licenseIndex,
                            correctCount: extra.correctCount,
                            totalCount: extra.totalCount,
                            wrongQuestionIds: extra.wrongQuestionIds,
                            xpEarned: extra.xpEarned,
                            isFullCategoryCompleted:
                                extra.isFullCategoryCompleted,
                          ),
                        );
                      }
                      return _buildAdaptivePage(
                        state: state,
                        child: const SessionSummaryScreen(),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 2. Centrum Egzaminu WORD
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/exam',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const ExamHubScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'custom',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const CustomExamBuilderScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'simulation/:testIndex',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final int testIndex = int.tryParse(
                            state.pathParameters['testIndex'] ?? '',
                          ) ??
                          0;
                      final int queryPos = int.tryParse(
                            state.uri.queryParameters['q'] ?? '',
                          ) ??
                          0;

                      final extra = state.extra;
                      if (extra is TestSimulationRouteArgs) {
                        return _buildAdaptivePage(
                          state: state,
                          child: TestQuestion(
                            key: ValueKey(
                              'exam_${testIndex}_${extra.currentPos}',
                            ),
                            kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                            index: extra.index,
                            akutlanyIndexPyt: extra.currentPos,
                            indexTestu: testIndex,
                            currentScore: extra.currentScore,
                            resultsList: extra.resultsList,
                            examMode: extra.examMode,
                            examFormat: extra.examFormat,
                            suddenDeathInitialBest:
                                extra.suddenDeathInitialBest,
                            examStartedAt: extra.examStartedAt,
                            timerEnabled: extra.timerEnabled,
                            globalTimeLimit: extra.globalTimeLimit,
                            customExamTitle: extra.customExamTitle,
                            difficultyMode: extra.difficultyMode,
                            initialStressAudioMuted: extra.stressAudioMuted,
                          ),
                        );
                      }

                      final licenseCategory =
                          ref.read(appSettingsProvider).licenseCategory;
                      final int licenseIndex = licenseCategory.legacyIndex;
                      final selectedExamMode =
                          ref.read(examSimulationModeProvider);

                      if (testIndex < 0 &&
                          QuestionRepository.instance.isInitialized) {
                        final generator = ref.read(wordExamGeneratorProvider);
                        if (testIndex == -2) {
                          final sprintSheet = generator.generateSprintExamSync(
                            category: licenseCategory,
                          );
                          return _buildAdaptivePage(
                            state: state,
                            child: TestQuestion(
                              key: ValueKey('exam_sprint_$queryPos'),
                              kategoriaPrawaJazdy: licenseIndex,
                              index: sprintSheet.rowIndices,
                              akutlanyIndexPyt: queryPos,
                              indexTestu: -2,
                              currentScore: 0,
                              examMode: selectedExamMode,
                              examFormat: ExamFormat.sprint,
                              examStartedAt: DateTime.now(),
                            ),
                          );
                        }
                        if (testIndex == -3) {
                          final sdIndices =
                              generator.generateSuddenDeathRowIndicesSync(
                            category: licenseCategory,
                          );
                          return _buildAdaptivePage(
                            state: state,
                            child: TestQuestion(
                              key: ValueKey('exam_sudden_death_$queryPos'),
                              kategoriaPrawaJazdy: licenseIndex,
                              index: sdIndices,
                              akutlanyIndexPyt: queryPos,
                              indexTestu: -3,
                              currentScore: 0,
                              examMode: selectedExamMode,
                              examFormat: ExamFormat.suddenDeath,
                              examStartedAt: DateTime.now(),
                            ),
                          );
                        }
                        final randomSheet = generator.generateExamSync(
                          category: licenseCategory,
                        );
                        final String launchNonce =
                            state.uri.queryParameters['launch'] ?? '';
                        return _buildAdaptivePage(
                          state: state,
                          child: TestQuestion(
                            key: ValueKey('exam_random_${queryPos}_$launchNonce'),
                            kategoriaPrawaJazdy: licenseIndex,
                            index: randomSheet.rowIndices,
                            akutlanyIndexPyt: queryPos,
                            indexTestu: -1,
                            currentScore: 0,
                            examMode: selectedExamMode,
                            examFormat: ExamFormat.fullWord,
                            examStartedAt: DateTime.now(),
                          ),
                        );
                      }

                      final List<List<int>> testTable =
                          _testTableForLicenseIndex(licenseIndex);
                      final int safeTestIndex = testTable.isEmpty
                          ? 0
                          : testIndex.clamp(0, testTable.length - 1);
                      final List<int> indices = testTable.isEmpty
                          ? const <int>[]
                          : testTable[safeTestIndex];

                      return _buildAdaptivePage(
                        state: state,
                        child: TestQuestion(
                          key: ValueKey('exam_${safeTestIndex}_$queryPos'),
                          kategoriaPrawaJazdy: licenseIndex,
                          index: indices,
                          akutlanyIndexPyt: queryPos,
                          indexTestu: safeTestIndex,
                          currentScore: 0,
                          examMode: selectedExamMode,
                          examStartedAt: DateTime.now(),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'results',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      if (extra is TestResultsRouteArgs) {
                        return _buildAdaptivePage(
                          state: state,
                          child: TestResultsScreen(
                            score: extra.score,
                            totalQuestions: extra.totalQuestions,
                            results: extra.results,
                            elapsedDuration: extra.elapsedDuration,
                            kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                            examMode: extra.examMode,
                            examFormat: extra.examFormat,
                            difficultyMode: extra.difficultyMode,
                            suddenDeathBestStreak: extra.suddenDeathBestStreak,
                            isNewRecord: extra.isNewRecord,
                          ),
                        );
                      }
                      return _buildAdaptivePage(
                        state: state,
                        child: const TestResultsScreen(
                          score: 0,
                          totalQuestions: 0,
                          results: <Map<String, dynamic>>[],
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'history',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const ExamHistoryScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 3. Baza Wiedzy i Znaków Drogowych
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/knowledge',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const ZnakiDrogowe(),
                ),
                routes: [
                  GoRoute(
                    path: 'signs/:signCategoryIndex',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final String rawParam =
                          state.pathParameters['signCategoryIndex'] ?? '0';
                      final int? numericIndex = int.tryParse(rawParam);
                      final extra = state.extra;

                      String resolvedCategoryId;
                      String resolvedTitle;

                      if (extra is SignsCategoryRouteArgs) {
                        resolvedCategoryId = extra.categoryId ?? rawParam;
                        resolvedTitle = extra.title ?? rawParam;
                      } else if (numericIndex != null &&
                          numericIndex >= 0 &&
                          numericIndex < roadSignCategoriesOrder.length) {
                        final entry = roadSignCategoriesOrder[numericIndex];
                        resolvedCategoryId = entry.id;
                        resolvedTitle =
                            extra is String ? extra : T.t(entry.titleKey);
                      } else {
                        resolvedCategoryId = rawParam;
                        resolvedTitle = extra is String ? extra : rawParam;
                      }

                      return _buildAdaptivePage(
                        state: state,
                        child: ListaZnakow(
                          categoryId: resolvedCategoryId,
                          name: resolvedTitle,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'sign/:signCode',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final rawCode = state.pathParameters['signCode'] ?? '';
                      final decodedCode = Uri.decodeComponent(rawCode);
                      final extra = state.extra;
                      final licenseCode =
                          ref.read(appSettingsProvider).licenseCategory.code;
                      return _buildAdaptivePage(
                        state: state,
                        child: RoadSignDetailScreen(
                          initialSign: extra is RoadSignModel ? extra : null,
                          signCode: decodedCode,
                          preferredLicenseCode: licenseCode,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'quiz',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      final queryCat = state.uri.queryParameters['category'];
                      final String? categoryFilter =
                          extra is RoadSignQuizRouteArgs
                              ? extra.categoryFilter
                              : queryCat;
                      return _buildAdaptivePage(
                        state: state,
                        child: RoadSignQuizScreen(
                          initialCategoryFilter: categoryFilter,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'intersections',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final int initialCard = int.tryParse(
                            state.uri.queryParameters['card'] ?? '0',
                          ) ??
                          0;
                      return _buildAdaptivePage(
                        state: state,
                        child: IntersectionsGuideScreen(
                          initialCardIndex: initialCard,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'cheatsheet',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const HighwayCodeCheatsheetScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'practical',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const PracticalExamScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'lights',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const DashboardLightsScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'lessons',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const DrivingLessonsTrackerScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'sign/:signCode',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final rawCode = state.pathParameters['signCode'] ?? '';
                      final decodedCode = Uri.decodeComponent(rawCode);
                      final extra = state.extra;
                      final licenseCode =
                          ref.read(appSettingsProvider).licenseCategory.code;
                      return _buildAdaptivePage(
                        state: state,
                        child: RoadSignDetailScreen(
                          initialSign: extra is RoadSignModel ? extra : null,
                          signCode: decodedCode,
                          preferredLicenseCode: licenseCode,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'quiz',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      final queryCat = state.uri.queryParameters['category'];
                      final String? categoryFilter =
                          extra is RoadSignQuizRouteArgs
                              ? extra.categoryFilter
                              : queryCat;
                      return _buildAdaptivePage(
                        state: state,
                        child: RoadSignQuizScreen(
                          initialCategoryFilter: categoryFilter,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'intersections',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final int initialCard = int.tryParse(
                            state.uri.queryParameters['card'] ?? '0',
                          ) ??
                          0;
                      return _buildAdaptivePage(
                        state: state,
                        child: IntersectionsGuideScreen(
                          initialCardIndex: initialCard,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'cheatsheet',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const HighwayCodeCheatsheetScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'practical',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const PracticalExamScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'lights',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const DashboardLightsScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'lessons',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      return _buildAdaptivePage(
                        state: state,
                        child: const DrivingLessonsTrackerScreen(),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 4. Profil, Statystyki, Ustawienia, PRO
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const ProfileScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'statistics',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const StatisticsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'legal/privacy',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const PrivacyPolicyScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'legal/terms',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const TermsOfUseScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'legal/disclaimer',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const DataSourcesDisclaimerScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Pełnoekranowy Paywall PRO (poza shell, ukrywa dolny pasek)
      GoRoute(
        path: '/paywall',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final String? planParam = state.uri.queryParameters['plan'];
          final String? reasonParam = state.uri.queryParameters['reason'];
          PaywallPlan initialPlan = PaywallPlan.quarterly;
          if (planParam != null) {
            for (final plan in PaywallPlan.values) {
              if (plan.name == planParam) {
                initialPlan = plan;
                break;
              }
            }
          }
          return _buildAdaptivePage(
            state: state,
            child: PaywallScreen(
              initialPlan: initialPlan,
              triggerReason: reasonParam,
            ),
          );
        },
      ),

      // Pełnoekranowe Stanowisko Egzaminacyjne w Biurze OSK (Tryb Kiosk)
      GoRoute(
        path: '/osk/kiosk',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const KioskExamStationScreen(),
        ),
      ),

      // Oficjalny Protokół Egzaminu Wewnętrznego OSK (A4) i Raport AI dla Instruktora
      GoRoute(
        path: '/osk/protocol',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskExamProtocolScreen(),
        ),
      ),

      // Błyskawiczne Parowanie Telefon <-> Laptop (OSK-SYNC / QR / Cloud Sync)
      GoRoute(
        path: '/osk/device-sync',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskDeviceSyncScreen(),
        ),
      ),

      // Interaktywny Słownik Obcokrajowca WORD (PL <-> UA / EN / DE)
      GoRoute(
        path: '/osk/glossary',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskLegalGlossaryScreen(),
        ),
      ),

      // Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych
      GoRoute(
        path: '/osk/training-card',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskStudentTrainingCardScreen(),
        ),
      ),

      // Cyfrowa Przepustka do Auta z kodem QR dla instruktora
      GoRoute(
        path: '/osk/car-pass',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskCarPassQrScreen(),
        ),
      ),

      // Interaktywny Symulator Placu Manewrowego WORD (Łuk 2D, Górka, 12 Błędów)
      GoRoute(
        path: '/osk/yard-simulator',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskManeuveringYardSimulatorScreen(),
        ),
      ),

      // AI Egzaminator Głosowy na Placu Manewrowym WORD (Zadanie 1)
      GoRoute(
        path: '/osk/voice-examiner',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskVoiceExaminerSimulatorScreen(),
        ),
      ),

      // Wirtualny Kokpit Samochodu Egzaminacyjnego — Symulator 32 Kontrolek
      GoRoute(
        path: '/osk/dashboard-lights',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskDashboardWarningLightsSimulatorScreen(),
        ),
      ),

      // Atlas Samochodów Egzaminacyjnych WORD w Polsce
      GoRoute(
        path: '/osk/word-cars',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskWordExamCarsGuideScreen(),
        ),
      ),

      // Interaktywny Trener Pierwszej Pomocy Przedmedycznej i Metronom RKO 30:2
      GoRoute(
        path: '/osk/first-aid',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskFirstAidInteractiveTrainerScreen(),
        ),
      ),

      // Interaktywne Laboratorium 30 Skrzyżowań WORD 2D
      GoRoute(
        path: '/osk/intersection-lab',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskInteractiveIntersectionLabScreen(),
        ),
      ),

      // Symulator Fizyki Drogi Zatrzymania (OskBrakingDistancePhysicsLab)
      GoRoute(
        path: '/osk/braking-lab',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskBrakingDistancePhysicsLabScreen(),
        ),
      ),

      // Klinika Błędów AI (Diagnoza Luk Wiedzy i 3-min Terapia Naprawcza)
      GoRoute(
        path: '/osk/mistake-clinic',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskAiMistakeClinicScreen(),
        ),
      ),

      // Specjalistyczny Moduł Motocyklowy Kat. A / A1 / A2 / AM
      GoRoute(
        path: '/osk/motorcycle',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskMotorcycleSpecialistModuleScreen(),
        ),
      ),

      // Specjalistyczny Moduł Zawodowy Kat. C / C+E / D i Symulator Tachografu
      GoRoute(
        path: '/osk/truck-bus',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskProfessionalTruckBusModuleScreen(),
        ),
      ),

      // Specjalistyczny Moduł Kat. T oraz Przyczep B / B+E
      GoRoute(
        path: '/osk/tractor-trailer',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskTractorTrailerModuleScreen(),
        ),
      ),

      // Rezerwacja Jazd Praktycznych OSK („Przepustka do Auta”)
      GoRoute(
        path: '/osk/booking',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskStudentBookingScreen(),
        ),
      ),

      // Interaktywny Przewodnik Formalności PKK 2026
      GoRoute(
        path: '/osk/pkk-guide',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskPkkFormalitiesGuideScreen(),
        ),
      ),

      // Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026
      GoRoute(
        path: '/compendium/penalty-simulator',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskPenaltyRecidivismSimulatorScreen(),
        ),
      ),

      // Panel Administracyjny dla Właściciela i Instruktora OSK (16:9)
      GoRoute(
        path: '/osk-admin',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskAdminPortalScreen(),
        ),
      ),

      // Publiczny Landing Page B2B dla Właścicieli OSK (dostępny bez logowania)
      GoRoute(
        path: '/dla-szkol-jazdy',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskB2bLandingPageScreen(),
        ),
      ),

      // Oferta Partnerska B2B dla Właścicieli Szkół Jazdy + Kalkulator Oszczędności
      GoRoute(
        path: '/osk-b2b',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskB2bSalesPitchDemoScreen(),
        ),
      ),

      // Samoobsługowy Generator Zamówień B2B, Proformy i Umowy RODO OSK
      GoRoute(
        path: '/osk-b2b/checkout',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskB2bOrderCheckoutScreen(),
        ),
      ),

      // Generator Spersonalizowanej Oferty Handlowej A4 z 10 Kodami PRO
      GoRoute(
        path: '/osk-b2b/proposal',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const OskSalesProposalGeneratorScreen(),
        ),
      ),
    ],
  );
}

List<List<int>> _testTableForLicenseIndex(int categoryIndex) {
  final tables = WordExamPresets();
  return switch (categoryIndex) {
    0 => tables.tabelaA,
    1 => tables.tabelaB,
    2 => tables.tabelaC,
    3 => tables.tabelaD,
    4 => tables.tabelaT,
    _ => tables.tabelaB,
  };
}

Page<R> _buildAdaptivePage<R>({
  required GoRouterState state,
  required Widget child,
}) {
  if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    return CupertinoPage<R>(
      key: state.pageKey,
      child: child,
    );
  }
  return MaterialPage<R>(
    key: state.pageKey,
    child: child,
  );
}

class _AppShellScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const _AppShellScaffold({required this.navigationShell});

  void _onSelectBranch(WidgetRef ref, int index) {
    ref.read(progressRevisionProvider.notifier).bump();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  DesktopNavDestination _resolveActiveDestination(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/osk/course')) {
      return DesktopNavDestination.oskCourse;
    }
    if (location.startsWith('/learn/saved') ||
        location.startsWith('/learn/traps')) {
      return DesktopNavDestination.review;
    }
    return switch (navigationShell.currentIndex) {
      0 => DesktopNavDestination.dashboard,
      1 => DesktopNavDestination.learn,
      2 => DesktopNavDestination.exam,
      3 => DesktopNavDestination.signs,
      4 => DesktopNavDestination.profile,
      _ => DesktopNavDestination.dashboard,
    };
  }

  void _handleDesktopDestinationSelected(
    BuildContext context,
    WidgetRef ref,
    DesktopNavDestination destination,
  ) {
    switch (destination) {
      case DesktopNavDestination.dashboard:
        _onSelectBranch(ref, 0);
      case DesktopNavDestination.oskCourse:
        ref.read(progressRevisionProvider.notifier).bump();
        context.go('/osk/course');
      case DesktopNavDestination.learn:
        _onSelectBranch(ref, 1);
      case DesktopNavDestination.exam:
        _onSelectBranch(ref, 2);
      case DesktopNavDestination.signs:
        _onSelectBranch(ref, 3);
      case DesktopNavDestination.review:
        ref.read(progressRevisionProvider.notifier).bump();
        context.go('/learn/saved');
      case DesktopNavDestination.profile:
        _onSelectBranch(ref, 4);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color navSurface = isDark ? const Color(0xFF161A20) : Colors.white;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool useRail = constraints.maxWidth < DesktopAppScaffold.desktopBreakpoint &&
            AdaptiveLayout.useNavigationRail(context, constraints);

        return DesktopAppScaffold(
          body: navigationShell,
          activeDestination: _resolveActiveDestination(context),
          onDestinationSelected: (dest) =>
              _handleDesktopDestinationSelected(context, ref, dest),
          mobileNavigationRail: useRail
              ? NavigationRail(
                  key: const Key('app_navigation_rail'),
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: (index) => _onSelectBranch(ref, index),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: navSurface,
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(CupertinoIcons.house),
                      selectedIcon: const Icon(CupertinoIcons.house_fill),
                      label: Text(T.t('Start')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(CupertinoIcons.book),
                      selectedIcon: const Icon(CupertinoIcons.book_fill),
                      label: Text(T.t('Nauka')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(CupertinoIcons.doc_checkmark),
                      selectedIcon:
                          const Icon(CupertinoIcons.doc_checkmark_fill),
                      label: Text(T.t('Testy')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(CupertinoIcons.compass),
                      selectedIcon: const Icon(CupertinoIcons.compass_fill),
                      label: Text(T.t('Wiedza')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(CupertinoIcons.person),
                      selectedIcon: const Icon(CupertinoIcons.person_fill),
                      label: Text(T.t('Profil')),
                    ),
                  ],
                )
              : null,
          mobileBottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) => _onSelectBranch(ref, index),
            backgroundColor: navSurface,
            elevation: 8,
            destinations: [
              NavigationDestination(
                icon: const Icon(CupertinoIcons.house),
                selectedIcon: const Icon(CupertinoIcons.house_fill),
                label: T.t('Start'),
              ),
              NavigationDestination(
                icon: const Icon(CupertinoIcons.book),
                selectedIcon: const Icon(CupertinoIcons.book_fill),
                label: T.t('Nauka'),
              ),
              NavigationDestination(
                icon: const Icon(CupertinoIcons.doc_checkmark),
                selectedIcon: const Icon(CupertinoIcons.doc_checkmark_fill),
                label: T.t('Testy'),
              ),
              NavigationDestination(
                icon: const Icon(CupertinoIcons.compass),
                selectedIcon: const Icon(CupertinoIcons.compass_fill),
                label: T.t('Wiedza'),
              ),
              NavigationDestination(
                icon: const Icon(CupertinoIcons.person),
                selectedIcon: const Icon(CupertinoIcons.person_fill),
                label: T.t('Profil'),
              ),
            ],
          ),
        );
      },
    );
  }
}
