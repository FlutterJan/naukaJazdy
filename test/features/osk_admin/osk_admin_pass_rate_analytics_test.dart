import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/osk_admin_test_fixtures.dart';

Future<void> _pumpAnalyticsTabInLiveDemo(
  WidgetTester tester, {
  Size surfaceSize = const Size(1440, 960),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OskAdminPortalScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  container.read(oskAdminStateProvider.notifier).seedDemoStateForTesting(
        school: OskAdminTestFixtures.testSchoolProfile,
        students: OskAdminTestFixtures.buildDemo25Students(),
        instructors: OskAdminTestFixtures.testInstructors,
      );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('osk_admin_tab_analytics')));
  await tester.pumpAndSettle();
}

void main() {
  group('OskAdminPassRateAnalyticsView', () {
    testWidgets(
      'renderuje symulator rankingu Starostwa i dynamicznie przelicza zdawalność po zmianie bramki',
      (WidgetTester tester) async {
        await _pumpAnalyticsTabInLiveDemo(tester);

        expect(
          find.byKey(const Key('osk_admin_pass_rate_analytics_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('osk_starostwo_simulator_card')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów'),
          findsOneWidget,
        );

        // Domyślnie bramka włączona -> przewidywana zdawalność > 86%
        final Text predictedWithGate = tester.widget<Text>(
          find.byKey(const Key('osk_analytics_predicted_pass_rate_value')),
        );
        final int rateWithGate = int.parse(
          (predictedWithGate.data ?? '0').replaceAll('%', ''),
        );
        expect(rateWithGate, greaterThan(86));

        // Wyłączenie bramki obniża przewidywaną zdawalność do poziomu bazowego (~54%)
        final Finder gateSwitch = find.byKey(const Key('osk_analytics_gate_switch'));
        await tester.ensureVisible(gateSwitch);
        await tester.pumpAndSettle();
        await tester.tap(gateSwitch);
        await tester.pumpAndSettle();
        expect(find.textContaining('Włącz bramkę, aby podnieść wynik >86%'), findsOneWidget);

        // Ponowne włączenie i podniesienie progu na 70/74 pkt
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
      'renderuje 22 działy w SchoolWeaknessHeatmap, obsługuje filtrowanie, sortowanie i oba przyciski akcji',
      (WidgetTester tester) async {
        SchoolTopicWeaknessEntry? openedBoardTopic;
        SchoolTopicWeaknessEntry? sentPacketTopic;
        int? sentRecipients;

        final OskAdminState demoState = OskAdminState.initial().copyWith(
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
                  adminState: demoState,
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

        // Wszystkie 22 działy tematyczne są obecne
        for (int i = 1; i <= 22; i++) {
          expect(find.byKey(Key('osk_heatmap_topic_$i')), findsOneWidget);
        }

        // Test obu przycisków przy dziale nr 8 (Pierwszeństwo na skrzyżowaniach)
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

        // Filtrowanie po kodzie znaku B-35 zostawia tylko pasujący dział
        final Finder searchField =
            find.byKey(const Key('osk_heatmap_search_field'));
        await tester.ensureVisible(searchField);
        await tester.enterText(searchField, 'B-35');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('osk_heatmap_topic_2')), findsOneWidget);
        expect(find.byKey(const Key('osk_heatmap_topic_16')), findsNothing);
      },
    );

    testWidgets(
      'wyświetla Top 10 pytań z bazy Ministerstwa i pozwala rozwijać wyjaśnienie AI Instruktora',
      (WidgetTester tester) async {
        final OskAdminState demoState = OskAdminState.initial().copyWith(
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
                child: OskAdminPassRateAnalyticsView(adminState: demoState),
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

        // Pytanie #1 jest domyślnie rozwinięte, rozwińmy pytanie #2
        final Finder aiBtn2 = find.byKey(const Key('osk_top_question_ai_btn_2'));
        await tester.ensureVisible(aiBtn2);
        await tester.tap(aiBtn2);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('§ 96 ust. 3 Rozporządzenia'),
          findsOneWidget,
        );
      },
    );
  });
}
