import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/features/paywall/presentation/paywall_screen.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/gratulacje.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/listaZnak%C3%B3w.dart';
import 'package:nauka_jazdy/listyTestow.dart';
import 'package:nauka_jazdy/question.dart';
import 'package:nauka_jazdy/testQuestion.dart';
import 'package:nauka_jazdy/testy.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:nauka_jazdy/zapisanePyt.dart';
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

  const TestSimulationRouteArgs({
    required this.kategoriaPrawaJazdy,
    required this.index,
    this.currentPos = 0,
    this.currentScore = 0,
    this.resultsList = const <Map<String, dynamic>>[],
  });
}

@immutable
class TestResultsRouteArgs {
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>> results;

  const TestResultsRouteArgs({
    required this.score,
    required this.totalQuestions,
    required this.results,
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
                    path: 'congratulations',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _buildAdaptivePage(
                      state: state,
                      child: const Koniec(),
                    ),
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
                  child: const Testy(),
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
                          ),
                        );
                      }

                      final int licenseIndex = ref
                          .read(appSettingsProvider)
                          .licenseCategory
                          .legacyIndex;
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
          const NavigationDestination(
            icon: Icon(CupertinoIcons.house),
            selectedIcon: Icon(CupertinoIcons.house_fill),
            label: 'Start',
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
          const NavigationDestination(
            icon: Icon(CupertinoIcons.compass),
            selectedIcon: Icon(CupertinoIcons.compass_fill),
            label: 'Wiedza',
          ),
          const NavigationDestination(
            icon: Icon(CupertinoIcons.person),
            selectedIcon: Icon(CupertinoIcons.person_fill),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
