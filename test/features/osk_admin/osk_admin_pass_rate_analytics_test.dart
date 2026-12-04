import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

class _FakeAnalyticsGateway implements OskSchoolAnalyticsGateway {
  final StreamController<OskSchoolAnalyticsSummary?> controller =
      StreamController<OskSchoolAnalyticsSummary?>.broadcast();

  @override
  Stream<OskSchoolAnalyticsSummary?> watchAnalyticsSummary(String schoolId) {
    return controller.stream;
  }

  Future<void> dispose() => controller.close();
}

OskSchoolAnalyticsSummary _buildTestAnalyticsSummary() {
  final Map<int, OskModuleWeaknessStat> weakness = <int, OskModuleWeaknessStat>{
    for (int m = 1; m <= 22; m++)
      m: OskModuleWeaknessStat(
        moduleId: m,
        errorRatePercent: m == 8
            ? 38.0
            : m == 6
                ? 29.0
                : m == 2
                    ? 24.0
                    : 10.0,
        wrongCount: m == 8
            ? 19
            : m == 6
                ? 14
                : m == 2
                    ? 12
                    : 3,
        samplesCount: m == 8 || m == 6 || m == 2 ? 50 : 30,
        averageQuizScorePercent: m == 8 ? 62.0 : 90.0,
      ),
  };

  final List<OskHardestQuestionStat> hardest = List<OskHardestQuestionStat>.generate(
    10,
    (int i) => OskHardestQuestionStat(
      questionId: '${1000 + i}',
      officialQuestionNumber: 'PYT-B-${1000 + i}',
      moduleId: i == 0 ? 8 : (i == 1 ? 6 : ((i % 22) + 1)),
      wrongCount: 20 - i,
      attemptsCount: 40,
      errorRatePercent: ((20 - i) / 40) * 100,
    ),
  );

  return OskSchoolAnalyticsSummary(
    schoolId: OskAdminTestFixtures.testSchoolCode,
    totalStudents: 25,
    activeStudents: 20,
    totalProtocolsCount: 10,
    passedProtocolsCount: 6,
    schoolPassRatePercent: 60.0,
    averageExamScore: 67.2,
    weaknessByModule: weakness,
    hardestQuestions: hardest,
  );
}

void main() {
  group('OskAdminPassRateAnalyticsView (Zero-Demo)', () {
    testWidgets(
      'wyświetla czytelny stan pusty z instrukcją, gdy brak prób w analytics/summary',
      (WidgetTester tester) async {
        final OskAdminState prodState = OskAdminState.initial().copyWith(
          isAuthenticated: true,
          school: OskAdminTestFixtures.testSchoolProfile,
          students: const <OskAdminStudentRecord>[],
        );

        tester.view.physicalSize = const Size(1440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: OskAdminPassRateAnalyticsView(
                  adminState: prodState,
                  analyticsSummaryOverride: const OskSchoolAnalyticsSummary(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_admin_pass_rate_analytics_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_analytics_empty_state')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Brak jeszcze prób egzaminacyjnych kursantów'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_starostwo_simulator_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('school_weakness_heatmap')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'czyta real-time strumień analytics/summary i przelicza symulator rankingu Starostwa',
      (WidgetTester tester) async {
        final _FakeAnalyticsGateway gateway = _FakeAnalyticsGateway();
        addTearDown(gateway.dispose);

        final OskAdminState schoolState = OskAdminState.initial().copyWith(
          isAuthenticated: true,
          school: OskAdminTestFixtures.testSchoolProfile,
          students: OskAdminTestFixtures.buildDemo25Students(),
        );

        tester.view.physicalSize = const Size(1440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: OskAdminPassRateAnalyticsView(
                  adminState: schoolState,
                  analyticsGateway: gateway,
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('osk_analytics_loading_card')),
          findsOneWidget,
        );

        gateway.controller.add(_buildTestAnalyticsSummary());
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_starostwo_simulator_card')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów'),
          findsOneWidget,
        );

        final Text predictedWithGate = tester.widget<Text>(
          find.byKey(const Key('osk_analytics_predicted_pass_rate_value')),
        );
        final int rateWithGate = int.parse(
          (predictedWithGate.data ?? '0').replaceAll('%', ''),
        );
        expect(rateWithGate, greaterThan(86));

        final Finder gateSwitch =
            find.byKey(const Key('osk_analytics_gate_switch'));
        await tester.ensureVisible(gateSwitch);
        await tester.pumpAndSettle();
        await tester.tap(gateSwitch);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Włącz bramkę, aby podnieść wynik >86%'),
          findsOneWidget,
        );

        await tester.ensureVisible(gateSwitch);
        await tester.pumpAndSettle();
        await tester.tap(gateSwitch);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('osk_analytics_threshold_70')));
        await tester.pumpAndSettle();

        final Text predictedStrict = tester.widget<Text>(
          find.byKey(const Key('osk_analytics_predicted_pass_rate_value')),
        );
        final int rateStrict = int.parse(
          (predictedStrict.data ?? '0').replaceAll('%', ''),
        );
        expect(rateStrict, greaterThan(rateWithGate));
      },
    );

    testWidgets(
      'renderuje 22 działy z analytics/summary w SchoolWeaknessHeatmap, obsługuje filtrowanie i akcje',
      (WidgetTester tester) async {
        SchoolTopicWeaknessEntry? openedBoardTopic;
        SchoolTopicWeaknessEntry? sentPacketTopic;
        int? sentRecipients;

        final OskAdminState schoolState = OskAdminState.initial().copyWith(
          isAuthenticated: true,
          school: OskAdminTestFixtures.testSchoolProfile,
          students: OskAdminTestFixtures.buildDemo25Students(),
        );

        tester.view.physicalSize = const Size(1440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: OskAdminPassRateAnalyticsView(
                  adminState: schoolState,
                  analyticsSummaryOverride: _buildTestAnalyticsSummary(),
                  onOpenClassroomBoard: (SchoolTopicWeaknessEntry entry) {
                    openedBoardTopic = entry;
                  },
                  onSendRevisionPacket:
                      (SchoolTopicWeaknessEntry entry, int recipients) {
                    sentPacketTopic = entry;
                    sentRecipients = recipients;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('school_weakness_heatmap')),
          findsOneWidget,
        );

        for (int i = 1; i <= 22; i++) {
          expect(find.byKey(Key('osk_heatmap_topic_$i')), findsOneWidget);
        }

        expect(find.textContaining('19 błędów / 50 odpowiedzi'), findsOneWidget);

        final Finder boardBtn = find.byKey(const Key('osk_heatmap_board_btn_8'));
        await tester.ensureVisible(boardBtn);
        await tester.tap(boardBtn);
        await tester.pumpAndSettle();
        expect(openedBoardTopic?.topicNumber, 8);

        final Finder sendBtn =
            find.byKey(const Key('osk_heatmap_send_packet_btn_8'));
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(sentPacketTopic?.topicNumber, 8);
        expect(sentRecipients, greaterThan(0));
        expect(find.textContaining('✓ Wysłano pakiet'), findsOneWidget);

        final Finder searchField =
            find.byKey(const Key('osk_heatmap_search_field'));
        await tester.ensureVisible(searchField);
        await tester.enterText(searchField, 'B-35');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('osk_heatmap_topic_6')), findsOneWidget);
        expect(find.byKey(const Key('osk_heatmap_topic_16')), findsNothing);
      },
    );

    testWidgets(
      'wyświetla Top 10 pytań z analytics/summary i rozwija wyjaśnienie AI Instruktora',
      (WidgetTester tester) async {
        final OskAdminState schoolState = OskAdminState.initial().copyWith(
          isAuthenticated: true,
          school: OskAdminTestFixtures.testSchoolProfile,
          students: OskAdminTestFixtures.buildDemo25Students(),
        );

        tester.view.physicalSize = const Size(1440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: OskAdminPassRateAnalyticsView(
                  adminState: schoolState,
                  analyticsSummaryOverride: _buildTestAnalyticsSummary(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_top_10_failed_questions')),
          findsOneWidget,
        );

        for (int rank = 1; rank <= 10; rank++) {
          expect(
            find.byKey(Key('osk_top_question_card_$rank')),
            findsOneWidget,
          );
        }

        final Finder aiBtn2 = find.byKey(const Key('osk_top_question_ai_btn_2'));
        await tester.ensureVisible(aiBtn2);
        await tester.tap(aiBtn2);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('osk_top_question_ai_panel_2')),
          findsOneWidget,
        );
      },
    );
  });
}
