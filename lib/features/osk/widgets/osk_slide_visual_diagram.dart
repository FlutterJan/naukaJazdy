import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Metadane dydaktycznego diagramu wektorowego wyświetlanego w slajdach OSK.
@immutable
class OskVisualDiagramSpec {
  final String id;
  final String titlePl;
  final String subtitlePl;
  final String semanticsLabel;

  const OskVisualDiagramSpec({
    required this.id,
    required this.titlePl,
    required this.subtitlePl,
    required this.semanticsLabel,
  });
}

/// Kompletny rejestr 20 wektorowych diagramów dydaktycznych OSK 3.0.
const Map<String, OskVisualDiagramSpec> kOskVisualDiagrams =
    <String, OskVisualDiagramSpec>{
  'road_hierarchy_pyramid': OskVisualDiagramSpec(
    id: 'road_hierarchy_pyramid',
    titlePl: 'Hierarchia norm w ruchu drogowym (Art. 5 PoRD)',
    subtitlePl: 'Wyższy szczebel zawsze unieważnia niższy',
    semanticsLabel:
        'Diagram piramidy hierarchii norm: 1. Policjant, 2. Światła, 3. Znaki, 4. Zasada prawej ręki',
  ),
  'police_gestures_6': OskVisualDiagramSpec(
    id: 'police_gestures_6',
    titlePl: '6 podstawowych postaw policjanta kierującego ruchem',
    subtitlePl: 'Przód i tył = STOP • Bok = JEDŹ • Ręka w górę = ZMIANA',
    semanticsLabel:
        'Schemat sześciu podstawowych postaw policjanta kierującego ruchem drogowym',
  ),
  'prohibition_cancel_intersection': OskVisualDiagramSpec(
    id: 'prohibition_cancel_intersection',
    titlePl: 'Kiedy skrzyżowanie odwołuje zakaz (B-33 / B-25)?',
    subtitlePl: 'Skrzyżowanie odwołuje • Wyjazd z posesji i strefa B-43 NIE',
    semanticsLabel:
        'Schemat porównujący odwołanie zakazu przez skrzyżowanie oraz brak odwołania przez wyjazd z posesji i strefę B-43',
  ),
  'warning_sign_distances': OskVisualDiagramSpec(
    id: 'warning_sign_distances',
    titlePl: 'Odległość znaków ostrzegawczych A od miejsca niebezpiecznego',
    subtitlePl: 'Obszar do 60 km/h: do 100 m • Powyżej 60 km/h: 150–300 m',
    semanticsLabel:
        'Porównanie odległości ustawiania znaków ostrzegawczych A: do 100 metrów przy prędkości do 60 km/h oraz 150 do 300 metrów powyżej 60 km/h',
  ),
  'broken_priority_t6': OskVisualDiagramSpec(
    id: 'broken_priority_t6',
    titlePl: 'Łamane pierwszeństwo: D-1 + T-6a vs A-7 + T-6c',
    subtitlePl: 'Gruba linia = droga z pierwszeństwem • Z tej samej rangi: prawa ręka',
    semanticsLabel:
        'Schemat porównawczy skrzyżowania z łamanym pierwszeństwem D-1 z tabliczką T-6a oraz A-7 z tabliczką T-6c',
  ),
  'roundabout_types': OskVisualDiagramSpec(
    id: 'roundabout_types',
    titlePl: 'Rondo z A-7 + C-12 vs Rondo równorzędne (samo C-12)',
    subtitlePl: 'Uwaga na zjeżdżający tramwaj oraz brak znaku A-7 przed rondem',
    semanticsLabel:
        'Porównanie ronda ze znakiem A-7 i C-12 z rondem równorzędnym bez znakiem A-7 oraz pierwszeństwo tramwaju zjeżdżającego',
  ),
  'overtaking_right_side': OskVisualDiagramSpec(
    id: 'overtaking_right_side',
    titlePl: 'Wyprzedzanie z prawej strony (Art. 24 ust. 10 PoRD)',
    subtitlePl: 'Obszar zabudowany: min. 2 pasy wyznaczone • Poza: min. 3 pasy',
    semanticsLabel:
        'Schemat wyprzedzania z prawej strony na jezdni jednokierunkowej lub dwukierunkowej o 2 pasach w mieście i 3 pasach poza miastem',
  ),
  'zipper_merge_suwak': OskVisualDiagramSpec(
    id: 'zipper_merge_suwak',
    titlePl: 'Jazda na suwak (Art. 22 ust. 4a PoRD)',
    subtitlePl: 'Obowiązkowa wyłącznie w warunkach znacznego zmniejszenia prędkości (zator)',
    semanticsLabel:
        'Schemat jazdy na suwak przy zwężeniu z dwóch pasów do jednego oraz z trzech pasów do dwóch w warunkach zatoru',
  ),
  'parking_distances_49': OskVisualDiagramSpec(
    id: 'parking_distances_49',
    titlePl: 'Zakazy zatrzymywania z Art. 49 PoRD — kluczowe metry',
    subtitlePl: '10 m przejście/skrzyżowanie/przejazd • 15 m przystanek • 1,5 m chodnik',
    semanticsLabel:
        'Zwymiarowany rysunek odległości zakazu zatrzymywania: 10 metrów od przejścia, skrzyżowania i przejazdu, 15 metrów od przystanku oraz 1,5 metra dla pieszych na chodniku',
  ),
  'emergency_corridor': OskVisualDiagramSpec(
    id: 'emergency_corridor',
    titlePl: 'Korytarz życia — droga 2-pasmowa i 3-pasmowa (Art. 9 PoRD)',
    subtitlePl: 'Lewy pas zawsze w lewo • Środkowy i prawy pas w prawo',
    semanticsLabel:
        'Schemat tworzenia korytarza życia na drodze dwupasmowej oraz trzypasmowej',
  ),
  'breakdown_triangle_distances': OskVisualDiagramSpec(
    id: 'breakdown_triangle_distances',
    titlePl: 'Odległość ustawienia trójkąta ostrzegawczego (Art. 50 PoRD)',
    subtitlePl: 'Autostrada/Ekspresowa: 100 m • Poza miastem: 30–50 m • Miasto: 0–1 m',
    semanticsLabel:
        'Porównanie odległości ustawienia trójkąta ostrzegawczego: 100 metrów na autostradzie i ekspresowej, 30 do 50 metrów poza miastem, 0 do 1 metra w obszarze zabudowanym',
  ),
  'blind_spot_mirrors': OskVisualDiagramSpec(
    id: 'blind_spot_mirrors',
    titlePl: 'Strefy widoczności w lusterkach i martwe pole',
    subtitlePl: 'Przed zmianą pasa zawsze spójrz przez ramię („martwy punkt”)',
    semanticsLabel:
        'Widok samochodu z góry pokazujący pole widzenia w lusterku wstecznym, lusterkach bocznych oraz martwe pole po bokach pojazdu',
  ),
  'loading_overhang_limits': OskVisualDiagramSpec(
    id: 'loading_overhang_limits',
    titlePl: 'Dopuszczalne wystawanie ładunku (Art. 61 PoRD)',
    subtitlePl: 'Przód: 0,5 m (1,5 m od siedzenia) • Tył: 2,0 m (>0,5 m oznakuj)',
    semanticsLabel:
        'Schemat wymiarowy dopuszczalnego wystawania ładunku: 0,5 metra z przodu i 1,5 metra od siedzenia oraz 2 metry z tyłu z wymogiem oznakowania powyżej 0,5 metra',
  ),
  'braking_reaction_components': OskVisualDiagramSpec(
    id: 'braking_reaction_components',
    titlePl: 'Składowe Drogi Zatrzymania = Droga Reakcji + Droga Hamowania',
    subtitlePl: 'W ciągu 1 s reakcji przy 50 km/h przejeżdżasz aż ~14 m zanim zadziała hamulec',
    semanticsLabel:
        'Schemat podziału drogi zatrzymania na drogę reakcji w czasie jednej sekundy oraz drogę hamowania',
  ),
  'zones_speed_hierarchy': OskVisualDiagramSpec(
    id: 'zones_speed_hierarchy',
    titlePl: 'Matryca 4 stref ruchu: D-40 vs D-42 vs D-52 vs D-46',
    subtitlePl: 'D-40: 20 km/h + pieszy • D-42: 50 km/h 24/7 • D-52: pełne PoRD • Wyjazd = włączenie',
    semanticsLabel:
        'Porównanie czterech stref drogowych: strefy zamieszkania D-40, obszaru zabudowanego D-42, strefy ruchu D-52 oraz drogi wewnętrznej D-46',
  ),
  'pedestrian_cyclist_priority_2026': OskVisualDiagramSpec(
    id: 'pedestrian_cyclist_priority_2026',
    titlePl: 'Niechronieni uczestnicy 2026: Pieszy, Rower, E-hulajnoga, UTO i UWR',
    subtitlePl: 'Odstęp >= 1 m • E-hulajnoga jezdnią tylko <= 30 km/h • Tramwaj a pieszy wchodzący',
    semanticsLabel:
        'Schemat praw niechronionych uczestników ruchu: odstęp wyprzedzania minimum 1 metr, limit 20 km/h i 30 km/h dla e-hulajnóg oraz pierwszeństwo pieszego',
  ),
  'railway_crossing_g1_posts': OskVisualDiagramSpec(
    id: 'railway_crossing_g1_posts',
    titlePl: 'Przejazd kolejowy: słupki G-1a/b/c (300/200/100 m) i zakazy Art. 28',
    subtitlePl: '3 paski = 300 m • Czerwone migające lub ruch zapory = BEZWZGLĘDNY ZAKAZ wjazdu',
    semanticsLabel:
        'Schemat przejazdu kolejowego ze słupkami wskaźnikowymi G-1a 300 m, G-1b 200 m, G-1c 100 m, krzyżem św. Andrzeja oraz zakazem wjazdu przy czerwonym świetle',
  ),
  'exterior_lights_matrix_2026': OskVisualDiagramSpec(
    id: 'exterior_lights_matrix_2026',
    titlePl: 'Matryca świateł zewnętrznych pojazdu (Art. 30 i 51 PoRD)',
    subtitlePl: 'DRL: brak tylnych świateł! • Deszcz/Tunel/Zmierzch = Mijania • Tylne mgłowe < 50 m',
    semanticsLabel:
        'Zestawienie świateł zewnętrznych pojazdu: dzienne DRL bez tylnych pozycyjnych, światła mijania w deszczu i tunelu oraz tylne przeciwmgłowe poniżej 50 metrów',
  ),
  'first_aid_erc_2026_chain': OskVisualDiagramSpec(
    id: 'first_aid_erc_2026_chain',
    titlePl: 'Algorytm RKO i AED (Wytyczne ERC 2026)',
    subtitlePl: 'Bezpieczeństwo → Oddech 10 s → 112 → Dorosły 30:2 (100–120/min, 5–6 cm) • Dziecko 5 wdechów',
    semanticsLabel:
        'Schemat algorytmu pierwszej pomocy ERC 2026: bezpieczeństwo, ocena oddechu do 10 sekund, telefon 112, RKO 30 do 2 u dorosłych oraz 5 oddechów ratowniczych u dzieci i użycie AED',
  ),
  'alcohol_points_thresholds_2026': OskVisualDiagramSpec(
    id: 'alcohol_points_thresholds_2026',
    titlePl: 'Progi alkoholu (0,2‰ / 0,5‰), limity punktów 20/24 i badania 3-2-1',
    subtitlePl: '0,2–0,5‰ wykroczenie • >0,5‰ przestępstwo • 20 pkt w 1. roku • Recydywa 2x w 2 lata',
    semanticsLabel:
        'Schemat progów alkoholu we krwi 0,2 i 0,5 promila, limitów 20 i 24 punktów karnych, recydywy 2 lata oraz cyklu badań technicznych 3-2-1',
  ),
};

/// Lista wszystkich 20 identyfikatorów obsługiwanych przez [OskSlideVisualDiagramPainter].
const List<String> kSupportedVisualDiagramIds = <String>[
  'road_hierarchy_pyramid',
  'police_gestures_6',
  'prohibition_cancel_intersection',
  'warning_sign_distances',
  'broken_priority_t6',
  'roundabout_types',
  'overtaking_right_side',
  'zipper_merge_suwak',
  'parking_distances_49',
  'emergency_corridor',
  'breakdown_triangle_distances',
  'blind_spot_mirrors',
  'loading_overhang_limits',
  'braking_reaction_components',
  'zones_speed_hierarchy',
  'pedestrian_cyclist_priority_2026',
  'railway_crossing_g1_posts',
  'exterior_lights_matrix_2026',
  'first_aid_erc_2026_chain',
  'alcohol_points_thresholds_2026',
];

/// Widżet prezentujący wektorowy diagram dydaktyczny w slajdzie wykładowym OSK.
class OskSlideVisualDiagram extends StatelessWidget {
  final String diagramId;
  final double height;
  final bool showHeader;
  final EdgeInsetsGeometry? padding;

  const OskSlideVisualDiagram({
    super.key,
    required this.diagramId,
    this.height = 240,
    this.showHeader = true,
    this.padding,
  });

  static List<String> get supportedIds => kSupportedVisualDiagramIds;

  static bool isSupported(String id) => kOskVisualDiagrams.containsKey(id);

  @override
  Widget build(BuildContext context) {
    final OskVisualDiagramSpec? spec = kOskVisualDiagrams[diagramId];
    if (spec == null) {
      return const SizedBox.shrink();
    }

    final AppColorExtension colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: spec.semanticsLabel,
      image: true,
      child: Container(
        key: Key('osk-visual-diagram-$diagramId'),
        padding: padding ?? const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHeader) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.schema_rounded,
                      size: 17,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          spec.titlePl,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          spec.subtitlePl,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'PoRD 2026',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.border.withValues(alpha: 0.8),
                  ),
                ),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: OskSlideVisualDiagramPainter(
                      diagramId: diagramId,
                      isDark: isDark,
                      colors: colors,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Silnik rysowania 14 wektorowych diagramów dydaktycznych PoRD 2026.
class OskSlideVisualDiagramPainter extends CustomPainter {
  final String diagramId;
  final bool isDark;
  final AppColorExtension colors;

  const OskSlideVisualDiagramPainter({
    required this.diagramId,
    required this.isDark,
    required this.colors,
  });

  // Oficjalne barwy polskich znaków drogowych (Dz.U. 2019 poz. 2310)
  static const Color _signYellow = Color(0xFFF5B800);
  static const Color _signRed = Color(0xFFD40000);
  static const Color _signBlue = Color(0xFF0055A5);
  static const Color _asphaltLight = Color(0xFF374151);
  static const Color _asphaltDark = Color(0xFF1E293B);

  Color get _asphalt => isDark ? _asphaltDark : _asphaltLight;
  Color get _panelBg =>
      isDark ? const Color(0xFF111827) : const Color(0xFFF8FAFC);
  Color get _panelBorder =>
      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    switch (diagramId) {
      case 'road_hierarchy_pyramid':
        _paintRoadHierarchyPyramid(canvas, size);
      case 'police_gestures_6':
        _paintPoliceGestures6(canvas, size);
      case 'prohibition_cancel_intersection':
        _paintProhibitionCancelIntersection(canvas, size);
      case 'warning_sign_distances':
        _paintWarningSignDistances(canvas, size);
      case 'broken_priority_t6':
        _paintBrokenPriorityT6(canvas, size);
      case 'roundabout_types':
        _paintRoundaboutTypes(canvas, size);
      case 'overtaking_right_side':
        _paintOvertakingRightSide(canvas, size);
      case 'zipper_merge_suwak':
        _paintZipperMergeSuwak(canvas, size);
      case 'parking_distances_49':
        _paintParkingDistances49(canvas, size);
      case 'emergency_corridor':
        _paintEmergencyCorridor(canvas, size);
      case 'breakdown_triangle_distances':
        _paintBreakdownTriangleDistances(canvas, size);
      case 'blind_spot_mirrors':
        _paintBlindSpotMirrors(canvas, size);
      case 'loading_overhang_limits':
        _paintLoadingOverhangLimits(canvas, size);
      case 'braking_reaction_components':
        _paintBrakingReactionComponents(canvas, size);
      case 'zones_speed_hierarchy':
        _paintZonesSpeedHierarchy(canvas, size);
      case 'pedestrian_cyclist_priority_2026':
        _paintPedestrianCyclistPriority2026(canvas, size);
      case 'railway_crossing_g1_posts':
        _paintRailwayCrossingG1Posts(canvas, size);
      case 'exterior_lights_matrix_2026':
        _paintExteriorLightsMatrix2026(canvas, size);
      case 'first_aid_erc_2026_chain':
        _paintFirstAidErc2026Chain(canvas, size);
      case 'alcohol_points_thresholds_2026':
        _paintAlcoholPointsThresholds2026(canvas, size);
      default:
        _drawText(
          canvas,
          'Brak diagramu: $diagramId',
          Offset(size.width / 2, size.height / 2),
          color: colors.textSecondary,
          fontSize: 12,
          maxWidth: size.width - 24,
        );
    }
  }

  // ---------------------------------------------------------------------------
  // 1. road_hierarchy_pyramid
  // ---------------------------------------------------------------------------
  void _paintRoadHierarchyPyramid(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    const double padY = 12;
    final double usableH = h - padY * 2;
    final double rowH = usableH / 4 - 4;
    final double cx = w * 0.5;

    final List<({String label, String sub, Color bg, Color fg, double widthFrac})>
        levels = [
      (
        label: '1. POLICJANT / OSOBA UPRAWNIONA',
        sub: 'Najwyższy priorytet — unieważnia światła i znaki',
        bg: colors.primary,
        fg: Colors.white,
        widthFrac: 0.52,
      ),
      (
        label: '2. SYGNAŁY ŚWIETLNE',
        sub: 'Unieważniają znaki pierwszeństwa (D-1, A-7, B-20)',
        bg: colors.warning,
        fg: const Color(0xFF0F172A),
        widthFrac: 0.66,
      ),
      (
        label: '3. ZNAKI DROGOWE',
        sub: 'Pionowe i poziome — gdy brak kierującego i świateł',
        bg: _signBlue,
        fg: Colors.white,
        widthFrac: 0.80,
      ),
      (
        label: '4. ZASADA PRAWEJ RĘKI',
        sub: 'Gdy brak znaków — pierwszeństwo z prawej strony',
        bg: colors.success,
        fg: Colors.white,
        widthFrac: 0.94,
      ),
    ];

    for (int i = 0; i < levels.length; i++) {
      final level = levels[i];
      final double top = padY + i * (rowH + 5);
      final double boxW = (w - 24) * level.widthFrac;
      final RRect rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - boxW / 2, top, boxW, rowH),
        const Radius.circular(10),
      );

      canvas.drawRRect(rect, Paint()..color = level.bg);
      _drawText(
        canvas,
        level.label,
        Offset(cx, top + rowH * 0.34),
        color: level.fg,
        fontSize: math.min(12.0, w * 0.032),
        fontWeight: FontWeight.w800,
        maxWidth: boxW - 14,
      );
      _drawText(
        canvas,
        level.sub,
        Offset(cx, top + rowH * 0.72),
        color: level.fg.withValues(alpha: 0.92),
        fontSize: math.min(10.0, w * 0.026),
        fontWeight: FontWeight.w500,
        maxWidth: boxW - 14,
      );

      if (i < levels.length - 1) {
        _drawArrow(
          canvas,
          Offset(w * 0.05, top + rowH * 0.5),
          Offset(w * 0.05, top + rowH + 5),
          colors.textSecondary,
          strokeWidth: 1.5,
          headSize: 5,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 2. police_gestures_6
  // ---------------------------------------------------------------------------
  void _paintPoliceGestures6(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    const int cols = 3;
    const int rows = 2;
    const double gap = 8;
    const double pad = 10;
    final double cellW = (w - pad * 2 - gap * (cols - 1)) / cols;
    final double cellH = (h - pad * 2 - gap * (rows - 1)) / rows;

    final List<
        ({
          String title,
          String badge,
          Color badgeColor,
          int poseType,
        })> gestures = [
      (
        title: '1. Przód / Tył',
        badge: 'STOP',
        badgeColor: colors.error,
        poseType: 0,
      ),
      (
        title: '2. Bok (otwarte)',
        badge: 'JEDŹ',
        badgeColor: colors.success,
        poseType: 1,
      ),
      (
        title: '3. Ręka w górę',
        badge: 'ZMIANA / UWAGA',
        badgeColor: colors.warning,
        poseType: 2,
      ),
      (
        title: '4. Wskazanie pasa',
        badge: 'SKRĘT W LEWO',
        badgeColor: colors.primary,
        poseType: 3,
      ),
      (
        title: '5. Tarcza (lizak)',
        badge: 'ZATRZYMANIE',
        badgeColor: colors.error,
        poseType: 4,
      ),
      (
        title: '6. Latarka w nocy',
        badge: 'ZATRZYMANIE',
        badgeColor: colors.error,
        poseType: 5,
      ),
    ];

    for (int i = 0; i < gestures.length; i++) {
      final g = gestures[i];
      final int col = i % cols;
      final int row = i ~/ cols;
      final double x = pad + col * (cellW + gap);
      final double y = pad + row * (cellH + gap);

      final RRect card = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, cellW, cellH),
        const Radius.circular(10),
      );
      canvas.drawRRect(card, Paint()..color = _panelBg);
      canvas.drawRRect(
        card,
        Paint()
          ..color = _panelBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      final Offset officerCenter = Offset(x + cellW * 0.5, y + cellH * 0.44);
      _drawPolicePose(canvas, officerCenter, g.poseType, cellH * 0.34);

      _drawText(
        canvas,
        g.title,
        Offset(x + cellW * 0.5, y + 12),
        color: colors.textPrimary,
        fontSize: math.min(10.5, cellW * 0.095),
        fontWeight: FontWeight.w700,
        maxWidth: cellW - 8,
      );
      _drawPillLabel(
        canvas,
        g.badge,
        Offset(x + cellW * 0.5, y + cellH - 13),
        bgColor: g.badgeColor,
        textColor: g.badgeColor == colors.warning
            ? const Color(0xFF0F172A)
            : Colors.white,
        fontSize: math.min(9.5, cellW * 0.085),
      );
    }
  }

  void _drawPolicePose(Canvas canvas, Offset center, int poseType, double r) {
    final Paint bodyPaint = Paint()
      ..color = colors.primary
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final Paint headPaint = Paint()..color = colors.textPrimary;
    final Paint capPaint = Paint()..color = _signBlue;

    // Głowa i czapka
    final Offset head = Offset(center.dx, center.dy - r * 0.52);
    canvas.drawCircle(head, r * 0.20, headPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(head.dx, head.dy - r * 0.16),
          width: r * 0.48,
          height: r * 0.14,
        ),
        const Radius.circular(2),
      ),
      capPaint,
    );

    // Tułów
    final Offset neck = Offset(center.dx, head.dy + r * 0.22);
    final Offset hip = Offset(center.dx, center.dy + r * 0.35);
    canvas.drawLine(neck, hip, bodyPaint);

    // Nogi
    canvas.drawLine(
      hip,
      Offset(center.dx - r * 0.22, center.dy + r * 0.78),
      bodyPaint,
    );
    canvas.drawLine(
      hip,
      Offset(center.dx + r * 0.22, center.dy + r * 0.78),
      bodyPaint,
    );

    // Ręce wg postawy
    final Offset shoulder = Offset(center.dx, neck.dy + r * 0.10);
    switch (poseType) {
      case 0: // Przód/tył — ręce w dół lub w bok STOP
        canvas.drawLine(
          shoulder,
          Offset(center.dx - r * 0.45, shoulder.dy + r * 0.38),
          bodyPaint,
        );
        canvas.drawLine(
          shoulder,
          Offset(center.dx + r * 0.45, shoulder.dy + r * 0.38),
          bodyPaint,
        );
      case 1: // Bok — ramiona poziomo
        canvas.drawLine(
          Offset(center.dx - r * 0.65, shoulder.dy),
          Offset(center.dx + r * 0.65, shoulder.dy),
          bodyPaint,
        );
        _drawArrow(
          canvas,
          Offset(center.dx - r * 0.65, shoulder.dy - r * 0.24),
          Offset(center.dx + r * 0.65, shoulder.dy - r * 0.24),
          colors.success,
          strokeWidth: 2,
          headSize: 5,
        );
      case 2: // Prawa ręka podniesiona pionowo
        canvas.drawLine(
          shoulder,
          Offset(center.dx - r * 0.32, shoulder.dy + r * 0.35),
          bodyPaint,
        );
        canvas.drawLine(
          shoulder,
          Offset(center.dx + r * 0.28, head.dy - r * 0.42),
          bodyPaint,
        );
      case 3: // Wskazanie kierunku ręką
        canvas.drawLine(
          shoulder,
          Offset(center.dx - r * 0.65, shoulder.dy - r * 0.05),
          bodyPaint,
        );
        canvas.drawLine(
          shoulder,
          Offset(center.dx + r * 0.32, shoulder.dy + r * 0.35),
          bodyPaint,
        );
        _drawArrow(
          canvas,
          Offset(center.dx + r * 0.1, shoulder.dy + r * 0.55),
          Offset(center.dx - r * 0.65, shoulder.dy + r * 0.25),
          colors.primary,
          strokeWidth: 2,
          headSize: 5,
        );
      case 4: // Tarcza (lizak)
        canvas.drawLine(
          shoulder,
          Offset(center.dx - r * 0.3, shoulder.dy + r * 0.35),
          bodyPaint,
        );
        final Offset hand = Offset(center.dx + r * 0.55, shoulder.dy - r * 0.1);
        canvas.drawLine(shoulder, hand, bodyPaint);
        canvas.drawCircle(hand, r * 0.20, Paint()..color = _signRed);
        canvas.drawCircle(
          hand,
          r * 0.20,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      case 5: // Latarka czerwona
        canvas.drawLine(
          shoulder,
          Offset(center.dx - r * 0.3, shoulder.dy + r * 0.35),
          bodyPaint,
        );
        final Offset hand = Offset(center.dx + r * 0.52, shoulder.dy - r * 0.12);
        canvas.drawLine(shoulder, hand, bodyPaint);
        canvas.drawCircle(
          hand,
          r * 0.24,
          Paint()..color = _signRed.withValues(alpha: 0.28),
        );
        canvas.drawCircle(hand, r * 0.13, Paint()..color = _signRed);
    }
  }

  // ---------------------------------------------------------------------------
  // 3. prohibition_cancel_intersection
  // ---------------------------------------------------------------------------
  void _paintProhibitionCancelIntersection(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double midY = h * 0.5;

    // Górny pas: TAK — skrzyżowanie odwołuje
    _drawText(
      canvas,
      '✓ SKRZYŻOWANIE ODWOŁUJE ZAKAZ (np. B-33, B-25)',
      Offset(w * 0.5, 14),
      color: colors.success,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );

    final double road1Y = midY * 0.52;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, road1Y - 14, w - 32, 28),
      horizontal: true,
    );
    // Boczna droga tworząca skrzyżowanie
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(w * 0.54, road1Y - 34, 28, 34),
      horizontal: false,
      drawCenterLine: false,
    );
    _drawSignCircle(
      canvas,
      Offset(w * 0.20, road1Y - 26),
      13,
      '50',
      borderColor: _signRed,
      bgColor: Colors.white,
    );
    _drawArrow(
      canvas,
      Offset(w * 0.28, road1Y),
      Offset(w * 0.50, road1Y),
      colors.warning,
      strokeWidth: 2.5,
    );
    _drawPillLabel(
      canvas,
      'Koniec B-33!',
      Offset(w * 0.78, road1Y),
      bgColor: colors.success,
      textColor: Colors.white,
      fontSize: 10,
    );

    // Linia podziału
    canvas.drawLine(
      Offset(16, midY),
      Offset(w - 16, midY),
      Paint()
        ..color = _panelBorder
        ..strokeWidth = 1,
    );

    // Dolny pas: NIE — posesja / droga gruntowa / strefa B-43
    _drawText(
      canvas,
      '✕ NIE ODWOŁUJE: wyjazd z posesji/drogi gruntowej oraz strefa B-43',
      Offset(w * 0.5, midY + 14),
      color: colors.error,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );

    final double road2Y = midY + (h - midY) * 0.62;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, road2Y - 14, w - 32, 28),
      horizontal: true,
    );
    // Wyjazd z posesji (brązowy/piaskowy, przerywany)
    canvas.drawRect(
      Rect.fromLTWH(w * 0.48, road2Y - 34, 24, 20),
      Paint()..color = const Color(0xFFB45309).withValues(alpha: 0.45),
    );
    _drawText(
      canvas,
      'Posesja / Gruntowa',
      Offset(w * 0.52, road2Y - 42),
      color: colors.textSecondary,
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
      maxWidth: 120,
    );
    _drawSignCircle(
      canvas,
      Offset(w * 0.16, road2Y - 26),
      13,
      '40',
      borderColor: _signRed,
      bgColor: Colors.white,
    );
    _drawPillLabel(
      canvas,
      'Zakaz trwa dalej!',
      Offset(w * 0.78, road2Y),
      bgColor: colors.error,
      textColor: Colors.white,
      fontSize: 10,
    );
  }

  // ---------------------------------------------------------------------------
  // 4. warning_sign_distances
  // ---------------------------------------------------------------------------
  void _paintWarningSignDistances(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double midY = h * 0.5;

    // Górny rząd: <= 60 km/h -> do 100 m
    _drawText(
      canvas,
      'Droga o dopuszczalnej prędkości ≤ 60 km/h (np. obszar zabudowany)',
      Offset(w * 0.5, 16),
      color: colors.textPrimary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    final double y1 = midY * 0.58;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, y1 - 12, w - 32, 24),
      horizontal: true,
    );
    _drawSignTriangle(canvas, Offset(w * 0.22, y1 - 24), 14, '!');
    _drawPillLabel(
      canvas,
      'Niebezpieczeństwo',
      Offset(w * 0.78, y1 - 24),
      bgColor: colors.warning,
      textColor: const Color(0xFF0F172A),
      fontSize: 9.5,
    );
    _drawDimensionLine(
      canvas,
      Offset(w * 0.22, y1 + 24),
      Offset(w * 0.78, y1 + 24),
      'do 100 m',
      colors.primary,
    );

    canvas.drawLine(
      Offset(16, midY),
      Offset(w - 16, midY),
      Paint()
        ..color = _panelBorder
        ..strokeWidth = 1,
    );

    // Dolny rząd: > 60 km/h -> 150–300 m
    _drawText(
      canvas,
      'Droga o dopuszczalnej prędkości > 60 km/h (poza obszarem zabudowanym)',
      Offset(w * 0.5, midY + 16),
      color: colors.textPrimary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    final double y2 = midY + (h - midY) * 0.54;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, y2 - 12, w - 32, 24),
      horizontal: true,
    );
    _drawSignTriangle(canvas, Offset(w * 0.14, y2 - 24), 14, '!');
    _drawPillLabel(
      canvas,
      'Niebezpieczeństwo',
      Offset(w * 0.84, y2 - 24),
      bgColor: colors.warning,
      textColor: const Color(0xFF0F172A),
      fontSize: 9.5,
    );
    _drawDimensionLine(
      canvas,
      Offset(w * 0.14, y2 + 24),
      Offset(w * 0.84, y2 + 24),
      '150 – 300 m',
      colors.success,
    );
  }

  // ---------------------------------------------------------------------------
  // 5. broken_priority_t6
  // ---------------------------------------------------------------------------
  void _paintBrokenPriorityT6(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double leftCx = w * 0.26;
    final double rightCx = w * 0.74;

    canvas.drawLine(
      Offset(w * 0.5, 12),
      Offset(w * 0.5, h - 12),
      Paint()
        ..color = _panelBorder
        ..strokeWidth = 1,
    );

    // Lewa strona: D-1 + T-6a
    _drawText(
      canvas,
      'D-1 + T-6a (Jesteś na głównej)',
      Offset(leftCx, 14),
      color: colors.success,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w * 0.45,
    );
    _drawCrossIntersection(canvas, Offset(leftCx, h * 0.54), 58);
    // Tabliczka T-6a
    _drawT6SignPlate(
      canvas,
      Offset(leftCx - 46, h * 0.30),
      26,
      mainLeftTop: true,
    );
    _drawSignDiamond(canvas, Offset(leftCx - 46, h * 0.17), 11);
    _drawTopDownCar(
      canvas,
      Offset(leftCx + 10, h * 0.72),
      const Size(14, 24),
      colors.success,
      angleRad: 0,
    );
    _drawTopDownCar(
      canvas,
      Offset(leftCx - 22, h * 0.48),
      const Size(14, 24),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawText(
      canvas,
      'Obaj na głównej -> PRAWA RĘKA!',
      Offset(leftCx, h - 14),
      color: colors.textSecondary,
      fontSize: 10,
      fontWeight: FontWeight.w600,
      maxWidth: w * 0.46,
    );

    // Prawa strona: A-7 + T-6c
    _drawText(
      canvas,
      'A-7 + T-6c (Ustępujesz obu)',
      Offset(rightCx, 14),
      color: colors.error,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w * 0.45,
    );
    _drawCrossIntersection(canvas, Offset(rightCx, h * 0.54), 58);
    _drawT6SignPlate(
      canvas,
      Offset(rightCx - 46, h * 0.30),
      26,
      mainLeftTop: false,
    );
    _drawSignTriangle(
      canvas,
      Offset(rightCx - 46, h * 0.17),
      11,
      '',
      inverted: true,
    );
    _drawTopDownCar(
      canvas,
      Offset(rightCx + 10, h * 0.72),
      const Size(14, 24),
      colors.error,
      angleRad: 0,
    );
    _drawText(
      canvas,
      'Czekasz na pojazdy z grubej linii',
      Offset(rightCx, h - 14),
      color: colors.textSecondary,
      fontSize: 10,
      fontWeight: FontWeight.w600,
      maxWidth: w * 0.46,
    );
  }

  void _drawCrossIntersection(Canvas canvas, Offset c, double arm) {
    final Paint roadPaint = Paint()..color = _asphalt;
    canvas.drawRect(
      Rect.fromCenter(center: c, width: arm * 1.9, height: 30),
      roadPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: c, width: 30, height: arm * 1.9),
      roadPaint,
    );
  }

  void _drawT6SignPlate(
    Canvas canvas,
    Offset c,
    double s, {
    required bool mainLeftTop,
  }) {
    final Rect r = Rect.fromCenter(center: c, width: s, height: s);
    canvas.drawRect(r, Paint()..color = Colors.white);
    canvas.drawRect(
      r,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final Paint thin = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1.6;
    final Paint thick = Paint()
      ..color = Colors.black
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.square;

    if (mainLeftTop) {
      canvas.drawLine(Offset(c.dx, c.dy + s * 0.4), c, thick);
      canvas.drawLine(c, Offset(c.dx - s * 0.4, c.dy), thick);
      canvas.drawLine(c, Offset(c.dx, c.dy - s * 0.4), thin);
      canvas.drawLine(c, Offset(c.dx + s * 0.4, c.dy), thin);
    } else {
      canvas.drawLine(Offset(c.dx, c.dy - s * 0.4), c, thick);
      canvas.drawLine(c, Offset(c.dx + s * 0.4, c.dy), thick);
      canvas.drawLine(c, Offset(c.dx, c.dy + s * 0.4), thin);
      canvas.drawLine(c, Offset(c.dx - s * 0.4, c.dy), thin);
    }
  }

  // ---------------------------------------------------------------------------
  // 6. roundabout_types
  // ---------------------------------------------------------------------------
  void _paintRoundaboutTypes(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double leftCx = w * 0.25;
    final double rightCx = w * 0.75;

    canvas.drawLine(
      Offset(w * 0.5, 12),
      Offset(w * 0.5, h - 12),
      Paint()
        ..color = _panelBorder
        ..strokeWidth = 1,
    );

    // Lewe rondo: A-7 + C-12
    _drawText(
      canvas,
      'Rondo z A-7 + C-12',
      Offset(leftCx, 14),
      color: colors.primary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w * 0.45,
    );
    _drawRoundaboutRing(canvas, Offset(leftCx, h * 0.52), 40, 18);
    _drawSignTriangle(
      canvas,
      Offset(leftCx - 44, h * 0.76),
      10,
      '',
      inverted: true,
    );
    _drawSignCircle(
      canvas,
      Offset(leftCx - 44, h * 0.60),
      10,
      '↻',
      borderColor: Colors.white,
      bgColor: _signBlue,
      textColor: Colors.white,
    );
    _drawText(
      canvas,
      'Wjeżdżający ustępuje tym na rondzie\n(Tramwaj zjeżdżający ma pierwszeństwo!)',
      Offset(leftCx, h - 18),
      color: colors.textSecondary,
      fontSize: 9.2,
      fontWeight: FontWeight.w600,
      maxWidth: w * 0.46,
    );

    // Prawe rondo: samo C-12 (równorzędne!)
    _drawText(
      canvas,
      'Samo C-12 (BEZ A-7!)',
      Offset(rightCx, 14),
      color: colors.warning,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      maxWidth: w * 0.45,
    );
    _drawRoundaboutRing(canvas, Offset(rightCx, h * 0.52), 40, 18);
    _drawSignCircle(
      canvas,
      Offset(rightCx - 44, h * 0.68),
      10,
      '↻',
      borderColor: Colors.white,
      bgColor: _signBlue,
      textColor: Colors.white,
    );
    _drawPillLabel(
      canvas,
      'PRAWA RĘKA!',
      Offset(rightCx, h * 0.52),
      bgColor: colors.warning,
      textColor: const Color(0xFF0F172A),
      fontSize: 9.0,
    );
    _drawText(
      canvas,
      'Wjeżdżający z prawej strony ma pierwszeństwo\nprzed jadącym po rondzie!',
      Offset(rightCx, h - 18),
      color: colors.textSecondary,
      fontSize: 9.2,
      fontWeight: FontWeight.w600,
      maxWidth: w * 0.46,
    );
  }

  void _drawRoundaboutRing(
    Canvas canvas,
    Offset c,
    double outerR,
    double innerR,
  ) {
    final Paint road = Paint()
      ..color = _asphalt
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerR - innerR;
    canvas.drawCircle(c, (outerR + innerR) / 2, road);
    canvas.drawCircle(c, innerR, Paint()..color = colors.success);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + outerR + 10),
        width: 24,
        height: 24,
      ),
      Paint()..color = _asphalt,
    );
  }

  // ---------------------------------------------------------------------------
  // 7. overtaking_right_side
  // ---------------------------------------------------------------------------
  void _paintOvertakingRightSide(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double midY = h * 0.5;

    // Górny blok: 2 pasy wyznaczone w obszarze zabudowanym
    _drawText(
      canvas,
      'OBSZAR ZABUDOWANY: min. 2 wyznaczone pasy w jednym kierunku',
      Offset(w * 0.5, 14),
      color: colors.primary,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(20, 28, w - 40, midY - 40),
      horizontal: true,
      lanes: 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.48, 28 + (midY - 40) * 0.28),
      const Size(26, 14),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.34, 28 + (midY - 40) * 0.72),
      const Size(26, 14),
      colors.success,
      angleRad: math.pi / 2,
    );
    _drawArrow(
      canvas,
      Offset(w * 0.42, 28 + (midY - 40) * 0.72),
      Offset(w * 0.68, 28 + (midY - 40) * 0.72),
      colors.success,
      strokeWidth: 2.5,
    );

    // Dolny blok: 3 pasy poza obszarem zabudowanym
    _drawText(
      canvas,
      'POZA OBSZAREM ZABUDOWANYM: min. 3 wyznaczone pasy w jednym kierunku',
      Offset(w * 0.5, midY + 12),
      color: colors.success,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    final double road2H = h - midY - 38;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(20, midY + 26, w - 40, road2H),
      horizontal: true,
      lanes: 3,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.48, midY + 26 + road2H * 0.5),
      const Size(24, 13),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.34, midY + 26 + road2H * 0.83),
      const Size(24, 13),
      colors.success,
      angleRad: math.pi / 2,
    );
    _drawArrow(
      canvas,
      Offset(w * 0.42, midY + 26 + road2H * 0.83),
      Offset(w * 0.70, midY + 26 + road2H * 0.83),
      colors.success,
      strokeWidth: 2.5,
    );
  }

  // ---------------------------------------------------------------------------
  // 8. zipper_merge_suwak
  // ---------------------------------------------------------------------------
  void _paintZipperMergeSuwak(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    _drawText(
      canvas,
      'JAZDA NA SUWAK (tylko w zatorze! 1 pojazd z pasa zanikającego przed 1 z pasa kontynuowanego)',
      Offset(w * 0.5, 14),
      color: colors.primary,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );

    // Jezdnia 2->1
    final double roadY = h * 0.36;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, roadY - 24, w * 0.62, 48),
      horizontal: true,
      lanes: 2,
    );
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(w * 0.62, roadY, w * 0.35, 24),
      horizontal: true,
      lanes: 1,
    );
    // Blokada końca lewego pasa
    canvas.drawLine(
      Offset(w * 0.64, roadY - 22),
      Offset(w * 0.64, roadY - 2),
      Paint()
        ..color = colors.error
        ..strokeWidth = 4,
    );

    // Auta: naprzemiennie 1 -> 2 -> 3
    _drawTopDownCar(
      canvas,
      Offset(w * 0.54, roadY - 12),
      const Size(24, 13),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.36, roadY + 12),
      const Size(24, 13),
      colors.success,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.74, roadY + 12),
      const Size(24, 13),
      colors.primary,
      angleRad: math.pi / 2,
    );
    _drawArrow(
      canvas,
      Offset(w * 0.58, roadY - 8),
      Offset(w * 0.68, roadY + 10),
      colors.warning,
      strokeWidth: 2.2,
    );

    // Dolne podsumowanie 2->1 i 3->2
    _drawPillLabel(
      canvas,
      '2 → 1: wpuszczasz 1 pojazd tuż przed końcem pasa',
      Offset(w * 0.5, h * 0.68),
      bgColor: colors.primary.withValues(alpha: 0.14),
      textColor: colors.primary,
      fontSize: 10,
    );
    _drawPillLabel(
      canvas,
      '3 → 2: pas środkowy wpuszcza po 1 pojeździe naprzemiennie',
      Offset(w * 0.5, h * 0.85),
      bgColor: colors.success.withValues(alpha: 0.14),
      textColor: colors.success,
      fontSize: 10,
    );
  }

  // ---------------------------------------------------------------------------
  // 9. parking_distances_49
  // ---------------------------------------------------------------------------
  void _paintParkingDistances49(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Górny pas: Jezdnia z przejściem, skrzyżowaniem i przystankiem
    const double roadTop = 44;
    const double roadH = 44;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(16, roadTop, w - 32, roadH),
      horizontal: true,
    );

    // Zebra
    for (int i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(34, roadTop + 4 + i * 10, 22, 6),
        Paint()..color = Colors.white,
      );
    }
    _drawText(
      canvas,
      'Przejście / Skrzyżowanie / Przejazd',
      const Offset(74, 16),
      color: colors.textSecondary,
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
      maxWidth: 150,
    );

    // Wymiar 10 m
    _drawDimensionLine(
      canvas,
      const Offset(58, roadTop + roadH + 16),
      Offset(w * 0.44, roadTop + roadH + 16),
      'min. 10 m ZAKAZ',
      colors.error,
    );

    // Przystanek (słupek D-15)
    final double stopX = w * 0.62;
    canvas.drawCircle(
      Offset(stopX, roadTop - 14),
      8,
      Paint()..color = _signBlue,
    );
    _drawText(
      canvas,
      'D-15',
      Offset(stopX, roadTop - 28),
      color: colors.primary,
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      maxWidth: 50,
    );
    _drawDimensionLine(
      canvas,
      Offset(stopX, roadTop + roadH + 16),
      Offset(w - 24, roadTop + roadH + 16),
      'min. 15 m od przystanku',
      colors.warning,
    );

    // Dolny pas: Chodnik 1,5 m dla pieszych
    final double sidewalkTop = h * 0.64;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, sidewalkTop, w - 32, h - sidewalkTop - 16),
        const Radius.circular(10),
      ),
      Paint()..color = _panelBg,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, sidewalkTop, w - 32, h - sidewalkTop - 16),
        const Radius.circular(10),
      ),
      Paint()
        ..color = _panelBorder
        ..style = PaintingStyle.stroke,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.25, sidewalkTop + 26),
      const Size(44, 22),
      colors.primary,
      angleRad: math.pi / 2,
    );
    _drawDimensionLine(
      canvas,
      Offset(w * 0.42, sidewalkTop + 26),
      Offset(w - 30, sidewalkTop + 26),
      'min. 1,5 m dla pieszych na chodniku',
      colors.success,
    );
  }

  // ---------------------------------------------------------------------------
  // 10. emergency_corridor
  // ---------------------------------------------------------------------------
  void _paintEmergencyCorridor(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double midY = h * 0.46;

    // 2 pasy
    _drawText(
      canvas,
      'DROGA 2-PASMOWA: lewy w lewo ◄ | prawy w prawo ►',
      Offset(w * 0.5, 14),
      color: colors.primary,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(20, 28, w - 40, midY - 40),
      horizontal: true,
      lanes: 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.28, 34),
      const Size(24, 12),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.28, midY - 20),
      const Size(24, 12),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.72, 28 + (midY - 40) * 0.5),
      const Size(28, 14),
      colors.error,
      angleRad: math.pi / 2,
    );
    _drawText(
      canvas,
      'KARETKA',
      Offset(w * 0.72, 28 + (midY - 40) * 0.5),
      color: Colors.white,
      fontSize: 7.5,
      fontWeight: FontWeight.w800,
      maxWidth: 40,
    );

    // 3 pasy
    _drawText(
      canvas,
      'DROGA 3-PASMOWA: lewy w lewo ◄ | środkowy i prawy w prawo ►',
      Offset(w * 0.5, midY + 12),
      color: colors.success,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
    final double road3H = h - midY - 38;
    _drawAsphaltRoad(
      canvas,
      Rect.fromLTWH(20, midY + 26, w - 40, road3H),
      horizontal: true,
      lanes: 3,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.28, midY + 33),
      const Size(24, 11),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.28, midY + 26 + road3H * 0.62),
      const Size(24, 11),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.28, midY + 26 + road3H - 10),
      const Size(24, 11),
      colors.warning,
      angleRad: math.pi / 2,
    );
    _drawTopDownCar(
      canvas,
      Offset(w * 0.72, midY + 26 + road3H * 0.34),
      const Size(28, 13),
      colors.error,
      angleRad: math.pi / 2,
    );
  }

  // ---------------------------------------------------------------------------
  // 11. breakdown_triangle_distances
  // ---------------------------------------------------------------------------
  void _paintBreakdownTriangleDistances(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double rowH = (h - 24) / 3;

    final List<({String title, String dist, Color color})> rows = [
      (
        title: 'Autostrada / Droga ekspresowa (A / S)',
        dist: '100 m za pojazdem',
        color: colors.error,
      ),
      (
        title: 'Poza obszarem zabudowanym',
        dist: '30 – 50 m za pojazdem',
        color: colors.warning,
      ),
      (
        title: 'Obszar zabudowany (gdy zakaz / słabo widoczny)',
        dist: '0 – 1 m (za lub na pojeździe)',
        color: colors.success,
      ),
    ];

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      final double top = 12 + i * rowH;
      final double cy = top + rowH * 0.56;

      _drawText(
        canvas,
        row.title,
        Offset(w * 0.5, top + 10),
        color: colors.textPrimary,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        maxWidth: w - 24,
      );

      _drawTopDownCar(
        canvas,
        Offset(w * 0.84, cy),
        const Size(30, 15),
        colors.primary,
        angleRad: math.pi / 2,
      );

      final double triX = i == 0
          ? w * 0.14
          : (i == 1 ? w * 0.34 : w * 0.70);
      _drawSignTriangle(canvas, Offset(triX, cy), 10, '');
      _drawDimensionLine(
        canvas,
        Offset(triX + 14, cy),
        Offset(w * 0.76, cy),
        row.dist,
        row.color,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 12. blind_spot_mirrors
  // ---------------------------------------------------------------------------
  void _paintBlindSpotMirrors(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset cx = Offset(w * 0.5, h * 0.52);

    // Stożek lusterka wstecznego (tył)
    final Path rearCone = Path()
      ..moveTo(cx.dx, cx.dy + 20)
      ..lineTo(cx.dx - 55, h - 14)
      ..lineTo(cx.dx + 55, h - 14)
      ..close();
    canvas.drawPath(
      rearCone,
      Paint()..color = colors.success.withValues(alpha: 0.22),
    );

    // Stożki lusterek bocznych (lewe i prawe)
    final Path leftMirrorCone = Path()
      ..moveTo(cx.dx - 20, cx.dy - 14)
      ..lineTo(cx.dx - 95, h - 14)
      ..lineTo(cx.dx - 45, h - 14)
      ..close();
    final Path rightMirrorCone = Path()
      ..moveTo(cx.dx + 20, cx.dy - 14)
      ..lineTo(cx.dx + 95, h - 14)
      ..lineTo(cx.dx + 45, h - 14)
      ..close();
    canvas.drawPath(
      leftMirrorCone,
      Paint()..color = colors.primary.withValues(alpha: 0.22),
    );
    canvas.drawPath(
      rightMirrorCone,
      Paint()..color = colors.primary.withValues(alpha: 0.22),
    );

    // Martwe pola po bokach
    final Path leftBlind = Path()
      ..moveTo(cx.dx - 22, cx.dy - 4)
      ..lineTo(cx.dx - 135, cx.dy + 42)
      ..lineTo(cx.dx - 135, cx.dy - 26)
      ..close();
    final Path rightBlind = Path()
      ..moveTo(cx.dx + 22, cx.dy - 4)
      ..lineTo(cx.dx + 135, cx.dy + 42)
      ..lineTo(cx.dx + 135, cx.dy - 26)
      ..close();
    canvas.drawPath(
      leftBlind,
      Paint()..color = colors.error.withValues(alpha: 0.30),
    );
    canvas.drawPath(
      rightBlind,
      Paint()..color = colors.error.withValues(alpha: 0.30),
    );

    // Auto w środku
    _drawTopDownCar(canvas, cx, const Size(36, 68), colors.primary);

    _drawPillLabel(
      canvas,
      'MARTWE POLE (spójrz przez ramię!)',
      Offset(cx.dx - 115, cx.dy + 6),
      bgColor: colors.error,
      textColor: Colors.white,
      fontSize: 9,
    );
    _drawPillLabel(
      canvas,
      'MARTWE POLE',
      Offset(cx.dx + 115, cx.dy + 6),
      bgColor: colors.error,
      textColor: Colors.white,
      fontSize: 9,
    );
    _drawPillLabel(
      canvas,
      'Widok w lusterku wstecznym',
      Offset(cx.dx, h - 24),
      bgColor: colors.success,
      textColor: Colors.white,
      fontSize: 9.5,
    );
  }

  // ---------------------------------------------------------------------------
  // 13. loading_overhang_limits
  // ---------------------------------------------------------------------------
  void _paintLoadingOverhangLimits(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double groundY = h * 0.72;

    // Nawierzchnia
    canvas.drawLine(
      Offset(16, groundY),
      Offset(w - 16, groundY),
      Paint()
        ..color = _asphalt
        ..strokeWidth = 4,
    );

    // Sylwetka auta z boku (przód w lewo, tył w prawo)
    final double carLeft = w * 0.34;
    final double carRight = w * 0.66;
    final Rect body = Rect.fromLTRB(carLeft, groundY - 46, carRight, groundY - 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(8)),
      Paint()..color = colors.primary,
    );
    canvas.drawCircle(
      Offset(carLeft + 22, groundY - 10),
      10,
      Paint()..color = _asphalt,
    );
    canvas.drawCircle(
      Offset(carRight - 22, groundY - 10),
      10,
      Paint()..color = _asphalt,
    );

    // Ładunek na dachu wystający z przodu i z tyłu
    final double loadLeft = carLeft - w * 0.12;
    final double loadRight = carRight + w * 0.22;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(loadLeft, groundY - 58, loadRight, groundY - 48),
        const Radius.circular(3),
      ),
      Paint()..color = colors.warning,
    );

    // Chorągiewka ostrzegawcza z tyłu (> 0,5 m)
    canvas.drawRect(
      Rect.fromLTWH(loadRight - 10, groundY - 76, 12, 16),
      Paint()..color = _signRed,
    );

    // Wymiar przód: max 0,5 m
    _drawDimensionLine(
      canvas,
      Offset(loadLeft, groundY - 78),
      Offset(carLeft, groundY - 78),
      'max 0,5 m przód',
      colors.primary,
    );
    // Wymiar tył: max 2,0 m
    _drawDimensionLine(
      canvas,
      Offset(carRight, groundY - 78),
      Offset(loadRight, groundY - 78),
      'max 2,0 m tył',
      colors.error,
    );
    _drawText(
      canvas,
      'Przód: max 0,5 m przed obrys i max 1,5 m od siedzenia • Tył: > 0,5 m obowiązkowe oznakowanie',
      Offset(w * 0.5, h - 22),
      color: colors.textSecondary,
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
      maxWidth: w - 24,
    );
  }

  // ---------------------------------------------------------------------------
  // 14. braking_reaction_components
  // ---------------------------------------------------------------------------
  void _paintBrakingReactionComponents(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    _drawText(
      canvas,
      'DROGA ZATRZYMANIA = DROGA REAKCJI (1 s) + DROGA HAMOWANIA',
      Offset(w * 0.5, 18),
      color: colors.textPrimary,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      maxWidth: w - 20,
    );

    final double barTop = h * 0.38;
    const double barH = 44;
    const double left = 24;
    final double totalW = w - 48;
    final double reactW = totalW * 0.34;
    final double brakeW = totalW * 0.66;

    // Pasek reakcji
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left, barTop, reactW, barH),
        topLeft: const Radius.circular(10),
        bottomLeft: const Radius.circular(10),
      ),
      Paint()..color = colors.warning,
    );
    // Pasek hamowania
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left + reactW, barTop, brakeW, barH),
        topRight: const Radius.circular(10),
        bottomRight: const Radius.circular(10),
      ),
      Paint()..color = colors.error,
    );

    _drawText(
      canvas,
      'Droga Reakcji (1 s)\n50 km/h ≈ 14 m',
      Offset(left + reactW / 2, barTop + barH / 2),
      color: const Color(0xFF0F172A),
      fontSize: 10,
      fontWeight: FontWeight.w800,
      maxWidth: reactW - 8,
    );
    _drawText(
      canvas,
      'Droga Hamowania\n(rośnie z KWADRATEM prędkości: 2× v = 4× dłużej!)',
      Offset(left + reactW + brakeW / 2, barTop + barH / 2),
      color: Colors.white,
      fontSize: 10,
      fontWeight: FontWeight.w800,
      maxWidth: brakeW - 12,
    );

    _drawDimensionLine(
      canvas,
      Offset(left, barTop + barH + 26),
      Offset(left + totalW, barTop + barH + 26),
      'CAŁKOWITA DROGA ZATRZYMANIA',
      colors.primary,
    );
  }

  // ---------------------------------------------------------------------------
  // Wspólne prymitywy wektorowe
  // ---------------------------------------------------------------------------
  void _drawAsphaltRoad(
    Canvas canvas,
    Rect rect, {
    required bool horizontal,
    int lanes = 1,
    bool drawCenterLine = true,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = _asphalt,
    );

    if (!drawCenterLine || lanes < 2) return;

    final Paint dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 1.8;

    if (horizontal) {
      for (int l = 1; l < lanes; l++) {
        final double y = rect.top + (rect.height / lanes) * l;
        for (double x = rect.left + 8; x < rect.right - 8; x += 18) {
          canvas.drawLine(Offset(x, y), Offset(math.min(x + 10, rect.right - 6), y), dashPaint);
        }
      }
    }
  }

  void _drawTopDownCar(
    Canvas canvas,
    Offset center,
    Size carSize,
    Color color, {
    double angleRad = 0,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);
    final Rect body = Rect.fromCenter(
      center: Offset.zero,
      width: carSize.width,
      height: carSize.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(4)),
      Paint()..color = color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -carSize.height * 0.14),
          width: carSize.width * 0.72,
          height: carSize.height * 0.24,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.restore();
  }

  void _drawSignTriangle(
    Canvas canvas,
    Offset center,
    double radius,
    String text, {
    bool inverted = false,
  }) {
    final Path p = Path();
    if (!inverted) {
      p.moveTo(center.dx, center.dy - radius);
      p.lineTo(center.dx + radius * 0.9, center.dy + radius * 0.75);
      p.lineTo(center.dx - radius * 0.9, center.dy + radius * 0.75);
    } else {
      p.moveTo(center.dx - radius * 0.9, center.dy - radius * 0.75);
      p.lineTo(center.dx + radius * 0.9, center.dy - radius * 0.75);
      p.lineTo(center.dx, center.dy + radius);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = _signYellow);
    canvas.drawPath(
      p,
      Paint()
        ..color = _signRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round,
    );
    if (text.isNotEmpty) {
      _drawText(
        canvas,
        text,
        Offset(center.dx, center.dy + (inverted ? -2 : 2)),
        color: Colors.black,
        fontSize: radius * 0.75,
        fontWeight: FontWeight.w800,
        maxWidth: radius * 1.4,
      );
    }
  }

  void _drawSignCircle(
    Canvas canvas,
    Offset center,
    double radius,
    String text, {
    required Color borderColor,
    required Color bgColor,
    Color textColor = Colors.black,
  }) {
    canvas.drawCircle(center, radius, Paint()..color = bgColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    _drawText(
      canvas,
      text,
      center,
      color: textColor,
      fontSize: radius * 0.85,
      fontWeight: FontWeight.w800,
      maxWidth: radius * 1.8,
    );
  }

  void _drawSignDiamond(Canvas canvas, Offset center, double radius) {
    final Path p = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final double ir = radius * 0.65;
    final Path inner = Path()
      ..moveTo(center.dx, center.dy - ir)
      ..lineTo(center.dx + ir, center.dy)
      ..lineTo(center.dx, center.dy + ir)
      ..lineTo(center.dx - ir, center.dy)
      ..close();
    canvas.drawPath(inner, Paint()..color = _signYellow);
  }

  void _drawArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    Color color, {
    double strokeWidth = 2,
    double headSize = 6,
  }) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);

    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    final Path head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - headSize * math.cos(angle - math.pi / 6),
        to.dy - headSize * math.sin(angle - math.pi / 6),
      )
      ..lineTo(
        to.dx - headSize * math.cos(angle + math.pi / 6),
        to.dy - headSize * math.sin(angle + math.pi / 6),
      )
      ..close();
    canvas.drawPath(head, Paint()..color = color);
  }

  void _drawDimensionLine(
    Canvas canvas,
    Offset start,
    Offset end,
    String label,
    Color color,
  ) {
    final Paint p = Paint()
      ..color = color
      ..strokeWidth = 1.6;
    canvas.drawLine(start, end, p);
    canvas.drawLine(
      Offset(start.dx, start.dy - 5),
      Offset(start.dx, start.dy + 5),
      p,
    );
    canvas.drawLine(
      Offset(end.dx, end.dy - 5),
      Offset(end.dx, end.dy + 5),
      p,
    );
    _drawPillLabel(
      canvas,
      label,
      Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2),
      bgColor: color,
      textColor: color == colors.warning ? const Color(0xFF0F172A) : Colors.white,
      fontSize: 9.5,
    );
  }

  void _drawPillLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required Color bgColor,
    required Color textColor,
    double fontSize = 10,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    final RRect pill = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: tp.width + 12,
        height: tp.height + 6,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(pill, Paint()..color = bgColor);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    required double maxWidth,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: 1.15,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  // ---------------------------------------------------------------------------
  // 15. zones_speed_hierarchy
  // ---------------------------------------------------------------------------
  void _paintZonesSpeedHierarchy(Canvas canvas, Size size) {
    const double pad = 12;
    const double gap = 8;
    final double colW = (size.width - pad * 2 - gap) / 2;
    final double rowH = (size.height - pad * 2 - gap) / 2;

    final List<({String code, String title, String rule, Color accent})> cards = [
      (
        code: 'D-40',
        title: 'Strefa zamieszkania (max 20 km/h)',
        rule: 'Pieszy na całej drodze • Dzieci <7 lat same • Postój tylko w liniach',
        accent: _signBlue,
      ),
      (
        code: 'D-42',
        title: 'Obszar zabudowany (max 50 km/h 24/7)',
        rule: 'Zakaz klaksonu i grzania silnika >1 min • E-17a (zielona) NIE zmienia!',
        accent: colors.primary,
      ),
      (
        code: 'D-52',
        title: 'Strefa ruchu (pełne PoRD)',
        rule: 'Parkingi/osiedla: pasy, światła, telefon i mandaty jak na drodze publicznej',
        accent: colors.success,
      ),
      (
        code: 'D-46',
        title: 'Droga wewnętrzna • Wyjazd = Art. 17',
        rule: 'Znaki + bezpieczeństwo osób • Wyjazd z D-41/D-53/D-47: ustąp WSZYSTKIM!',
        accent: colors.warning,
      ),
    ];

    for (int i = 0; i < cards.length; i++) {
      final int col = i % 2;
      final int row = i ~/ 2;
      final double left = pad + col * (colW + gap);
      final double top = pad + row * (rowH + gap);
      final RRect rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, colW, rowH),
        const Radius.circular(10),
      );
      canvas.drawRRect(rect, Paint()..color = _panelBg);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = cards[i].accent.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      _drawPillLabel(
        canvas,
        cards[i].code,
        Offset(left + 26, top + 16),
        bgColor: cards[i].accent,
        textColor: cards[i].accent == colors.warning
            ? const Color(0xFF0F172A)
            : Colors.white,
        fontSize: 10,
      );
      _drawText(
        canvas,
        cards[i].title,
        Offset(left + 52 + (colW - 60) / 2, top + 16),
        color: colors.textPrimary,
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        maxWidth: colW - 60,
      );
      _drawText(
        canvas,
        cards[i].rule,
        Offset(left + colW / 2, top + 34 + (rowH - 40) / 2),
        color: colors.textSecondary,
        fontSize: 9.5,
        maxWidth: colW - 16,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 16. pedestrian_cyclist_priority_2026
  // ---------------------------------------------------------------------------
  void _paintPedestrianCyclistPriority2026(Canvas canvas, Size size) {
    const double pad = 12;
    final double topH = size.height * 0.48;
    final RRect roadRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pad, pad, size.width - pad * 2, topH),
      const Radius.circular(10),
    );
    canvas.drawRRect(roadRect, Paint()..color = _asphalt);

    // Pas przejścia D-6 po lewej + odstęp 1 m od roweru po prawej
    final double zebraX = pad + (size.width - pad * 2) * 0.22;
    for (int z = 0; z < 4; z++) {
      canvas.drawRect(
        Rect.fromLTWH(
          zebraX - 18,
          pad + 10 + z * ((topH - 20) / 4),
          36,
          (topH - 28) / 5,
        ),
        Paint()..color = Colors.white,
      );
    }
    _drawPillLabel(
      canvas,
      'D-6: Auto ustępuje wchodzącemu • Tramwaj NIE!',
      Offset(pad + (size.width - pad * 2) * 0.30, pad + 16),
      bgColor: _signBlue,
      textColor: Colors.white,
      fontSize: 9.5,
    );

    final double carY = pad + topH * 0.68;
    final double bikeY = pad + topH * 0.36;
    final double rightCenter = pad + (size.width - pad * 2) * 0.74;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(rightCenter, carY), width: 58, height: 24),
        const Radius.circular(6),
      ),
      Paint()..color = colors.primary,
    );
    _drawText(
      canvas,
      'AUTO',
      Offset(rightCenter, carY),
      color: Colors.white,
      fontSize: 9,
      fontWeight: FontWeight.w800,
      maxWidth: 50,
    );
    canvas.drawCircle(
      Offset(rightCenter, bikeY),
      8,
      Paint()..color = colors.success,
    );
    _drawDimensionLine(
      canvas,
      Offset(rightCenter + 38, bikeY),
      Offset(rightCenter + 38, carY),
      'min. 1 m',
      colors.warning,
    );

    // Dolne 3 kolumny: Rower / E-hulajnoga / UTO vs UWR
    final double botTop = pad + topH + 8;
    final double botH = size.height - botTop - pad;
    final double colW = (size.width - pad * 2 - 16) / 3;
    final List<({String head, String desc, Color color})> cols = [
      (
        head: 'ROWER',
        desc: 'Chodnik: dziecko <=10 l., >=2m i >50 km/h lub ulewa/śnieg',
        color: colors.primary,
      ),
      (
        head: 'E-HULAJNOGA (20)',
        desc: 'DDR -> Jezdnia TYLKO <=30 km/h -> Chodnik ~6 km/h (0 pasażerów)',
        color: colors.success,
      ),
      (
        head: 'UTO vs UWR',
        desc: 'UTO: zakaz jezdni! • UWR (rolki): status PIESZEGO + DDR',
        color: colors.warning,
      ),
    ];
    for (int i = 0; i < cols.length; i++) {
      final double x = pad + i * (colW + 8);
      final RRect box = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, botTop, colW, botH),
        const Radius.circular(9),
      );
      canvas.drawRRect(box, Paint()..color = _panelBg);
      canvas.drawRRect(
        box,
        Paint()
          ..color = cols[i].color.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _drawText(
        canvas,
        cols[i].head,
        Offset(x + colW / 2, botTop + 14),
        color: colors.textPrimary,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        maxWidth: colW - 8,
      );
      _drawText(
        canvas,
        cols[i].desc,
        Offset(x + colW / 2, botTop + 26 + (botH - 30) / 2),
        color: colors.textSecondary,
        fontSize: 9,
        maxWidth: colW - 10,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 17. railway_crossing_g1_posts
  // ---------------------------------------------------------------------------
  void _paintRailwayCrossingG1Posts(Canvas canvas, Size size) {
    const double pad = 14;
    final double w = size.width - pad * 2;
    final double roadY = size.height * 0.62;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(pad, roadY - 16, w, 32),
        const Radius.circular(8),
      ),
      Paint()..color = _asphalt,
    );

    final List<({double frac, int bars, String code, String dist})> posts = [
      (frac: 0.14, bars: 3, code: 'G-1a', dist: '300 m'),
      (frac: 0.38, bars: 2, code: 'G-1b', dist: '200 m'),
      (frac: 0.62, bars: 1, code: 'G-1c', dist: '100 m'),
    ];

    for (final p in posts) {
      final double px = pad + w * p.frac;
      final Rect postRect = Rect.fromCenter(
        center: Offset(px, roadY - 46),
        width: 24,
        height: 44,
      );
      canvas.drawRect(postRect, Paint()..color = Colors.white);
      canvas.drawRect(
        postRect,
        Paint()
          ..color = Colors.black87
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      for (int b = 0; b < p.bars; b++) {
        final double by = postRect.top + 8 + b * 10;
        canvas.drawLine(
          Offset(postRect.left + 3, by + 5),
          Offset(postRect.right - 3, by),
          Paint()
            ..color = _signRed
            ..strokeWidth = 3.2,
        );
      }
      _drawText(
        canvas,
        '${p.code}\n${p.dist}',
        Offset(px, roadY + 32),
        color: colors.textPrimary,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        maxWidth: 72,
      );
    }

    // Torowisko i sygnalizator po prawej
    final double railX = pad + w * 0.85;
    canvas.drawLine(
      Offset(railX - 5, pad + 6),
      Offset(railX - 5, size.height - pad - 6),
      Paint()
        ..color = colors.textSecondary
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      Offset(railX + 5, pad + 6),
      Offset(railX + 5, size.height - pad - 6),
      Paint()
        ..color = colors.textSecondary
        ..strokeWidth = 3,
    );
    _drawPillLabel(
      canvas,
      'G-3 (1 tor) / G-4 (wiele)\nCzerwone miga = STÓJ!',
      Offset(railX - 18, pad + 24),
      bgColor: _signRed,
      textColor: Colors.white,
      fontSize: 9.5,
    );
  }

  // ---------------------------------------------------------------------------
  // 18. exterior_lights_matrix_2026
  // ---------------------------------------------------------------------------
  void _paintExteriorLightsMatrix2026(Canvas canvas, Size size) {
    const double pad = 12;
    const double gap = 8;
    final double rowH = (size.height - pad * 2 - gap * 2) / 3;
    final double w = size.width - pad * 2;

    final List<({String badge, String title, String rule, Color color})> rows = [
      (
        badge: 'DRL (Dzienne)',
        title: 'Tylko świt–zmierzch + dobra przejrzystość (poza tunelem!)',
        rule: 'UWAGA: Z tyłu pojazdu NIE świecą światła pozycyjne!',
        color: colors.warning,
      ),
      (
        badge: 'MIJANIA',
        title: 'Obowiązkowe 24/7 (w deszczu, mgle, śniegu, tunelu D-37 i w nocy)',
        rule: 'Świecą przód + tył • Długie wyłącz przed autem, kolumną i pociągiem',
        color: colors.success,
      ),
      (
        badge: 'MGŁOWE TYLNE',
        title: 'WYŁĄCZNIE gdy widoczność spadnie poniżej 50 metrów (< 50 m)!',
        rule: 'Przednie mgłowe: mgła/opady LUB nocą na drodze krętej (A-3/A-4 + T-5)',
        color: _signRed,
      ),
    ];

    for (int i = 0; i < rows.length; i++) {
      final double top = pad + i * (rowH + gap);
      final RRect r = RRect.fromRectAndRadius(
        Rect.fromLTWH(pad, top, w, rowH),
        const Radius.circular(10),
      );
      canvas.drawRRect(r, Paint()..color = _panelBg);
      canvas.drawRRect(
        r,
        Paint()
          ..color = rows[i].color.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawPillLabel(
        canvas,
        rows[i].badge,
        Offset(pad + 64, top + rowH / 2),
        bgColor: rows[i].color,
        textColor: rows[i].color == colors.warning
            ? const Color(0xFF0F172A)
            : Colors.white,
        fontSize: 9.5,
      );
      _drawText(
        canvas,
        '${rows[i].title}\n${rows[i].rule}',
        Offset(pad + 124 + (w - 132) / 2, top + rowH / 2),
        color: colors.textPrimary,
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        maxWidth: w - 136,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 19. first_aid_erc_2026_chain
  // ---------------------------------------------------------------------------
  void _paintFirstAidErc2026Chain(Canvas canvas, Size size) {
    const double pad = 12;
    final double w = size.width - pad * 2;
    final double stepW = (w - 18) / 4;
    final double topH = size.height * 0.54;

    final List<({String num, String title, String sub, Color bg})> steps = [
      (
        num: '1. BEZPIECZEŃSTWO',
        title: 'Auto + Kamizelka',
        sub: 'Trójkąt 100 / 30–50 / 1m\nWyłącz zapłon',
        bg: colors.warning,
      ),
      (
        num: '2. ODDECH <= 10s',
        title: 'Wzrok•Słuch•Czucie',
        sub: 'Min. 2 oddechy w 10 s\nAgonalny = BRAK!',
        bg: colors.primary,
      ),
      (
        num: '3. 112 + RKO 30:2',
        title: '100–120/min • 5–6 cm',
        sub: 'Dziecko/Niemowlę:\nSTART 5 wdechów!',
        bg: _signRed,
      ),
      (
        num: '4. DEFIBRYLATOR AED',
        title: 'Prawy obojczyk + Bok',
        sub: 'Odsuń przy analizie\nPo wstrząsie -> 30:2!',
        bg: colors.success,
      ),
    ];

    for (int i = 0; i < steps.length; i++) {
      final double left = pad + i * (stepW + 6);
      final RRect card = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, pad, stepW, topH),
        const Radius.circular(10),
      );
      canvas.drawRRect(card, Paint()..color = _panelBg);
      canvas.drawRRect(
        card,
        Paint()
          ..color = steps[i].bg.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      _drawPillLabel(
        canvas,
        steps[i].num,
        Offset(left + stepW / 2, pad + 14),
        bgColor: steps[i].bg,
        textColor: steps[i].bg == colors.warning
            ? const Color(0xFF0F172A)
            : Colors.white,
        fontSize: 8.5,
      );
      _drawText(
        canvas,
        '${steps[i].title}\n${steps[i].sub}',
        Offset(left + stepW / 2, pad + 26 + (topH - 28) / 2),
        color: colors.textPrimary,
        fontSize: 9,
        fontWeight: FontWeight.w700,
        maxWidth: stepW - 8,
      );
    }

    final double botTop = pad + topH + 10;
    final double botH = size.height - botTop - pad;
    final RRect footer = RRect.fromRectAndRadius(
      Rect.fromLTWH(pad, botTop, w, botH),
      const Radius.circular(10),
    );
    canvas.drawRRect(footer, Paint()..color = _panelBg);
    canvas.drawRRect(
      footer,
      Paint()
        ..color = _panelBorder
        ..style = PaintingStyle.stroke,
    );
    _drawText(
      canvas,
      'Nieprzytomny + ODDYCHA = Pozycja boczna (kontrola co 1 min) • Motocyklista: kask zdejmuj TYLKO przy braku oddechu / wymiotach (w 2 osoby!)',
      Offset(pad + w / 2, botTop + botH / 2),
      color: colors.textPrimary,
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      maxWidth: w - 20,
    );
  }

  // ---------------------------------------------------------------------------
  // 20. alcohol_points_thresholds_2026
  // ---------------------------------------------------------------------------
  void _paintAlcoholPointsThresholds2026(Canvas canvas, Size size) {
    const double pad = 12;
    final double w = size.width - pad * 2;
    const double barH = 34;

    // Pasek progów alkoholu na górze
    final double seg1 = w * 0.28;
    final double seg2 = w * 0.34;
    final double seg3 = w - seg1 - seg2 - 8;

    void drawSeg(double x, double sw, Color bg, Color fg, String txt) {
      final RRect rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, pad, sw, barH),
        const Radius.circular(8),
      );
      canvas.drawRRect(rr, Paint()..color = bg);
      _drawText(
        canvas,
        txt,
        Offset(x + sw / 2, pad + barH / 2),
        color: fg,
        fontSize: 9.2,
        fontWeight: FontWeight.w800,
        maxWidth: sw - 8,
      );
    }

    drawSeg(pad, seg1, colors.success, Colors.white, '< 0,2‰ (<0,1 mg/l)\nDopuszczalne w PL');
    drawSeg(
      pad + seg1 + 4,
      seg2,
      colors.warning,
      const Color(0xFF0F172A),
      '0,2‰ – 0,5‰: Po użyciu\nWYKROCZENIE (zakaz 6m–3l)',
    );
    drawSeg(
      pad + seg1 + seg2 + 8,
      seg3,
      _signRed,
      Colors.white,
      '> 0,5‰: Nietrzeźwość\nPRZESTĘPSTWO (do 3 lat KK)',
    );

    // Dolne 3 kafelki: Punkty 20 vs 24, Art. 135 (3 mies.), Badania 3-2-1
    const double botTop = pad + barH + 10;
    final double botH = size.height - botTop - pad;
    final double colW = (w - 16) / 3;
    final List<({String t, String b, Color c})> tiles = [
      (
        t: 'PUNKTY 20 vs 24',
        b: '1. rok: max 20 pkt (brak kursu!)\n>1 rok: 24 pkt • Kasowanie: 1 rok od opłacenia',
        c: colors.primary,
      ),
      (
        t: 'ART. 135 (3 MIES.) & 2×',
        b: '>+50 km/h w D-42 lub >+2 osoby\nRecydywa 2 lata = mandat 2× (do 5000 zł)',
        c: _signRed,
      ),
      (
        t: 'BADANIA SKP 3–2–1',
        b: 'Nowe auto: 3 lata -> 2 lata -> 1 rok\nLPG / TAXI / „L” = CO 1 ROK od nowości!',
        c: colors.success,
      ),
    ];
    for (int i = 0; i < tiles.length; i++) {
      final double x = pad + i * (colW + 8);
      final RRect box = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, botTop, colW, botH),
        const Radius.circular(10),
      );
      canvas.drawRRect(box, Paint()..color = _panelBg);
      canvas.drawRRect(
        box,
        Paint()
          ..color = tiles[i].c.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawText(
        canvas,
        tiles[i].t,
        Offset(x + colW / 2, botTop + 15),
        color: colors.textPrimary,
        fontSize: 9.8,
        fontWeight: FontWeight.w800,
        maxWidth: colW - 8,
      );
      _drawText(
        canvas,
        tiles[i].b,
        Offset(x + colW / 2, botTop + 28 + (botH - 32) / 2),
        color: colors.textSecondary,
        fontSize: 8.8,
        maxWidth: colW - 10,
      );
    }
  }

  @override
  bool shouldRepaint(covariant OskSlideVisualDiagramPainter oldDelegate) {
    return oldDelegate.diagramId != diagramId ||
        oldDelegate.isDark != isDark ||
        oldDelegate.colors != colors;
  }
}
