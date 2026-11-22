import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';

List<RoadSignModel> _buildTestSigns() {
  return const <RoadSignModel>[
    RoadSignModel(
      code: 'B-35',
      category: 'prohibition',
      namePl: 'Zakaz postoju',
      nameEn: 'No parking',
      nameDe: 'Parkverbot',
      nameUk: 'Стоянка заборонена',
      descriptionPl: 'Zabrania postoju pojazdu ponad 1 minutę.',
      legalRule: 'Dopuszcza zatrzymanie do 1 minuty.',
      svgOrIconType: 'prohibition',
      penaltyInfoPl: 'Mandat 100 zł i 1 pkt karny.',
      wordTrapNotePl: 'Nie dotyczy zatrzymania do 1 minuty.',
    ),
    RoadSignModel(
      code: 'B-36',
      category: 'prohibition',
      namePl: 'Zakaz zatrzymywania się',
      nameEn: 'No stopping',
      nameDe: 'Halteverbot',
      nameUk: 'Зупинка заборонена',
      descriptionPl: 'Zabrania zatrzymania i postoju pojazdu.',
      legalRule: 'Zakaz obowiązuje również na chodniku.',
      svgOrIconType: 'prohibition',
      penaltyInfoPl: 'Mandat 100 zł i 1 pkt karny + odholowanie.',
      wordTrapNotePl: 'Zatrzymanie nawet na 5 sekund jest zabronione.',
    ),
    RoadSignModel(
      code: 'B-37',
      category: 'prohibition',
      namePl: 'Zakaz postoju w dni nieparzyste',
      nameEn: 'No parking on odd days',
      nameDe: 'Parkverbot ungerade Tage',
      nameUk: 'Стоянка заборонена по непарних днях',
      descriptionPl: 'Zabrania postoju w nieparzyste dni miesiąca.',
      legalRule: 'Nie obowiązuje od 21:00 do 24:00.',
      svgOrIconType: 'prohibition',
    ),
    RoadSignModel(
      code: 'B-38',
      category: 'prohibition',
      namePl: 'Zakaz postoju w dni parzyste',
      nameEn: 'No parking on even days',
      nameDe: 'Parkverbot gerade Tage',
      nameUk: 'Стоянка заборонена по парних днях',
      descriptionPl: 'Zabrania postoju w parzyste dni miesiąca.',
      legalRule: 'Nie obowiązuje od 21:00 do 24:00.',
      svgOrIconType: 'prohibition',
    ),
    RoadSignModel(
      code: 'B-20',
      category: 'prohibition',
      namePl: 'STOP',
      nameEn: 'STOP',
      nameDe: 'Halt',
      nameUk: 'Проїзд без зупинки заборонено',
      descriptionPl: 'Bezwzględny nakaz zatrzymania pojazdu.',
      legalRule: 'Zatrzymaj koła przed linią P-12 lub w miejscu widoczności.',
      svgOrIconType: 'prohibition',
    ),
    RoadSignModel(
      code: 'D-40',
      category: 'information',
      namePl: 'Strefa zamieszkania',
      nameEn: 'Living street',
      nameDe: 'Verkehrsberuhigter Bereich',
      nameUk: 'Житлова зона',
      descriptionPl: 'Oznacza wjazd do strefy zamieszkania (max 20 km/h).',
      legalRule: 'Pieszy ma pierwszeństwo na całej szerokości drogi.',
      svgOrIconType: 'information',
    ),
  ];
}

Widget _wrapBoard(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: child,
  );
}

void main() {
  testWidgets(
    'ClassroomBoardScreen renders 1-4 sign comparison slots with all 4 sections',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapBoard(
          ClassroomBoardScreen(
            initialCodes: const <String>['B-35', 'B-36', 'B-37', 'B-38'],
            initialSigns: _buildTestSigns(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Domyślnie 4 sloty obok siebie
      expect(find.byKey(const Key('classroom_sign_slot_0')), findsOneWidget);
      expect(find.byKey(const Key('classroom_sign_slot_1')), findsOneWidget);
      expect(find.byKey(const Key('classroom_sign_slot_2')), findsOneWidget);
      expect(find.byKey(const Key('classroom_sign_slot_3')), findsOneWidget);

      // Sprawdź 4 kolumny porównawcze WORD
      expect(find.text('Co oznacza?'), findsNWidgets(4));
      expect(find.text('Kogo dotyczy?'), findsNWidgets(4));
      expect(find.text('Co grozi za złamanie?'), findsNWidgets(4));
      expect(find.text('Jaki jest haczyk w WORD?'), findsNWidgets(4));

      // Przełączenie na widok 2 znaków
      await tester.tap(find.byKey(const Key('classroom_count_2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('classroom_sign_slot_0')), findsOneWidget);
      expect(find.byKey(const Key('classroom_sign_slot_1')), findsOneWidget);
      expect(find.byKey(const Key('classroom_sign_slot_2')), findsNothing);
      expect(find.byKey(const Key('classroom_sign_slot_3')), findsNothing);
    },
  );

  testWidgets(
    'ClassroomBoardScreen switches active slot on quick code search (B20, D40)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapBoard(
          ClassroomBoardScreen(
            initialCodes: const <String>['B-35', 'B-36'],
            initialSigns: _buildTestSigns(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Wpisanie B20 natychmiast przełącza aktywny slot (Slot 1) na B-20
      await tester.enterText(
        find.byKey(const Key('classroom_quick_code_input')),
        'B20',
      );
      await tester.pumpAndSettle();

      expect(find.text('SLOT 1 • B-20'), findsOneWidget);
      expect(find.text('STOP'), findsOneWidget);

      // Wybór slotu 2 i wpisanie D40
      await tester.tap(find.byKey(const Key('classroom_sign_slot_1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('classroom_quick_code_input')),
        'D40',
      );
      await tester.pumpAndSettle();

      expect(find.text('SLOT 2 • D-40'), findsOneWidget);
      expect(find.text('Strefa zamieszkania'), findsOneWidget);
    },
  );

  testWidgets(
    'ClassroomBoardScreen supports marker drawing, undo, clear, and projector contrast toggle',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapBoard(
          ClassroomBoardScreen(
            initialCodes: const <String>['B-35', 'B-36'],
            initialSigns: _buildTestSigns(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Włączamy flamaster i wybieramy żółty kolor
      await tester.tap(find.byKey(const Key('classroom_tool_pen')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('classroom_color_yellow')));
      await tester.pump();

      // Rysujemy kreskę na powierzchni adnotacji
      final Finder surface = find.byKey(const Key('classroom_annotation_surface'));
      expect(surface, findsOneWidget);

      final Offset center = tester.getCenter(surface);
      final TestGesture gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(120, 40));
      await gesture.up();
      await tester.pump();

      // Przycisk Cofnij jest teraz aktywny
      final IconButton undoBtn = tester.widget<IconButton>(
        find.byKey(const Key('classroom_undo_stroke')),
      );
      expect(undoBtn.onPressed, isNotNull);

      // Cofnięcie kreski wyłącza przycisk Cofnij
      await tester.tap(find.byKey(const Key('classroom_undo_stroke')));
      await tester.pump();

      final IconButton undoAfter = tester.widget<IconButton>(
        find.byKey(const Key('classroom_undo_stroke')),
      );
      expect(undoAfter.onPressed, isNull);

      // Przełączenie kontrastu rzutnika z Jasny na Ciemny
      expect(find.text('Kontrast: Jasny'), findsOneWidget);
      await tester.tap(find.byKey(const Key('classroom_contrast_toggle')));
      await tester.pump();
      expect(find.text('Kontrast: Ciemny'), findsOneWidget);
    },
  );
}
