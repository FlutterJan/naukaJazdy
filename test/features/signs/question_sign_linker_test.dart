import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';

RoadSignRepository _buildTestSignRepository() {
  final repo = RoadSignRepository.detached();
  final Map<String, dynamic> payload = <String, dynamic>{
    'signs': <Map<String, dynamic>>[
      <String, dynamic>{
        'code': 'A-7',
        'category': 'warning',
        'namePl': 'Ustąp pierwszeństwa',
        'nameEn': 'Give way',
        'nameDe': 'Vorfahrt gewähren',
        'nameUk': 'Дати дорогу',
        'descriptionPl': 'Ostrzega o skrzyżowaniu z drogą z pierwszeństwem.',
        'legalRule': 'Kierujący zbliżający się do skrzyżowania jest obowiązany ustąpić pierwszeństwa.',
        'svgOrIconType': 'warning_a7',
        'wordTrapNotePl': 'Znak A-7 nie wymaga bezwzględnego zatrzymania, jeśli nic nie jedzie.',
        'penaltyInfoPl': 'Mandat 300 zł i 6 punktów karnych za nieustąpienie pierwszeństwa.',
      },
      <String, dynamic>{
        'code': 'B-20',
        'category': 'prohibition',
        'namePl': 'STOP',
        'nameEn': 'Stop',
        'nameDe': 'Halt',
        'nameUk': 'Стоп',
        'descriptionPl': 'Zakaz wjazdu na skrzyżowanie bez zatrzymania się.',
        'legalRule': 'Obowiązek zatrzymania pojazdu przed linią P-12 lub w miejscu widoczności.',
        'svgOrIconType': 'stop_b20',
        'wordTrapNotePl': 'Musisz zatrzymać koła do zera nawet przy pustej drodze.',
        'penaltyInfoPl': 'Mandat 300 zł i 8 punktów karnych.',
      },
      <String, dynamic>{
        'code': 'D-1',
        'category': 'information',
        'namePl': 'Droga z pierwszeństwem',
        'nameEn': 'Priority road',
        'nameDe': 'Vorfahrtstraße',
        'nameUk': 'Головна дорога',
        'descriptionPl': 'Oznacza początek lub kontynuację drogi z pierwszeństwem.',
        'legalRule': 'Masz pierwszeństwo na najbliższym skrzyżowaniu.',
        'svgOrIconType': 'info_d1',
      },
      <String, dynamic>{
        'code': 'T-6a',
        'category': 'plates',
        'namePl': 'Tabliczka wskazująca rzeczywisty przebieg drogi z pierwszeństwem',
        'nameEn': 'Priority road course plate',
        'nameDe': 'Zusatzzeichen Vorfahrtstraße',
        'nameUk': 'Табличка напрямку головної дороги',
        'descriptionPl': 'Wskazuje łamany przebieg drogi z pierwszeństwem.',
        'legalRule': 'Gruba linia oznacza drogę z pierwszeństwem.',
        'svgOrIconType': 'plate_t6a',
      },
      <String, dynamic>{
        'code': 'D-40',
        'category': 'information',
        'namePl': 'Strefa zamieszkania',
        'nameEn': 'Living street',
        'nameDe': 'Verkehrsberuhigter Bereich',
        'nameUk': 'Житлова зона',
        'descriptionPl': 'Oznacza wjazd do strefy zamieszkania (prędkość max 20 km/h).',
        'legalRule': 'Pieszy ma pierwszeństwo przed pojazdem na całej szerokości drogi.',
        'svgOrIconType': 'info_d40',
        'wordTrapNotePl': 'Wyjazd ze strefy zamieszkania to włączanie się do ruchu!',
        'penaltyInfoPl': 'Przekroczenie prędkości i nieustąpienie pieszemu: od 1500 zł.',
      },
      <String, dynamic>{
        'code': 'D-41',
        'category': 'information',
        'namePl': 'Koniec strefy zamieszkania',
        'nameEn': 'End of living street',
        'nameDe': 'Ende des verkehrsberuhigten Bereichs',
        'nameUk': 'Кінець житлової зони',
        'descriptionPl': 'Oznacza wyjazd ze strefy zamieszkania.',
        'legalRule': 'Wyjeżdżając ze strefy zamieszkania włączasz się do ruchu.',
        'svgOrIconType': 'info_d41',
      },
      <String, dynamic>{
        'code': 'P-4',
        'category': 'horizontal',
        'namePl': 'Linia podwójna ciągła',
        'nameEn': 'Double solid line',
        'nameDe': 'Doppellinie',
        'nameUk': 'Подвійна суцільна лінія',
        'descriptionPl': 'Rozdziela pasy ruchu o przeciwnych kierunkach.',
        'legalRule': 'Zabrania najeżdżania i przejeżdżania przez linię.',
        'svgOrIconType': 'horizontal_p4',
      },
      <String, dynamic>{
        'code': 'S-2',
        'category': 'traffic_lights',
        'namePl': 'Sygnalizator z sygnałem dopuszczającym skręcanie w kierunku wskazanym strzałką',
        'nameEn': 'Conditional green arrow signal',
        'nameDe': 'Grüner Pfeil',
        'nameUk': 'Світлофор із зеленою стрілкою',
        'descriptionPl': 'Warunkowy skręt przy czerwonym świetle.',
        'legalRule': 'Bezwzględne zatrzymanie przed sygnalizatorem i ustąpienie pierwszeństwa.',
        'svgOrIconType': 'signal_s2',
        'wordTrapNotePl': 'Brak zatrzymania przed zieloną strzałką S-2 kończy egzamin!',
        'penaltyInfoPl': 'Mandat 100 zł i 6 punktów karnych.',
      },
      <String, dynamic>{
        'code': 'C-12',
        'category': 'mandatory',
        'namePl': 'Ruch okrężny',
        'nameEn': 'Roundabout',
        'nameDe': 'Kreisverkehr',
        'nameUk': 'Круговий рух',
        'descriptionPl': 'Nakazuje ruch wokół wyspy w kierunku wskazanym strzałkami.',
        'legalRule': 'Zwykle występuje z A-7, ustępując pojazdom na rondzie.',
        'svgOrIconType': 'mandatory_c12',
      },
      <String, dynamic>{
        'code': 'A-8',
        'category': 'warning',
        'namePl': 'Skrzyżowanie o ruchu okrężnym',
        'nameEn': 'Roundabout ahead',
        'nameDe': 'Kreisverkehr voraus',
        'nameUk': 'Перехрестя з круговим рухом',
        'descriptionPl': 'Ostrzega przed skrzyżowaniem o ruchu okrężnym.',
        'legalRule': 'Zachowaj szczególną ostrożność przed rondem.',
        'svgOrIconType': 'warning_a8',
      },
      <String, dynamic>{
        'code': 'G-3',
        'category': 'additional',
        'namePl': 'Krzyż św. Andrzeja przed przejazdem kolejowym jednotorowym',
        'nameEn': 'Single-track railway crossbuck',
        'nameDe': 'Andreaskreuz eingleisig',
        'nameUk': 'Хрест святого Андрія (одна колія)',
        'descriptionPl': 'Wyznacza miejsce zatrzymania przed przejazdem jednotorowym.',
        'legalRule': 'Zatrzymaj się przed krzyżem G-3 gdy nadjeżdża pociąg.',
        'svgOrIconType': 'additional_g3',
      },
      <String, dynamic>{
        'code': 'A-9',
        'category': 'warning',
        'namePl': 'Przejazd kolejowy z zaporami',
        'nameEn': 'Level crossing with barriers',
        'nameDe': 'Bahnübergang mit Schranken',
        'nameUk': 'Залізничний переїзд зі шлагбаумом',
        'descriptionPl': 'Ostrzega o przejeździe kolejowym wyposażonym w zapory.',
        'legalRule': 'Zachowaj szczególną ostrożność przed przejazdem.',
        'svgOrIconType': 'warning_a9',
      },
      <String, dynamic>{
        'code': 'A-10',
        'category': 'warning',
        'namePl': 'Przejazd kolejowy bez zapór',
        'nameEn': 'Level crossing without barriers',
        'nameDe': 'Bahnübergang ohne Schranken',
        'nameUk': 'Залізничний переїзд без шлагбаума',
        'descriptionPl': 'Ostrzega o niestrzeżonym przejeździe kolejowym.',
        'legalRule': 'Upewnij się, że nie nadjeżdża pojazd szynowy.',
        'svgOrIconType': 'warning_a10',
      },
      <String, dynamic>{
        'code': 'B-36',
        'category': 'prohibition',
        'namePl': 'Zakaz zatrzymywania się',
        'nameEn': 'No stopping',
        'nameDe': 'Absolutes Haltverbot',
        'nameUk': 'Зупинку заборонено',
        'descriptionPl': 'Zabrania zatrzymywania pojazdu.',
        'legalRule': 'Dotyczy strony drogi po której znak stoi, w tym chodnika.',
        'svgOrIconType': 'prohibition_b36',
      },
    ],
  };
  repo.parseFromJsonString(jsonEncode(payload));
  return repo;
}

void main() {
  late RoadSignRepository testRepo;
  late QuestionSignLinkerService service;

  setUp(() {
    testRepo = _buildTestSignRepository();
    service = QuestionSignLinkerService.withRepository(testRepo);
  });

  group('QuestionSignLinkerService — testy jednostkowe', () {
    test('wykrywa jawne kody znaków w treści pytania i wyjaśnieniu', () {
      final signs = service.findRelatedSigns(
        questionText:
            'Czy widząc znak D-1 i tabliczkę T-6a musisz ustąpić pojazdowi przed znakiem A-7?',
        explanationPl:
            'Na skrzyżowaniu z B-20 obowiązuje bezwzględne zatrzymanie, a B-36 zakazuje postoju.',
        thematicCategory: 'Pierwszeństwo przejazdu',
      );

      expect(signs.length, 4);
      final codes = signs.map((s) => s.code).toList();
      expect(codes, containsAll(<String>['D-1', 'T-6a', 'A-7']));
    });

    test('rozpoznaje znaki po słowach kluczowych bez jawnych kodów', () {
      final livingZone = service.findRelatedSigns(
        questionText:
            'Jaka maksymalna prędkość obowiązuje w strefie zamieszkania?',
      );
      expect(livingZone.map((s) => s.code), contains('D-40'));

      final doubleLine = service.findRelatedSigns(
        questionText: 'Czy wolno najeżdżać na linię podwójną ciągłą?',
      );
      expect(doubleLine.map((s) => s.code), contains('P-4'));

      final greenArrow = service.findRelatedSigns(
        questionText:
            'Czy przed skrętem w prawo na zielonej strzałce musisz się zatrzymać?',
        thematicCategory: 'Sygnalizacja świetlna',
      );
      expect(greenArrow.map((s) => s.code), contains('S-2'));

      final roundabout = service.findRelatedSigns(
        questionText: 'Czy wjeżdżając na rondo włączasz lewy kierunkowskaz?',
      );
      expect(roundabout.map((s) => s.code), containsAll(<String>['C-12', 'A-8']));

      final railway = service.findRelatedSigns(
        questionText:
            'Jak należy zachować się przed przejazdem kolejowym bez zapór?',
      );
      expect(
        railway.map((s) => s.code),
        containsAll(<String>['G-3', 'A-9', 'A-10']),
      );
    });

    test('działa bezpośrednio na QuestionModel oraz AiQuestionContext', () {
      const question = QuestionModel(
        lp: 1,
        id: 1001,
        questionText: <String, String>{
          'pl': 'Czy przed znakiem STOP musisz zatrzymać pojazd?',
        },
        answers: <String, List<String>>{},
        correctAnswer: 'Tak',
        mediaFileName: '',
        mediaType: MediaType.none,
        licenseCategories: <String>['B'],
        thematicCategory: 'Znaki zakazu',
        explanationPl: 'Znak B-20 wymaga bezwzględnego zatrzymania.',
      );

      final qSigns = service.findRelatedSignsForQuestion(question);
      expect(qSigns.first.code, 'B-20');

      final aiCtx = AiQuestionContext.fromQuestionModel(
        question,
        languageCode: 'pl',
      );
      final aiSigns = service.findRelatedSignsForAiContext(aiCtx);
      expect(aiSigns.first.code, 'B-20');
    });
  });

  group('RelatedRoadSignsStrip — testy widżetowe', () {
    testWidgets(
      'wyświetla tarcze znaków, kod, nazwę i tag Pułapka WORD oraz otwiera BottomSheet na mobile',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final signs = <RoadSignModel>[
          testRepo.getSignByCode('A-7')!,
          testRepo.getSignByCode('S-2')!,
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: RelatedRoadSignsStrip(signs: signs),
            ),
          ),
        );

        expect(find.byKey(const Key('related_road_signs_strip')), findsOneWidget);
        expect(find.byType(RoadSignBadge), findsNWidgets(2));
        expect(find.text('A-7'), findsOneWidget);
        expect(find.text('S-2'), findsOneWidget);
        expect(find.text('Ustąp pierwszeństwa'), findsOneWidget);
        expect(find.text('Pułapka WORD'), findsNWidgets(2));

        await tester.tap(find.byKey(const Key('related_sign_chip_A-7')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('related_sign_detail_modal_A-7')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Mandat 300 zł i 6 punktów karnych'),
          findsOneWidget,
        );
        expect(
          find.textContaining('ustąpić pierwszeństwa'),
          findsWidgets,
        );

        await tester.ensureVisible(
          find.byKey(const Key('related_sign_detail_continue_button')),
        );
        await tester.tap(
          find.byKey(const Key('related_sign_detail_continue_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('related_sign_detail_modal_A-7')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'otwiera Dialog na laptopie (>= 1024 px) po kliknięciu znaku',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final signs = <RoadSignModel>[
          testRepo.getSignByCode('D-40')!,
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: RelatedRoadSignsStrip(signs: signs),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('related_sign_chip_D-40')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(
          find.byKey(const Key('related_sign_detail_modal_D-40')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Wyjazd ze strefy zamieszkania'),
          findsOneWidget,
        );
      },
    );
  });
}
