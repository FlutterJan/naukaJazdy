import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_history_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/knowledge/dashboard_lights_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/highway_code_cheatsheet_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/knowledge/intersections_guide_screen.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/learning/flashcards_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/learning/session_summary_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/features/paywall/presentation/paywall_screen.dart';
import 'package:nauka_jazdy/features/practical/driving_lessons_tracker_screen.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/listaZnak%C3%B3w.dart';
import 'package:nauka_jazdy/listyTestow.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/znakiDrogowe.dart';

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
  final ExamSimulationMode examMode;
  final DateTime? examStartedAt;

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
    this.examMode = ExamSimulationMode.officialWord,
    this.examStartedAt,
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
  final int? suddenDeathBestStreak;
  final bool isNewRecord;
  final Duration? elapsedDuration;
  final int? kategoriaPrawaJazdy;
  final ExamSimulationMode? examMode;
  final ExamFormat examFormat;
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
    this.suddenDeathBestStreak,
    this.isNewRecord = false,
    this.elapsedDuration,
    this.kategoriaPrawaJazdy,
    this.examMode,
    this.examFormat = ExamFormat.fullWord,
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
      if (!completed && !isOnOnboarding) {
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
          // 0. Start / Pulpit
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                pageBuilder: (context, state) => _buildAdaptivePage(
                  state: state,
                  child: const DashboardScreen(),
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
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const ZapisanePyt(),
                    ),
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
                      child: const QuestionSearchScreen(),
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
                            examMode: extra.examMode,
                            examStartedAt: extra.examStartedAt,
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
                        return _buildAdaptivePage(
                          state: state,
                          child: TestQuestion(
                            key: ValueKey('exam_random_$queryPos'),
                            kategoriaPrawaJazdy: licenseIndex,
                            index: randomSheet.rowIndices,
                            akutlanyIndexPyt: queryPos,
                            indexTestu: -1,
                            currentScore: 0,
                            examMode: selectedExamMode,
                            examFormat: ExamFormat.fullWord,
                            examStartedAt: DateTime.now(),
                            examMode: selectedExamMode,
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
                            suddenDeathBestStreak: extra.suddenDeathBestStreak,
                            isNewRecord: extra.isNewRecord,
                            elapsedDuration: extra.elapsedDuration,
                            kategoriaPrawaJazdy: extra.kategoriaPrawaJazdy,
                            examMode: extra.examMode,
                            examFormat: extra.examFormat,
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
              ),
            ],
          ),
        ],
      ),

      // Pełnoekranowy Paywall PRO (poza shell, ukrywa dolny pasek)
      GoRoute(
        path: '/paywall',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _buildAdaptivePage(
          state: state,
          child: const PaywallScreen(),
        ),
      ),
    ],
  );
}

List<List<int>> _testTableForLicenseIndex(int categoryIndex) {
  return switch (categoryIndex) {
    0 => listy().tabelaA,
    1 => listy().tabelaB,
    2 => listy().tabelaC,
    3 => listy().tabelaD,
    4 => listy().tabelaT,
    _ => listy().tabelaB,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => _onSelectBranch(ref, index),
        backgroundColor: isDark ? const Color(0xFF161A20) : Colors.white,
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
  }
}
