import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_detail_screen.dart';
import 'package:nauka_jazdy/features/signs/road_sign_quiz_screen.dart';
import 'package:nauka_jazdy/features/signs/widgets/broken_priority_simulator.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Grupa wyników w globalnej palecie szybkiego dostępu `Cmd+K / Ctrl+K`.
enum CommandPaletteGroup {
  features('Funkcje i Symulatory'),
  roadSigns('Znaki Drogowe'),
  oskLectures('Wykłady Kursu OSK'),
  questionSearch('Wyszukiwarka Pytań');

  final String labelPl;
  const CommandPaletteGroup(this.labelPl);
}

/// Pojedynczy element indeksowany przez [GlobalCommandPaletteIndex].
@immutable
class CommandPaletteItem {
  final String id;
  final CommandPaletteGroup group;
  final String title;
  final String subtitle;
  final List<String> keywords;
  final String? route;
  final RoadSignModel? roadSign;
  final OskModule? oskModule;
  final IconData? icon;
  final Color? accentColor;
  final String? badgeText;
  final bool isRecommendedShortcut;
  final Future<void> Function(BuildContext context)? customExecutor;

  const CommandPaletteItem({
    required this.id,
    required this.group,
    required this.title,
    required this.subtitle,
    this.keywords = const <String>[],
    this.route,
    this.roadSign,
    this.oskModule,
    this.icon,
    this.accentColor,
    this.badgeText,
    this.isRecommendedShortcut = false,
    this.customExecutor,
  });
}

/// Sekcja wyników pogrupowana nagłówkiem [group] i listą elementów.
@immutable
class CommandPaletteSection {
  final CommandPaletteGroup? group;
  final String headerTitle;
  final List<CommandPaletteItem> items;

  const CommandPaletteSection({
    this.group,
    required this.headerTitle,
    required this.items,
  });
}

/// Zindeksowane wyniki wyszukiwania z gotową spłaszczoną listą do nawigacji `↑/↓`.
@immutable
class CommandPaletteSearchResult {
  final List<CommandPaletteSection> sections;
  final List<CommandPaletteItem> flatItems;

  const CommandPaletteSearchResult({
    required this.sections,
    required this.flatItems,
  });
}

/// Serwis indeksujący w czasie O(N) dla 4 grup zasobów aplikacji:
/// 1) Funkcje i Symulatory (36 pozycji),
/// 2) Znaki Drogowe (418 znaków z [RoadSignRepository]),
/// 3) Wykłady Kursu OSK (22 moduły z [OskCourseCurriculumCatalog]),
/// 4) Szybki skok do Wyszukiwarki Pytań (`/learn/search`).
class GlobalCommandPaletteIndex {
  final RoadSignRepository roadSignRepository;
  final QuestionRepository questionRepository;
  final List<OskModule> oskModules;
  final int languageIndex;
  final String licenseCode;

  GlobalCommandPaletteIndex({
    RoadSignRepository? roadSignRepository,
    QuestionRepository? questionRepository,
    List<OskModule>? oskModules,
    this.languageIndex = 0,
    this.licenseCode = 'B',
  })  : roadSignRepository = roadSignRepository ?? RoadSignRepository.instance,
        questionRepository = questionRepository ?? QuestionRepository.instance,
        oskModules = oskModules ?? OskCourseCurriculumCatalog.allModules;

  /// Zwraca 6 najpopularniejszych skrótów wyświetlanych przy pustym polu wyszukiwania.
  List<CommandPaletteItem> get recommendedShortcuts => builtInFeatures
      .where((CommandPaletteItem item) => item.isRecommendedShortcut)
      .take(6)
      .toList(growable: false);

  /// Kompletny katalog 36 funkcji i symulatorów dostępnych z palety `Cmd+K`.
  static final List<CommandPaletteItem> builtInFeatures = <CommandPaletteItem>[
    const CommandPaletteItem(
      id: 'feature_exam_word',
      group: CommandPaletteGroup.features,
      title: 'Egzamin Państwowy WORD (32 pytania)',
      subtitle: 'Symulacja 1:1 ze stoperem i progiem zdania 68/74 pkt',
      keywords: <String>[
        'egzamin',
        'word',
        'test',
        'symulacja',
        'panstwowy',
        '32',
        '74',
      ],
      route: '/exam/simulation/-1',
      icon: CupertinoIcons.doc_checkmark_fill,
      accentColor: AppColors.primary,
      badgeText: 'WORD 1:1',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_yard_simulator',
      group: CommandPaletteGroup.features,
      title: 'Symulator Placu Manewrowego / Łuk 2D',
      subtitle: 'Łuk z suwakiem, 3 parkowania, górka 0,2 m i 12 błędów WORD',
      keywords: <String>[
        'plac',
        'luk',
        'manewrowy',
        'parkowanie',
        'koperta',
        'gorka',
        'symulator',
      ],
      route: '/osk/yard-simulator',
      icon: Icons.directions_car_filled_rounded,
      accentColor: AppColors.secondary,
      badgeText: 'PLAC 2D',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_first_aid',
      group: CommandPaletteGroup.features,
      title: 'Pierwsza Pomoc RKO / AED',
      subtitle: 'Metronom RKO 30:2 (110 BPM), defibrylator AED i 7 scenariuszy',
      keywords: <String>[
        'rko',
        'aed',
        'pierwsza pomoc',
        'resuscytacja',
        'metronom',
        'heimlich',
        'wypadek',
      ],
      route: '/osk/first-aid',
      icon: Icons.medical_services_rounded,
      accentColor: AppColors.error,
      badgeText: 'RKO 30:2',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_penalty_calculator',
      group: CommandPaletteGroup.features,
      title: 'Kalkulator Punktów Karnych i Mandatów 2026',
      subtitle: 'Taryfikator prędkości, recydywa 2x i limit 20/24 punktów',
      keywords: <String>[
        'kalkulator',
        'mandaty',
        'punkty karne',
        'recydywa',
        'predkosc',
        'taryfikator',
        '2026',
      ],
      route: '/compendium/penalty-simulator',
      icon: Icons.calculate_rounded,
      accentColor: AppColors.warning,
      badgeText: '2026',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_flashcards',
      group: CommandPaletteGroup.features,
      title: 'Fiszki Egzaminacyjne SM-2',
      subtitle: 'Szybkie karty pamięciowe z podstawą prawną i znakami SVG',
      keywords: <String>[
        'fiszki',
        'flashcards',
        'karty',
        'sm-2',
        'powtorka',
      ],
      route: '/learn/flashcards',
      icon: Icons.style_rounded,
      accentColor: AppColors.proPurple,
      badgeText: 'SM-2',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_question_search',
      group: CommandPaletteGroup.features,
      title: 'Wyszukiwarka Pytań (Baza 3549)',
      subtitle: 'Szukaj po numerze #ID, kodzie znaku lub frazie pytania',
      keywords: <String>[
        'szukaj',
        'pytania',
        'baza',
        'dane1',
        'id',
        'wyszukiwarka',
      ],
      route: '/learn/search',
      icon: CupertinoIcons.search,
      accentColor: AppColors.primary,
      badgeText: '3549',
      isRecommendedShortcut: true,
    ),
    const CommandPaletteItem(
      id: 'feature_exam_hub',
      group: CommandPaletteGroup.features,
      title: 'Centrum Egzaminów i 40 Arkuszy WORD',
      subtitle: 'Arkusze predefiniowane, tryby stresu WORD i historia',
      keywords: <String>['arkusze', 'egzaminy', 'word', 'centrum', 'zestawy'],
      route: '/exam',
      icon: CupertinoIcons.doc_text_fill,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_custom_exam',
      group: CommandPaletteGroup.features,
      title: 'Kreator Własnego Egzaminu',
      subtitle: 'Wybierz działy tematyczne, liczbę pytań (10–50) i zegar',
      keywords: <String>['kreator', 'wlasny egzamin', 'custom', 'zestaw'],
      route: '/exam/custom',
      icon: Icons.tune_rounded,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_exam_history',
      group: CommandPaletteGroup.features,
      title: 'Historia Egzaminów WORD',
      subtitle: 'Przegląd ukończonych symulacji i błędnych odpowiedzi',
      keywords: <String>['historia', 'wyniki', 'archiwum', 'egzaminy'],
      route: '/exam/history',
      icon: Icons.history_rounded,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_top_traps',
      group: CommandPaletteGroup.features,
      title: 'Top 100 Pułapek Egzaminacyjnych WORD',
      subtitle: 'Najbardziej podchwytliwe pytania za 3 i 2 pkt na egzaminie',
      keywords: <String>['top 100', 'pulapki', 'podchwytliwe', 'trudne'],
      route: '/learn/traps',
      icon: Icons.warning_amber_rounded,
      accentColor: AppColors.warning,
      badgeText: 'TOP 100',
    ),
    const CommandPaletteItem(
      id: 'feature_dashboard_lights_sim',
      group: CommandPaletteGroup.features,
      title: 'Wirtualny Kokpit — 32 Kontrolki Deski',
      subtitle: 'Symulator 32 kontrolek (czerwone, żółte, zielone) + quiz',
      keywords: <String>[
        'kontrolki',
        'kokpit',
        'deska rozdzielcza',
        'lampki',
        'abs',
        'olej',
        'check engine',
      ],
      route: '/osk/dashboard-lights',
      icon: Icons.speed_rounded,
      accentColor: AppColors.error,
      badgeText: '32 IKONY',
    ),
    const CommandPaletteItem(
      id: 'feature_dashboard_lights_compendium',
      group: CommandPaletteGroup.features,
      title: 'Kontrolki i Wskaźniki (Kompendium)',
      subtitle: 'Szybki przegląd ikon ostrzegawczych i informacyjnych',
      keywords: <String>['kontrolki', 'wskazniki', 'deska', 'awaria'],
      route: '/knowledge/lights',
      icon: Icons.dashboard_outlined,
      accentColor: AppColors.warning,
    ),
    const CommandPaletteItem(
      id: 'feature_voice_examiner',
      group: CommandPaletteGroup.features,
      title: 'AI Egzaminator Głosowy (Plac WORD)',
      subtitle: 'Komendy głosowe Zadania 1: płyny, światła i przygotowanie',
      keywords: <String>[
        'egzaminator',
        'glosowy',
        'komendy',
        'plac',
        'zadanie 1',
      ],
      route: '/osk/voice-examiner',
      icon: Icons.record_voice_over_rounded,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_under_hood',
      group: CommandPaletteGroup.features,
      title: 'Pod Maską i Światła (Zadanie 1 WORD)',
      subtitle: 'Interaktywna komora silnika, płyny eksploatacyjne i światła',
      keywords: <String>[
        'pod maska',
        'silnik',
        'plyny',
        'swiatla',
        'zadanie 1',
        'praktyka',
      ],
      route: '/knowledge/practical',
      icon: Icons.build_circle_outlined,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_word_cars',
      group: CommandPaletteGroup.features,
      title: 'Atlas Samochodów Egzaminacyjnych WORD',
      subtitle: '5 modeli aut (Yaris, Clio, i20, Corsa, Fabia) i komory silnika',
      keywords: <String>[
        'samochody',
        'auta',
        'atlas',
        'yaris',
        'clio',
        'hyundai',
        'fabia',
      ],
      route: '/osk/word-cars',
      icon: CupertinoIcons.car_detailed,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_intersection_lab',
      group: CommandPaletteGroup.features,
      title: 'Laboratorium 30 Skrzyżowań WORD 2D',
      subtitle: 'Klikalna kolejność przejazdu 1→2→3→4 z symulacją kolizji',
      keywords: <String>[
        'skrzyzowania',
        'laboratorium',
        'pierwszenstwo',
        'tramwaj',
        'rondo',
        '2d',
      ],
      route: '/osk/intersection-lab',
      icon: Icons.alt_route_rounded,
      accentColor: AppColors.primary,
      badgeText: '30 SCEN',
    ),
    CommandPaletteItem(
      id: 'feature_broken_priority',
      group: CommandPaletteGroup.features,
      title: 'Symulator Łamanego Pierwszeństwa 2D',
      subtitle: 'Interaktywne skrzyżowania D-1 + T-6a..T-6d, A-7 i B-20',
      keywords: const <String>[
        'lamane pierwszenstwo',
        't-6a',
        't-6c',
        'd-1',
        'symulator',
        'skrzyzowanie',
      ],
      route: '/knowledge/broken-priority',
      icon: Icons.turn_right_rounded,
      accentColor: AppColors.warning,
      customExecutor: (BuildContext context) async {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => const BrokenPrioritySimulatorScreen(),
          ),
        );
      },
    ),
    const CommandPaletteItem(
      id: 'feature_intersections_guide',
      group: CommandPaletteGroup.features,
      title: 'Przewodnik po Skrzyżowaniach i Pierwszeństwie',
      subtitle: 'Równorzędne, z sygnalizacją, ronda i tramwaje',
      keywords: <String>['skrzyzowania', 'przewodnik', 'regula prawej reki'],
      route: '/knowledge/intersections',
      icon: Icons.fork_right_rounded,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_braking_lab',
      group: CommandPaletteGroup.features,
      title: 'Fizyka Drogi Zatrzymania i Hamowania',
      subtitle: 'Czas reakcji, droga hamowania, nawierzchnia sucha/mokra/lód',
      keywords: <String>[
        'hamowanie',
        'droga zatrzymania',
        'fizyka',
        'predkosc',
        'lod',
        'reakcja',
      ],
      route: '/osk/braking-lab',
      icon: Icons.compress_rounded,
      accentColor: AppColors.error,
    ),
    const CommandPaletteItem(
      id: 'feature_cheatsheet',
      group: CommandPaletteGroup.features,
      title: 'Ściąga PoRD 2026 (Prędkości i Przepisy)',
      subtitle: 'Limity prędkości, trójkąt Art. 50, alkohol i badania',
      keywords: <String>[
        'sciaga',
        'pord',
        'kodeks',
        'predkosci',
        'alkohol',
        'przepisy',
      ],
      route: '/knowledge/cheatsheet',
      icon: Icons.menu_book_rounded,
      accentColor: AppColors.success,
    ),
    const CommandPaletteItem(
      id: 'feature_mistake_clinic',
      group: CommandPaletteGroup.features,
      title: 'Klinika Błędów AI (Terapia Naprawcza)',
      subtitle: 'Diagnoza luk wiedzy i 3-minutowy trening naprawczy',
      keywords: <String>['klinika', 'bledy', 'ai', 'naprawa', 'terapia'],
      route: '/osk/mistake-clinic',
      icon: Icons.healing_rounded,
      accentColor: AppColors.error,
    ),
    const CommandPaletteItem(
      id: 'feature_osk_course',
      group: CommandPaletteGroup.features,
      title: 'Twój Kurs OSK 30h — Przepustka do Auta',
      subtitle: '22 moduły e-wykładów, sprawdziany i egzamin wewnętrzny',
      keywords: <String>['kurs osk', 'wyklady', '30h', 'przepustka'],
      route: '/osk/course',
      icon: CupertinoIcons.rosette,
      accentColor: AppColors.primary,
      badgeText: 'E-KURS',
    ),
    const CommandPaletteItem(
      id: 'feature_car_pass_qr',
      group: CommandPaletteGroup.features,
      title: 'Przepustka do Auta QR',
      subtitle: 'Cyfrowy certyfikat dopuszczenia do jazd z kodem QR i SHA-256',
      keywords: <String>['przepustka', 'qr', 'auto', 'jazdy', 'certyfikat'],
      route: '/osk/car-pass',
      icon: Icons.qr_code_2_rounded,
      accentColor: AppColors.success,
      badgeText: 'QR',
    ),
    const CommandPaletteItem(
      id: 'feature_pkk_guide',
      group: CommandPaletteGroup.features,
      title: 'Przewodnik PKK 2026 (Formalności)',
      subtitle: '7 kroków od lekarza i zdjęcia po numer PKK i odbiór prawa jazdy',
      keywords: <String>[
        'pkk',
        'przewodnik',
        'formalnosci',
        'lekarz',
        'badania',
        'zdjecie',
        'starostwo',
      ],
      route: '/osk/pkk-guide',
      icon: Icons.badge_outlined,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_training_card',
      group: CommandPaletteGroup.features,
      title: 'Elektroniczna Karta Zajęć OSK',
      subtitle: 'Zestawienie 30h teorii, pierwszej pomocy i 30h jazd',
      keywords: <String>['karta zajec', 'teoria', 'praktyka', 'a4'],
      route: '/osk/training-card',
      icon: Icons.assignment_turned_in_outlined,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_driving_lessons',
      group: CommandPaletteGroup.features,
      title: 'Dziennik 30h Jazd Praktycznych',
      subtitle: 'Rejestr godzin za kierownicą i karta 20 zadań WORD',
      keywords: <String>['dziennik', 'jazdy', '30h', 'godziny', 'praktyczne'],
      route: '/knowledge/lessons',
      icon: Icons.event_note_rounded,
      accentColor: AppColors.success,
    ),
    const CommandPaletteItem(
      id: 'feature_booking',
      group: CommandPaletteGroup.features,
      title: 'Rezerwacja Jazd Praktycznych OSK',
      subtitle: 'Tygodniowy grafik okienek 2h i rezerwacje z instruktorem',
      keywords: <String>['rezerwacja', 'grafik', 'terminy', 'jazdy'],
      route: '/osk/booking',
      icon: Icons.calendar_month_rounded,
      accentColor: AppColors.primary,
    ),
    CommandPaletteItem(
      id: 'feature_classroom_board',
      group: CommandPaletteGroup.features,
      title: 'Tablica Wykładowcy 16:9 (Rzutnik OSK)',
      subtitle: 'Porównywarka 1–4 znaków, wskaźnik laserowy i flamaster',
      keywords: const <String>[
        'tablica wykladowcy',
        '16:9',
        'rzutnik',
        'wykladowca',
        'laser',
        'flamaster',
      ],
      route: '/knowledge/classroom-board',
      icon: Icons.cast_for_education_rounded,
      accentColor: AppColors.proPurple,
      badgeText: '16:9',
      customExecutor: (BuildContext context) async {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => const ClassroomBoardScreen(),
          ),
        );
      },
    ),
    const CommandPaletteItem(
      id: 'feature_signs_catalog',
      group: CommandPaletteGroup.features,
      title: 'Katalog Znaków Drogowych 1:1 (10 Kategorii)',
      subtitle: 'Pełna baza znaków ostrzegawczych, zakazu, nakazu i tabliczek',
      keywords: <String>['znaki', 'katalog', 'kategorie', 'baza znakow'],
      route: '/knowledge',
      icon: CupertinoIcons.compass_fill,
      accentColor: AppColors.success,
    ),
    const CommandPaletteItem(
      id: 'feature_signs_quiz',
      group: CommandPaletteGroup.features,
      title: 'Quiz Znaków Drogowych na Czas',
      subtitle: 'Trening błyskawicznego rozpoznawania tarcz znaków',
      keywords: <String>['quiz', 'znaki', 'test znakow', 'na czas'],
      route: '/knowledge/quiz',
      icon: Icons.bolt_rounded,
      accentColor: AppColors.warning,
    ),
    CommandPaletteItem(
      id: 'feature_twin_signs',
      group: CommandPaletteGroup.features,
      title: '25 Par Bliźniaczych Znaków WORD',
      subtitle: 'Pojedynek różnic np. B-35 vs B-36, D-40 vs D-42',
      keywords: const <String>['blizniacze', 'pary', 'podobne', 'pojedynek'],
      route: '/knowledge/twin-signs',
      icon: Icons.compare_rounded,
      accentColor: AppColors.secondary,
      customExecutor: (BuildContext context) async {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => const RoadSignQuizScreen(
              initialMode: RoadSignQuizMode.twinSigns,
            ),
          ),
        );
      },
    ),
    const CommandPaletteItem(
      id: 'feature_glossary',
      group: CommandPaletteGroup.features,
      title: 'Słownik Obcokrajowca WORD (PL ↔ UA / EN / DE)',
      subtitle: '144 pojęcia kodeksowe i komendy egzaminatora z lektorem PL',
      keywords: <String>[
        'slownik',
        'obcokrajowiec',
        'tlumaczenie',
        'ua',
        'en',
        'de',
      ],
      route: '/osk/glossary',
      icon: Icons.translate_rounded,
      accentColor: AppColors.secondary,
    ),
    const CommandPaletteItem(
      id: 'feature_motorcycle',
      group: CommandPaletteGroup.features,
      title: 'Moduł Motocyklowy Kat. A / A1 / A2 / AM',
      subtitle: 'Przeciwskręt, ósemka, bramki 30/50 km/h i strój WORD',
      keywords: <String>['motocykl', 'kat a', 'a1', 'a2', 'am', 'osemka'],
      route: '/osk/motorcycle',
      icon: Icons.two_wheeler_rounded,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_truck_bus',
      group: CommandPaletteGroup.features,
      title: 'Moduł Zawodowy Kat. C / C+E / D (Tachograf)',
      subtitle: 'Czas pracy WE 561/2006, mocowanie ładunków EN 12195-1',
      keywords: <String>[
        'ciezarowka',
        'autobus',
        'kat c',
        'kat d',
        'tachograf',
        'we 561',
      ],
      route: '/osk/truck-bus',
      icon: Icons.local_shipping_rounded,
      accentColor: AppColors.warning,
    ),
    const CommandPaletteItem(
      id: 'feature_tractor_trailer',
      group: CommandPaletteGroup.features,
      title: 'Moduł Kat. T i Przyczepy B+E',
      subtitle: 'Art. 62 PoRD, masy przyczep, sprzęganie i pneumatyka',
      keywords: <String>['kat t', 'ciagnik', 'traktor', 'przyczepa', 'b+e'],
      route: '/osk/tractor-trailer',
      icon: Icons.agriculture_rounded,
      accentColor: AppColors.success,
    ),
    const CommandPaletteItem(
      id: 'feature_review_center',
      group: CommandPaletteGroup.features,
      title: 'Centrum Powtórek i Moje Błędy',
      subtitle: 'Powtórki SM-2 na dziś, błędne odpowiedzi i zapisane pytania',
      keywords: <String>['powtorki', 'bledy', 'zapisane', 'ulubione'],
      route: '/learn/saved',
      icon: CupertinoIcons.arrow_2_circlepath,
      accentColor: AppColors.warning,
    ),
    const CommandPaletteItem(
      id: 'feature_statistics',
      group: CommandPaletteGroup.features,
      title: 'Statystyki i Gotowość do Egzaminu',
      subtitle: 'Analiza celności działów i prawdopodobieństwo zdania WORD',
      keywords: <String>['statystyki', 'gotowosc', 'szansa', 'wykresy'],
      route: '/profile/statistics',
      icon: Icons.insights_rounded,
      accentColor: AppColors.primary,
    ),
    const CommandPaletteItem(
      id: 'feature_learn_categories',
      group: CommandPaletteGroup.features,
      title: 'Nauka Działami (22 Działy Tematyczne)',
      subtitle: 'Przeglądaj wszystkie 22 działy bazy pytań egzaminacyjnych',
      keywords: <String>['dzialy', 'nauka', 'kategorie', '22 dzialy'],
      route: '/learn',
      icon: CupertinoIcons.book_fill,
      accentColor: AppColors.primary,
    ),
  ];

  /// Przeszukuje wszystkie 4 grupy zasobów dla zapytania [rawQuery].
  CommandPaletteSearchResult search(
    String rawQuery, {
    int maxSigns = 12,
    int maxModules = 8,
    int maxFeatures = 10,
  }) {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      final List<CommandPaletteItem> recommended = recommendedShortcuts;
      return CommandPaletteSearchResult(
        sections: <CommandPaletteSection>[
          CommandPaletteSection(
            headerTitle: 'Polecane skróty',
            items: recommended,
          ),
        ],
        flatItems: recommended,
      );
    }

    final String normalizedQuery = normalizePolishForSearch(trimmed);
    final String compactQuery = normalizedQuery.replaceAll(RegExp(r'[\s-]+'), '');
    final List<String> tokens = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .toList(growable: false);

    final List<({CommandPaletteItem item, int score})> featureMatches =
        <({CommandPaletteItem item, int score})>[];
    for (final CommandPaletteItem feature in builtInFeatures) {
      final int score = _scoreFeature(feature, normalizedQuery, tokens);
      if (score > 0) {
        featureMatches.add((item: feature, score: score));
      }
    }
    featureMatches.sort((a, b) => b.score.compareTo(a.score));

    final List<({CommandPaletteItem item, int score})> signMatches =
        <({CommandPaletteItem item, int score})>[];
    for (final RoadSignModel sign in roadSignRepository.allSigns) {
      final int score = _scoreRoadSign(
        sign,
        normalizedQuery: normalizedQuery,
        compactQuery: compactQuery,
        tokens: tokens,
      );
      if (score > 0) {
        final String localizedName = sign.getLocalizedName(languageIndex);
        signMatches.add((
          score: score,
          item: CommandPaletteItem(
            id: 'sign_${sign.code}',
            group: CommandPaletteGroup.roadSigns,
            title: '${sign.code} — $localizedName',
            subtitle: sign.legalRule.isNotEmpty
                ? sign.legalRule
                : sign.descriptionPl,
            route: '/knowledge/sign/${Uri.encodeComponent(sign.code)}',
            roadSign: sign,
            badgeText: sign.code,
          ),
        ));
      }
    }
    signMatches.sort((a, b) {
      final int scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return (a.item.roadSign?.code ?? '').compareTo(b.item.roadSign?.code ?? '');
    });

    final List<({CommandPaletteItem item, int score})> moduleMatches =
        <({CommandPaletteItem item, int score})>[];
    for (final OskModule module in oskModules) {
      final int score = _scoreOskModule(
        module,
        normalizedQuery: normalizedQuery,
        tokens: tokens,
      );
      if (score > 0) {
        moduleMatches.add((
          score: score,
          item: CommandPaletteItem(
            id: 'osk_module_${module.moduleNumber}',
            group: CommandPaletteGroup.oskLectures,
            title:
                'Moduł ${module.moduleNumber.toString().padLeft(2, '0')}: ${module.titlePl}',
            subtitle:
                '${module.legalHoursCount} h lekcyjne • ${module.slides.length} slajdów • ${module.subtitlePl}',
            route: '/osk/lecture/${module.moduleNumber}',
            oskModule: module,
            icon: CupertinoIcons.play_rectangle_fill,
            accentColor: AppColors.primary,
            badgeText: '${module.legalHoursCount}h OSK',
          ),
        ));
      }
    }
    moduleMatches.sort((a, b) {
      final int scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return (a.item.oskModule?.moduleNumber ?? 0)
          .compareTo(b.item.oskModule?.moduleNumber ?? 0);
    });

    final List<CommandPaletteItem> questionItems = _buildQuestionSearchItems(
      trimmedQuery: trimmed,
      normalizedQuery: normalizedQuery,
    );

    final List<CommandPaletteSection> sections = <CommandPaletteSection>[];
    final List<CommandPaletteItem> flat = <CommandPaletteItem>[];

    // Jeśli wpisano kod znaku (np. B-36) i są dopasowane znaki z wysokim wynikiem,
    // umieść sekcję znaków wysoko, ale zachowaj czytelne grupowanie po typach.
    final bool signExactOrCodePriority = signMatches.isNotEmpty &&
        signMatches.first.score >= 900 &&
        (featureMatches.isEmpty || featureMatches.first.score < 900);

    void addFeatureSection() {
      if (featureMatches.isEmpty) return;
      final List<CommandPaletteItem> items = featureMatches
          .take(maxFeatures)
          .map((e) => e.item)
          .toList(growable: false);
      sections.add(
        CommandPaletteSection(
          group: CommandPaletteGroup.features,
          headerTitle: CommandPaletteGroup.features.labelPl,
          items: items,
        ),
      );
      flat.addAll(items);
    }

    void addSignSection() {
      if (signMatches.isEmpty) return;
      final List<CommandPaletteItem> items = signMatches
          .take(maxSigns)
          .map((e) => e.item)
          .toList(growable: false);
      sections.add(
        CommandPaletteSection(
          group: CommandPaletteGroup.roadSigns,
          headerTitle: CommandPaletteGroup.roadSigns.labelPl,
          items: items,
        ),
      );
      flat.addAll(items);
    }

    void addModuleSection() {
      if (moduleMatches.isEmpty) return;
      final List<CommandPaletteItem> items = moduleMatches
          .take(maxModules)
          .map((e) => e.item)
          .toList(growable: false);
      sections.add(
        CommandPaletteSection(
          group: CommandPaletteGroup.oskLectures,
          headerTitle: CommandPaletteGroup.oskLectures.labelPl,
          items: items,
        ),
      );
      flat.addAll(items);
    }

    void addQuestionSection() {
      if (questionItems.isEmpty) return;
      sections.add(
        CommandPaletteSection(
          group: CommandPaletteGroup.questionSearch,
          headerTitle: CommandPaletteGroup.questionSearch.labelPl,
          items: questionItems,
        ),
      );
      flat.addAll(questionItems);
    }

    if (signExactOrCodePriority) {
      addSignSection();
      addFeatureSection();
      addModuleSection();
      addQuestionSection();
    } else {
      addFeatureSection();
      addSignSection();
      addModuleSection();
      addQuestionSection();
    }

    return CommandPaletteSearchResult(
      sections: List<CommandPaletteSection>.unmodifiable(sections),
      flatItems: List<CommandPaletteItem>.unmodifiable(flat),
    );
  }

  List<CommandPaletteItem> _buildQuestionSearchItems({
    required String trimmedQuery,
    required String normalizedQuery,
  }) {
    final String strippedId = trimmedQuery.startsWith('#')
        ? trimmedQuery.substring(1).trim()
        : trimmedQuery;
    final int? numericId = int.tryParse(strippedId);
    final RegExp questionIdPhrase = RegExp(r'^(?:pytanie|nr|id)\s*#?(\d+)$');
    final RegExpMatch? idPhraseMatch =
        questionIdPhrase.firstMatch(normalizedQuery);
    final int? resolvedQuestionId = numericId ??
        (idPhraseMatch != null ? int.tryParse(idPhraseMatch.group(1)!) : null);

    final String queryParam = resolvedQuestionId != null
        ? '$resolvedQuestionId'
        : trimmedQuery;
    final String searchRoute =
        '/learn/search?q=${Uri.encodeQueryComponent(queryParam)}';

    final List<CommandPaletteItem> items = <CommandPaletteItem>[];

    if (resolvedQuestionId != null) {
      QuestionModel? exactQuestion;
      if (questionRepository.isInitialized) {
        exactQuestion =
            questionRepository.getByOfficialQuestionNumber(resolvedQuestionId);
      }
      items.add(
        CommandPaletteItem(
          id: 'question_search_id_$resolvedQuestionId',
          group: CommandPaletteGroup.questionSearch,
          title: 'Szukaj pytania #$resolvedQuestionId w bazie WORD',
          subtitle: exactQuestion != null
              ? exactQuestion.getQuestion(
                  AppLanguage.fromIndex(languageIndex).code,
                )
              : 'Otwórz Wyszukiwarkę Pytań dla numeru ID $resolvedQuestionId',
          route: searchRoute,
          icon: CupertinoIcons.number_square_fill,
          accentColor: AppColors.primary,
          badgeText: '#$resolvedQuestionId',
        ),
      );
    } else {
      items.add(
        CommandPaletteItem(
          id: 'question_search_phrase',
          group: CommandPaletteGroup.questionSearch,
          title: 'Szukaj „$trimmedQuery” w Wyszukiwarce Pytań',
          subtitle: 'Przeszukaj bazę 3549 oficjalnych pytań egzaminacyjnych',
          route: searchRoute,
          icon: CupertinoIcons.search,
          accentColor: AppColors.primary,
          badgeText: 'BAZA PYTAŃ',
        ),
      );
    }

    if (questionRepository.isInitialized && resolvedQuestionId == null) {
      final List<QuestionModel> previewMatches = questionRepository
          .searchQuestions(query: trimmedQuery)
          .take(2)
          .toList(growable: false);
      final String langCode = AppLanguage.fromIndex(languageIndex).code;
      for (final QuestionModel q in previewMatches) {
        final String officialNo = '#${q.id}';
        final String targetQuery = '${q.id}';
        items.add(
          CommandPaletteItem(
            id: 'question_preview_${q.id}',
            group: CommandPaletteGroup.questionSearch,
            title: 'Pytanie $officialNo (${q.points} pkt)',
            subtitle: q.getQuestion(langCode),
            route: '/learn/search?q=${Uri.encodeQueryComponent(targetQuery)}',
            icon: CupertinoIcons.question_circle_fill,
            accentColor: AppColors.secondary,
            badgeText: officialNo,
          ),
        );
      }
    }

    return items;
  }

  static int _scoreFeature(
    CommandPaletteItem item,
    String normalizedQuery,
    List<String> tokens,
  ) {
    final String titleNorm = normalizePolishForSearch(item.title);
    final String subNorm = normalizePolishForSearch(item.subtitle);
    final List<String> keywordsNorm = item.keywords
        .map(normalizePolishForSearch)
        .toList(growable: false);
    final String haystack =
        '$titleNorm $subNorm ${keywordsNorm.join(' ')}';

    for (final String token in tokens) {
      if (!haystack.contains(token)) {
        return 0;
      }
    }

    int score = 200;
    if (titleNorm == normalizedQuery) {
      score += 1000;
    } else if (titleNorm.startsWith(normalizedQuery)) {
      score += 700;
    } else if (titleNorm.contains(normalizedQuery)) {
      score += 450;
    }
    for (final String kw in keywordsNorm) {
      if (kw == normalizedQuery) {
        score += 550;
      } else if (kw.startsWith(normalizedQuery)) {
        score += 320;
      } else if (kw.contains(normalizedQuery)) {
        score += 180;
      }
    }
    if (subNorm.contains(normalizedQuery)) {
      score += 120;
    }
    return score;
  }

  static int _scoreRoadSign(
    RoadSignModel sign, {
    required String normalizedQuery,
    required String compactQuery,
    required List<String> tokens,
  }) {
    final String codeNorm = normalizePolishForSearch(sign.code);
    final String codeCompact = codeNorm.replaceAll(RegExp(r'[\s-]+'), '');
    final String namePlNorm = normalizePolishForSearch(sign.namePl);
    final String nameEnNorm = normalizePolishForSearch(sign.nameEn);
    final String nameDeNorm = normalizePolishForSearch(sign.nameDe);
    final String nameUkNorm = normalizePolishForSearch(sign.nameUk);
    final String descNorm = normalizePolishForSearch(sign.descriptionPl);
    final String ruleNorm = normalizePolishForSearch(sign.legalRule);
    final String haystack =
        '$codeNorm $codeCompact $namePlNorm $nameEnNorm $nameDeNorm $nameUkNorm $descNorm $ruleNorm';

    final bool compactMatchesCode =
        compactQuery.isNotEmpty && codeCompact.contains(compactQuery);

    if (!compactMatchesCode) {
      for (final String token in tokens) {
        if (!haystack.contains(token)) {
          return 0;
        }
      }
    }

    if (codeNorm == normalizedQuery ||
        (compactQuery.isNotEmpty && codeCompact == compactQuery)) {
      return 1500;
    }
    if (codeNorm.startsWith(normalizedQuery) ||
        (compactQuery.isNotEmpty && codeCompact.startsWith(compactQuery))) {
      return 1150;
    }
    if (codeNorm.contains(normalizedQuery) || compactMatchesCode) {
      return 920;
    }
    if (namePlNorm.startsWith(normalizedQuery)) {
      return 700;
    }
    if (namePlNorm.contains(normalizedQuery)) {
      return 480;
    }
    if (nameEnNorm.contains(normalizedQuery) ||
        nameDeNorm.contains(normalizedQuery) ||
        nameUkNorm.contains(normalizedQuery)) {
      return 320;
    }
    return 180;
  }

  static int _scoreOskModule(
    OskModule module, {
    required String normalizedQuery,
    required List<String> tokens,
  }) {
    final String numberText = '${module.moduleNumber}';
    final String paddedNumber = module.moduleNumber.toString().padLeft(2, '0');
    final String moduleTag = 'modul $numberText modul $paddedNumber wyklad';
    final String titleNorm = normalizePolishForSearch(module.titlePl);
    final String subNorm = normalizePolishForSearch(module.subtitlePl);
    final String keywordsNorm =
        module.topicKeywordsPl.map(normalizePolishForSearch).join(' ');
    final String signsNorm =
        module.relatedSignCodes.map(normalizePolishForSearch).join(' ');
    final String haystack =
        '$moduleTag $titleNorm $subNorm $keywordsNorm $signsNorm';

    for (final String token in tokens) {
      if (!haystack.contains(token)) {
        return 0;
      }
    }

    int score = 220;
    if (normalizedQuery == 'modul $numberText' ||
        normalizedQuery == 'modul $paddedNumber' ||
        normalizedQuery == numberText) {
      score += 950;
    } else if (titleNorm.contains(normalizedQuery)) {
      score += 600;
    } else if (keywordsNorm.contains(normalizedQuery)) {
      score += 420;
    }
    return score;
  }
}

/// Globalny kontener skrótu `Cmd+K` / `Ctrl+K` otwierający [GlobalCommandPaletteDialog].
class GlobalCommandPaletteShortcutScope extends StatelessWidget {
  final Widget child;
  final BuildContext? Function()? navigatorContextResolver;
  final VoidCallback? onTriggered;

  const GlobalCommandPaletteShortcutScope({
    super.key,
    required this.child,
    this.navigatorContextResolver,
    this.onTriggered,
  });

  void _trigger(BuildContext context) {
    if (onTriggered != null) {
      onTriggered!();
      return;
    }
    final BuildContext targetContext =
        navigatorContextResolver?.call() ?? context;
    unawaited(GlobalCommandPaletteDialog.show(targetContext));
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            _trigger(context),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _trigger(context),
      },
      child: child,
    );
  }
}

/// Przycisk otwierający Globalną Paletę Szybkiego Dostępu w TopBarze lub Sidebarze.
class GlobalCommandPaletteTriggerButton extends StatefulWidget {
  final bool expanded;
  final VoidCallback? onPressed;
  final String? placeholderText;

  const GlobalCommandPaletteTriggerButton({
    super.key,
    this.expanded = false,
    this.onPressed,
    this.placeholderText,
  });

  @override
  State<GlobalCommandPaletteTriggerButton> createState() =>
      _GlobalCommandPaletteTriggerButtonState();
}

class _GlobalCommandPaletteTriggerButtonState
    extends State<GlobalCommandPaletteTriggerButton> {
  bool _hovered = false;
  bool _focused = false;

  String get _shortcutBadge {
    final bool isApple = defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return isApple ? '⌘K' : 'Ctrl+K';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 160);
    final bool isActive = _hovered || _focused;

    final VoidCallback handleTap = widget.onPressed ??
        () {
          HapticService.selectionClick();
          unawaited(GlobalCommandPaletteDialog.show(context));
        };

    final String labelText =
        widget.placeholderText ?? T.t('Szukaj wszędzie...');

    return Semantics(
      button: true,
      label: T.t('Szukaj wszędzie'),
      hint: '${T.t('Otwórz paletę szybkiego dostępu')} ($_shortcutBadge)',
      child: Tooltip(
        message: '${T.t('Szukaj wszędzie')} ($_shortcutBadge)',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: handleTap,
              onFocusChange: (focused) => setState(() => _focused = focused),
              borderRadius: BorderRadius.circular(widget.expanded ? 12 : 999),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Center(
                  widthFactor: widget.expanded ? null : 1.0,
                  heightFactor: 1.0,
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.expanded ? 12 : 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? colors.primary.withValues(alpha: 0.08)
                          : (widget.expanded
                              ? colors.surfaceElevated
                              : colors.card),
                      borderRadius:
                          BorderRadius.circular(widget.expanded ? 12 : 999),
                      border: Border.all(
                        color: _focused
                            ? colors.primary
                            : _hovered
                                ? colors.primary.withValues(alpha: 0.45)
                                : colors.border,
                        width: _focused ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize:
                          widget.expanded ? MainAxisSize.max : MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.search,
                          size: 15,
                          color:
                              isActive ? colors.primary : colors.textSecondary,
                        ),
                        if (widget.expanded) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              labelText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelMedium.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _KeycapBadge(label: _shortcutBadge),
                        ] else if (MediaQuery.sizeOf(context).width >= 600) ...[
                          const SizedBox(width: 6),
                          Text(
                            T.t('Szukaj'),
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _KeycapBadge(label: _shortcutBadge),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Modalna Paleta Szybkiego Dostępu w stylu Linear / Spotlight / Notion.
class GlobalCommandPaletteDialog extends StatefulWidget {
  final RoadSignRepository? roadSignRepository;
  final QuestionRepository? questionRepository;
  final List<OskModule>? oskModules;
  final ValueChanged<CommandPaletteItem>? onItemSelected;
  final int languageIndex;
  final String licenseCode;

  const GlobalCommandPaletteDialog({
    super.key,
    this.roadSignRepository,
    this.questionRepository,
    this.oskModules,
    this.onItemSelected,
    this.languageIndex = 0,
    this.licenseCode = 'B',
  });

  static bool _isShowing = false;

  /// Czy modal palety jest aktualnie otwarty.
  @visibleForTesting
  static bool get isShowing => _isShowing;

  /// Resetuje stan blokady w przypadku testów jednostkowych.
  @visibleForTesting
  static void resetShowingStateForTest() {
    _isShowing = false;
  }

  /// Otwiera wycentrowany modal [GlobalCommandPaletteDialog] z fokusem w polu wyszukiwania.
  static Future<void> show(
    BuildContext context, {
    RoadSignRepository? roadSignRepository,
    QuestionRepository? questionRepository,
    List<OskModule>? oskModules,
    ValueChanged<CommandPaletteItem>? onItemSelected,
    int? languageIndex,
    String? licenseCode,
  }) async {
    if (_isShowing || !context.mounted) {
      return;
    }
    _isShowing = true;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    int resolvedLangIndex = languageIndex ?? T.aktualnyJezyk;
    String resolvedLicenseCode = licenseCode ?? 'B';
    if (languageIndex == null || licenseCode == null) {
      try {
        final AppSettingsState settings =
            ProviderScope.containerOf(context, listen: false)
                .read(appSettingsProvider);
        resolvedLangIndex = languageIndex ?? settings.language.legacyIndex;
        resolvedLicenseCode = licenseCode ?? settings.licenseCategory.code;
      } catch (_) {}
    }

    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        barrierColor: Colors.black.withValues(alpha: 0.48),
        transitionDuration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 170),
        pageBuilder: (BuildContext dialogContext, _, __) {
          return GlobalCommandPaletteDialog(
            roadSignRepository: roadSignRepository,
            questionRepository: questionRepository,
            oskModules: oskModules,
            onItemSelected: onItemSelected,
            languageIndex: resolvedLangIndex,
            licenseCode: resolvedLicenseCode,
          );
        },
        transitionBuilder: (
          BuildContext dialogContext,
          Animation<double> animation,
          _,
          Widget child,
        ) {
          if (reduceMotion) return child;
          final CurvedAnimation curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<GlobalCommandPaletteDialog> createState() =>
      _GlobalCommandPaletteDialogState();
}

class _GlobalCommandPaletteDialogState
    extends State<GlobalCommandPaletteDialog> {
  final TextEditingController _queryController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final FocusNode _inputFocusNode;
  final Map<String, GlobalKey> _itemKeys = <String, GlobalKey>{};

  late RoadSignRepository _signRepo;
  late QuestionRepository _questionRepo;
  late GlobalCommandPaletteIndex _index;
  late CommandPaletteSearchResult _searchResult;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _inputFocusNode = FocusNode(
      debugLabel: 'global_command_palette_input_focus',
      onKeyEvent: _handleKeyEvent,
    );
    _signRepo = widget.roadSignRepository ?? RoadSignRepository.instance;
    _questionRepo = widget.questionRepository ?? QuestionRepository.instance;
    _rebuildIndex();
    _searchResult = _index.search('');

    if (!_signRepo.isInitialized) {
      unawaited(_ensureSignsLoaded());
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_inputFocusNode.hasFocus) {
        _inputFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _rebuildIndex() {
    _index = GlobalCommandPaletteIndex(
      roadSignRepository: _signRepo,
      questionRepository: _questionRepo,
      oskModules: widget.oskModules,
      languageIndex: widget.languageIndex,
      licenseCode: widget.licenseCode,
    );
  }

  Future<void> _ensureSignsLoaded() async {
    try {
      await _signRepo.ensureInitialized();
      if (!mounted) return;
      setState(() {
        _searchResult = _index.search(_queryController.text);
        _clampSelectedIndex();
      });
    } catch (_) {
      // W środowiskach testowych bez manifestu zasobów lista funkcji/modułów działa normalnie.
    }
  }

  void _onQueryChanged(String value) {
    setState(() {
      _searchResult = _index.search(value);
      _selectedIndex = 0;
    });
  }

  void _clampSelectedIndex() {
    if (_searchResult.flatItems.isEmpty) {
      _selectedIndex = 0;
    } else if (_selectedIndex >= _searchResult.flatItems.length) {
      _selectedIndex = _searchResult.flatItems.length - 1;
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final bool isDownOrRepeat =
        event is KeyDownEvent || event is KeyRepeatEvent;
    if (!isDownOrRepeat) {
      return KeyEventResult.ignored;
    }

    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) {
        Navigator.of(context).pop();
      }
      return KeyEventResult.handled;
    }

    if (event is KeyDownEvent &&
        key == LogicalKeyboardKey.keyK &&
        (HardwareKeyboard.instance.isMetaPressed ||
            HardwareKeyboard.instance.isControlPressed)) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    final List<CommandPaletteItem> items = _searchResult.flatItems;
    if (key == LogicalKeyboardKey.arrowDown) {
      if (items.isNotEmpty) {
        setState(() {
          _selectedIndex = (_selectedIndex + 1).clamp(0, items.length - 1);
        });
        _scrollSelectedIntoView();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      if (items.isNotEmpty) {
        setState(() {
          _selectedIndex = (_selectedIndex - 1).clamp(0, items.length - 1);
        });
        _scrollSelectedIntoView();
      }
      return KeyEventResult.handled;
    }

    if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter)) {
      if (items.isNotEmpty && _selectedIndex < items.length) {
        unawaited(_activateItem(items[_selectedIndex]));
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _scrollSelectedIntoView() {
    final List<CommandPaletteItem> items = _searchResult.flatItems;
    if (_selectedIndex < 0 || _selectedIndex >= items.length) return;
    final String id = items[_selectedIndex].id;
    final BuildContext? itemCtx = _itemKeys[id]?.currentContext;
    if (itemCtx == null) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        itemCtx,
        alignment: 0.5,
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  Future<void> _activateItem(CommandPaletteItem item) async {
    HapticService.selectionClick();
    final NavigatorState navigator = Navigator.of(context);
    final GoRouter? router = GoRouter.maybeOf(context);

    if (navigator.canPop()) {
      navigator.pop();
    }

    if (widget.onItemSelected != null) {
      widget.onItemSelected!(item);
      return;
    }

    if (item.customExecutor != null) {
      final BuildContext navContext = navigator.context;
      if (navContext.mounted) {
        await item.customExecutor!(navContext);
      }
      return;
    }

    if (item.oskModule != null) {
      final BuildContext navContext = navigator.context;
      if (navContext.mounted) {
        await Navigator.of(navContext, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => OskLecturePlayerScreen(
              module: item.oskModule!,
              repository: OskCourseRepository.instance,
            ),
          ),
        );
      }
      return;
    }

    if (item.roadSign != null) {
      if (router != null) {
        await router.push(
          '/knowledge/sign/${Uri.encodeComponent(item.roadSign!.code)}',
          extra: item.roadSign,
        );
      } else if (navigator.context.mounted) {
        await Navigator.of(navigator.context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => RoadSignDetailScreen(
              initialSign: item.roadSign,
              signCode: item.roadSign!.code,
              preferredLicenseCode: widget.licenseCode,
            ),
          ),
        );
      }
      return;
    }

    final String? route = item.route;
    if (route == null || route.isEmpty) return;

    if (router != null) {
      if (route == '/learn' ||
          route == '/exam' ||
          route == '/knowledge' ||
          route == '/dashboard' ||
          route == '/osk/course') {
        router.go(route);
      } else {
        await router.push(route);
      }
    } else if (route.startsWith('/learn/search') && navigator.context.mounted) {
      final Uri uri = Uri.parse(route);
      await Navigator.of(navigator.context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestionSearchScreen(
            initialQuery: uri.queryParameters['q'] ?? '',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Size screenSize = MediaQuery.sizeOf(context);
    final bool isCompact = screenSize.width < 520;
    final double maxModalHeight = (screenSize.height * 0.72).clamp(340.0, 560.0);

    return SafeArea(
      child: Align(
        alignment: const Alignment(0.0, -0.25),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 24,
            vertical: 16,
          ),
          child: Material(
            color: Colors.transparent,
            child: Focus(
              onKeyEvent: _handleKeyEvent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 640,
                  maxHeight: maxModalHeight,
                ),
                child: Container(
                  key: const Key('global_command_palette_modal'),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isLight
                          ? colors.border
                          : AppColors.darkBorderStrong,
                      width: 1,
                    ),
                    boxShadow: isLight
                        ? AppColors.lightHeroShadows
                        : <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.55),
                              blurRadius: 36,
                              offset: const Offset(0, 14),
                            ),
                          ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchHeader(colors, isCompact),
                        Divider(height: 1, thickness: 1, color: colors.border),
                        Flexible(
                          child: _buildResultsList(colors),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.border),
                        _buildFooterBar(colors, isCompact),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchHeader(AppColorExtension colors, bool isCompact) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.search,
            size: 20,
            color: colors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: const Key('global_command_palette_input'),
              controller: _queryController,
              focusNode: _inputFocusNode,
              autofocus: true,
              onChanged: _onQueryChanged,
              onSubmitted: (_) {
                final List<CommandPaletteItem> items = _searchResult.flatItems;
                if (items.isNotEmpty && _selectedIndex < items.length) {
                  unawaited(_activateItem(items[_selectedIndex]));
                }
              },
              textInputAction: TextInputAction.search,
              style: AppTypography.bodyLarge.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                hintText: T.t(
                  'Szukaj znaku (B-20), wykładu (Moduł 10), ID pytania lub symulatora...',
                ),
                hintStyle: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ),
          if (_queryController.text.isNotEmpty)
            IconButton(
              key: const Key('global_command_palette_clear_btn'),
              tooltip: T.t('Wyczyść'),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                _queryController.clear();
                _onQueryChanged('');
                _inputFocusNode.requestFocus();
              },
              icon: Icon(
                CupertinoIcons.clear_circled_solid,
                size: 18,
                color: colors.textSecondary,
              ),
            ),
          if (!isCompact) ...[
            const SizedBox(width: 4),
            InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(8),
              child: const _KeycapBadge(label: 'ESC'),
            ),
          ] else
            IconButton(
              key: const Key('global_command_palette_close_btn'),
              tooltip: T.t('Zamknij'),
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(
                Icons.close_rounded,
                size: 20,
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultsList(AppColorExtension colors) {
    final List<CommandPaletteSection> sections = _searchResult.sections;
    if (sections.isEmpty || _searchResult.flatItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.search,
              size: 30,
              color: colors.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              T.t('Brak dopasowań'),
              style: AppTypography.titleSmall.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    int runningFlatIndex = 0;
    final List<Widget> children = <Widget>[];

    for (final CommandPaletteSection section in sections) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Text(
                section.headerTitle.toUpperCase(),
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${section.items.length}',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      );

      for (final CommandPaletteItem item in section.items) {
        final int itemFlatIndex = runningFlatIndex++;
        final GlobalKey itemKey = _itemKeys.putIfAbsent(
          item.id,
          () => GlobalKey(debugLabel: 'palette_item_${item.id}'),
        );
        children.add(
          _CommandPaletteRow(
            key: Key('command_palette_item_${item.id}'),
            itemContainerKey: itemKey,
            item: item,
            isSelected: itemFlatIndex == _selectedIndex,
            onHover: () {
              if (_selectedIndex != itemFlatIndex) {
                setState(() => _selectedIndex = itemFlatIndex);
              }
            },
            onTap: () => unawaited(_activateItem(item)),
          ),
        );
      }
    }

    return ListView(
      key: const Key('global_command_palette_results'),
      controller: _scrollController,
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 10),
      children: children,
    );
  }

  Widget _buildFooterBar(AppColorExtension colors, bool isCompact) {
    return Container(
      color: colors.surfaceElevated.withValues(alpha: 0.65),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!isCompact) ...[
                _FooterShortcutHint(
                  keycap: '↑↓',
                  label: T.t('Nawiguj'),
                  colors: colors,
                ),
                _FooterShortcutHint(
                  keycap: '↵',
                  label: T.t('Otwórz'),
                  colors: colors,
                ),
                _FooterShortcutHint(
                  keycap: 'Esc',
                  label: T.t('Zamknij'),
                  colors: colors,
                ),
              ] else
                Text(
                  T.t('Kliknij wynik, aby przejść od razu'),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
          Text(
            '${_searchResult.flatItems.length} ${T.t('wyników')}',
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommandPaletteRow extends StatefulWidget {
  final GlobalKey itemContainerKey;
  final CommandPaletteItem item;
  final bool isSelected;
  final VoidCallback onHover;
  final VoidCallback onTap;

  const _CommandPaletteRow({
    super.key,
    required this.itemContainerKey,
    required this.item,
    required this.isSelected,
    required this.onHover,
    required this.onTap,
  });

  @override
  State<_CommandPaletteRow> createState() => _CommandPaletteRowState();
}

class _CommandPaletteRowState extends State<_CommandPaletteRow> {
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 140);

    final Color accent = widget.item.accentColor ?? colors.primary;

    return Container(
      key: widget.itemContainerKey,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Semantics(
        button: true,
        selected: widget.isSelected,
        label: '${widget.item.title}, ${widget.item.subtitle}',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onHover: (_) => widget.onHover(),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? (isLight
                          ? colors.primary.withValues(alpha: 0.08)
                          : colors.primary.withValues(alpha: 0.16))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.isSelected
                        ? colors.primary.withValues(alpha: 0.42)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    _buildLeading(colors, accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: widget.isSelected
                                  ? colors.primary
                                  : colors.textPrimary,
                              fontWeight: widget.isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.item.badgeText != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.isSelected
                              ? colors.primary.withValues(alpha: 0.14)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: widget.isSelected
                                ? colors.primary.withValues(alpha: 0.35)
                                : colors.border,
                          ),
                        ),
                        child: Text(
                          widget.item.badgeText!,
                          style: AppTypography.labelSmall.copyWith(
                            color: widget.isSelected
                                ? colors.primary
                                : colors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Icon(
                      widget.isSelected
                          ? Icons.keyboard_return_rounded
                          : CupertinoIcons.chevron_right,
                      size: 15,
                      color: widget.isSelected
                          ? colors.primary
                          : colors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading(AppColorExtension colors, Color accent) {
    final RoadSignModel? sign = widget.item.roadSign;
    if (sign != null) {
      return Container(
        width: 42,
        height: 42,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Center(
          child: RoadSignBadge(
            code: sign.code,
            category: sign.category,
            svgOrIconType: sign.svgOrIconType,
            imageUrl: sign.imageUrl,
            officialAssetPath: sign.officialAssetPath,
            size: 36,
            showCodeLabel: false,
          ),
        ),
      );
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accent.withValues(alpha: 0.24),
        ),
      ),
      child: Icon(
        widget.item.icon ?? CupertinoIcons.bolt_fill,
        size: 20,
        color: accent,
      ),
    );
  }
}

class _KeycapBadge extends StatelessWidget {
  final String label;

  const _KeycapBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isLight
              ? AppColors.lightBorderStrong
              : AppColors.darkBorderStrong,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w700,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

class _FooterShortcutHint extends StatelessWidget {
  final String keycap;
  final String label;
  final AppColorExtension colors;

  const _FooterShortcutHint({
    required this.keycap,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _KeycapBadge(label: keycap),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
