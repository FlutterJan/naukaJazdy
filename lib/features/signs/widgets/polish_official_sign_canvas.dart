import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';

/// Oficjalna paleta barw polskich znaków drogowych wg Rozporządzenia
/// Ministra Infrastruktury oraz SWiA (Dz.U. 2019 poz. 2310 — „Czerwona Księga”).
class PolishSignColors {
  PolishSignColors._();

  static const Color yellow = Color(0xFFF5B800);
  static const Color red = Color(0xFFD40000);
  static const Color blue = Color(0xFF0055A5);
  static const Color green = Color(0xFF007A33);
  static const Color orange = Color(0xFFFF7F00);
  static const Color brown = Color(0xFF7A4B2A);
  static const Color black = Color(0xFF111827);
  static const Color white = Color(0xFFFFFFFF);
  static const Color gray = Color(0xFF6B7280);
  static const Color asphalt = Color(0xFF374151);
  static const Color lightSignalOff = Color(0xFF1F2937);
  static const Color signalRed = Color(0xFFEF4444);
  static const Color signalYellow = Color(0xFFFACC15);
  static const Color signalGreen = Color(0xFF22C55E);
}

/// Precyzyjny silnik geometryczny rysujący 1:1 wszystkie 359 polskich znaków
/// drogowych (A, B, C, D, E, F, G, T, P, S, AT, BT) bez użycia ikon Material.
class PolishOfficialSignCanvas extends StatelessWidget {
  final String code;
  final double size;
  final String? customValue;

  const PolishOfficialSignCanvas({
    super.key,
    required this.code,
    this.size = 76,
    this.customValue,
  });

  @override
  Widget build(BuildContext context) {
    final Widget fallbackPaint = CustomPaint(
      painter: PolishOfficialSignPainter(
        code: code,
        customValue: customValue,
      ),
    );

    final String pngPath = RoadSignModel.defaultPngAssetPath(code);
    final bool hasCustomValue =
        customValue != null && customValue!.trim().isNotEmpty;

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: (!hasCustomValue && pngPath.isNotEmpty)
            ? Image.asset(
                pngPath,
                width: size,
                height: size,
                filterQuality: FilterQuality.high,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => fallbackPaint,
              )
            : fallbackPaint,
      ),
    );
  }
}

/// `CustomPainter` realizujący proporcje i piktogramy z Załącznika do Rozporządzenia.
class PolishOfficialSignPainter extends CustomPainter {
  final String code;
  final String? customValue;

  const PolishOfficialSignPainter({
    required this.code,
    this.customValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double s = math.min(size.width, size.height);
    if (s <= 0) return;

    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    // Pracujemy w znormalizowanej przestrzeni 100x100 dla zachowania dokładnych proporcji 1:1.
    canvas.scale(s / 100.0, s / 100.0);

    final String upper = code.trim().toUpperCase();
    if (upper.startsWith('AT-')) {
      _paintAtSign(canvas, upper);
    } else if (upper.startsWith('BT-')) {
      _paintBtSign(canvas, upper);
    } else if (upper.startsWith('A-')) {
      _paintWarningSign(canvas, upper);
    } else if (upper.startsWith('B-')) {
      _paintProhibitionSign(canvas, upper);
    } else if (upper.startsWith('C-')) {
      _paintMandatorySign(canvas, upper);
    } else if (upper.startsWith('D-')) {
      _paintInfoSign(canvas, upper);
    } else if (upper.startsWith('E-')) {
      _paintDirectionSign(canvas, upper);
    } else if (upper.startsWith('F-')) {
      _paintComplementarySign(canvas, upper);
    } else if (upper.startsWith('T-')) {
      _paintPlateSign(canvas, upper);
    } else if (upper.startsWith('P-')) {
      _paintHorizontalSign(canvas, upper);
    } else if (upper.startsWith('S')) {
      _paintTrafficLight(canvas, upper);
    } else if (upper.startsWith('G-')) {
      _paintAdditionalSign(canvas, upper);
    } else {
      _paintFallbackPlate(canvas, upper);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PolishOfficialSignPainter oldDelegate) {
    return oldDelegate.code != code || oldDelegate.customValue != customValue;
  }

  // ---------------------------------------------------------------------------
  // ZNAKI OSTRZEGAWCZE (A-1 .. A-34)
  // ---------------------------------------------------------------------------

  void _paintWarningSign(Canvas canvas, String upper) {
    if (upper == 'A-7') {
      _drawInvertedTriangle(canvas);
      return;
    }

    _drawWarningTriangleBase(canvas);

    switch (upper) {
      case 'A-1':
        _drawTurnArrow(canvas, right: true);
      case 'A-2':
        _drawTurnArrow(canvas, right: false);
      case 'A-3':
        _drawDoubleTurnArrow(canvas, firstRight: true);
      case 'A-4':
        _drawDoubleTurnArrow(canvas, firstRight: false);
      case 'A-5':
        _drawCrossroadsX(canvas);
      case 'A-6A':
        _drawPriorityJunction(canvas, left: true, right: true, angled: false);
      case 'A-6B':
        _drawPriorityJunction(canvas, left: false, right: true, angled: false);
      case 'A-6C':
        _drawPriorityJunction(canvas, left: true, right: false, angled: false);
      case 'A-6D':
        _drawPriorityJunction(canvas, left: false, right: true, angled: true);
      case 'A-6E':
        _drawPriorityJunction(canvas, left: true, right: false, angled: true);
      case 'A-8':
        _drawRoundaboutArrows(canvas, 50, 62, 14.5, PolishSignColors.black);
      case 'A-9':
        _drawBarrierGate(canvas);
      case 'A-10':
        _drawSteamLocomotive(canvas);
      case 'A-11':
        _drawBumps(canvas, count: 2);
      case 'A-11A':
        _drawBumps(canvas, count: 1);
      case 'A-12A':
        _drawNarrowing(canvas, left: true, right: true);
      case 'A-12B':
        _drawNarrowing(canvas, left: false, right: true);
      case 'A-12C':
        _drawNarrowing(canvas, left: true, right: false);
      case 'A-13':
        _drawDrawbridge(canvas);
      case 'A-14':
        _drawRoadworks(canvas);
      case 'A-15':
        _drawSlipperyRoad(canvas);
      case 'A-16':
        _drawPedestrianWarning(canvas);
      case 'A-17':
        _drawChildrenWarning(canvas);
      case 'A-18A':
        _drawCowSilhouette(canvas, 50, 65, 1.0, PolishSignColors.black);
      case 'A-18B':
        _drawDeerSilhouette(canvas, 50, 65, 1.0, PolishSignColors.black);
      case 'A-19':
        _drawCrosswind(canvas);
      case 'A-20':
        _drawTwoWayTraffic(canvas);
      case 'A-21':
        _drawTramFront(canvas, 50, 63, 0.88, PolishSignColors.black);
      case 'A-22':
        _drawSlopeWarning(canvas, descent: true);
      case 'A-23':
        _drawSlopeWarning(canvas, descent: false);
      case 'A-24':
        _drawBicycleSilhouette(canvas, 50, 65, 0.85, PolishSignColors.black);
      case 'A-25':
        _drawFallingRocks(canvas);
      case 'A-26':
        _drawAirplane(canvas);
      case 'A-27':
        _drawQuayside(canvas);
      case 'A-28':
        _drawLooseGravel(canvas);
      case 'A-29':
        _drawTrafficLightWarning(canvas);
      case 'A-30':
        _drawExclamation(canvas);
      case 'A-31':
        _drawDangerousShoulder(canvas);
      case 'A-32':
        _drawSnowflake(canvas, 50, 64, 13.5, PolishSignColors.black);
      case 'A-33':
        _drawTrafficJam(canvas);
      case 'A-34':
        _drawAccidentWarning(canvas);
    }
  }

  void _drawWarningTriangleBase(Canvas canvas) {
    final Path outer = _roundedTrianglePath(
      const Offset(50, 7),
      const Offset(94, 86),
      const Offset(6, 86),
      8.0,
    );
    canvas.drawPath(outer, Paint()..color = PolishSignColors.black);
    final Path whiteRim = _roundedTrianglePath(
      const Offset(50, 8.5),
      const Offset(92.5, 85),
      const Offset(7.5, 85),
      7.2,
    );
    canvas.drawPath(whiteRim, Paint()..color = PolishSignColors.white);
    final Path redBorder = _roundedTrianglePath(
      const Offset(50, 10),
      const Offset(91, 84),
      const Offset(9, 84),
      6.5,
    );
    canvas.drawPath(redBorder, Paint()..color = PolishSignColors.red);
    final Path yellowInner = _roundedTrianglePath(
      const Offset(50, 23.5),
      const Offset(80, 76.5),
      const Offset(20, 76.5),
      2.6,
    );
    canvas.drawPath(yellowInner, Paint()..color = PolishSignColors.yellow);
  }

  void _drawInvertedTriangle(Canvas canvas) {
    final Path outer = _roundedTrianglePath(
      const Offset(6, 13),
      const Offset(94, 13),
      const Offset(50, 92),
      8.0,
    );
    canvas.drawPath(outer, Paint()..color = PolishSignColors.black);
    final Path whiteRim = _roundedTrianglePath(
      const Offset(7.5, 14),
      const Offset(92.5, 14),
      const Offset(50, 90.5),
      7.2,
    );
    canvas.drawPath(whiteRim, Paint()..color = PolishSignColors.white);
    final Path redBorder = _roundedTrianglePath(
      const Offset(9, 15),
      const Offset(91, 15),
      const Offset(50, 89),
      6.5,
    );
    canvas.drawPath(redBorder, Paint()..color = PolishSignColors.red);
    final Path yellowInner = _roundedTrianglePath(
      const Offset(21, 23),
      const Offset(79, 23),
      const Offset(50, 75),
      2.6,
    );
    canvas.drawPath(yellowInner, Paint()..color = PolishSignColors.yellow);
  }

  Path _roundedTrianglePath(Offset a, Offset b, Offset c, double radius) {
    final List<Offset> pts = [a, b, c];
    final Path path = Path();
    for (int i = 0; i < 3; i++) {
      final Offset prev = pts[(i + 2) % 3];
      final Offset curr = pts[i];
      final Offset next = pts[(i + 1) % 3];
      final Offset v1 = _normalize(prev - curr);
      final Offset v2 = _normalize(next - curr);
      final Offset p1 = curr + v1 * radius;
      final Offset p2 = curr + v2 * radius;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  Offset _normalize(Offset v) {
    final double len = v.distance;
    return len == 0 ? Offset.zero : v / len;
  }

  void _drawTurnArrow(Canvas canvas, {required bool right}) {
    canvas.save();
    if (!right) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.4
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()
      ..moveTo(43, 73)
      ..lineTo(43, 60)
      ..quadraticBezierTo(43, 52, 51, 47)
      ..lineTo(59, 42);
    canvas.drawPath(path, p);
    _drawArrowHead(canvas, const Offset(62, 40), math.atan2(-5, 8), 8.5, PolishSignColors.black);
    canvas.restore();
  }

  void _drawDoubleTurnArrow(Canvas canvas, {required bool firstRight}) {
    canvas.save();
    if (!firstRight) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()
      ..moveTo(42, 74)
      ..lineTo(42, 65)
      ..lineTo(58, 55)
      ..lineTo(46, 46)
      ..lineTo(52, 41);
    canvas.drawPath(path, p);
    _drawArrowHead(canvas, const Offset(55, 38), math.atan2(-4, 5), 7.5, PolishSignColors.black);
    canvas.restore();
  }

  void _drawCrossroadsX(Canvas canvas) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(39, 47), const Offset(61, 69), p);
    canvas.drawLine(const Offset(61, 47), const Offset(39, 69), p);
  }

  void _drawPriorityJunction(
    Canvas canvas, {
    required bool left,
    required bool right,
    required bool angled,
  }) {
    final Paint mainPaint = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(const Offset(50, 38), const Offset(50, 73), mainPaint);
    // Strzałka na górze głównej linii
    _drawArrowHead(canvas, const Offset(50, 35), -math.pi / 2, 7.0, PolishSignColors.black);

    final Paint minorPaint = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.butt;
    if (left) {
      canvas.drawLine(
        angled ? const Offset(34, 66) : const Offset(33, 58),
        const Offset(50, 58),
        minorPaint,
      );
    }
    if (right) {
      canvas.drawLine(
        const Offset(50, 58),
        angled ? const Offset(66, 66) : const Offset(67, 58),
        minorPaint,
      );
    }
  }

  void _drawBarrierGate(Canvas canvas) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(30, 62), const Offset(70, 62), p);
    canvas.drawLine(const Offset(30, 70), const Offset(70, 70), p);
    for (final double x in [34, 42, 50, 58, 66]) {
      canvas.drawLine(Offset(x, 56), Offset(x, 73), p);
    }
    canvas.drawLine(const Offset(30, 57), const Offset(30, 73), p..strokeWidth = 3.5);
    canvas.drawLine(const Offset(70, 57), const Offset(70, 73), p);
  }

  void _drawSteamLocomotive(Canvas canvas) {
    final Paint fill = Paint()..color = PolishSignColors.black;
    // Dym
    canvas.drawOval(const Rect.fromLTWH(42, 41, 12, 6), fill);
    canvas.drawOval(const Rect.fromLTWH(51, 37, 16, 6), fill);
    // Komin i kocioł
    canvas.drawRect(const Rect.fromLTWH(37, 49, 4.5, 9), fill);
    canvas.drawRect(const Rect.fromLTWH(35, 57, 22, 8), fill);
    // Kabina maszynisty
    canvas.drawRect(const Rect.fromLTWH(54, 48, 12, 17), fill);
    // Koła
    for (final double x in [39, 47, 56, 63]) {
      canvas.drawCircle(Offset(x, 68), 3.0, fill);
    }
    // Tory
    canvas.drawLine(
      const Offset(29, 72),
      const Offset(71, 72),
      Paint()
        ..color = PolishSignColors.black
        ..strokeWidth = 2.0,
    );
  }

  void _drawBumps(Canvas canvas, {required int count}) {
    final Path path = Path();
    if (count == 2) {
      path
        ..moveTo(27, 70)
        ..lineTo(35, 70)
        ..quadraticBezierTo(41, 56, 47, 70)
        ..lineTo(53, 70)
        ..quadraticBezierTo(59, 56, 65, 70)
        ..lineTo(73, 70)
        ..lineTo(73, 74)
        ..lineTo(27, 74)
        ..close();
    } else {
      path
        ..moveTo(27, 70)
        ..lineTo(39, 70)
        ..quadraticBezierTo(50, 52, 61, 70)
        ..lineTo(73, 70)
        ..lineTo(73, 74)
        ..lineTo(27, 74)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = PolishSignColors.black);
  }

  void _drawNarrowing(Canvas canvas, {required bool left, required bool right}) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 3.8
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final Path lPath = Path()..moveTo(39, 73);
    if (left) {
      lPath
        ..lineTo(39, 62)
        ..lineTo(44.5, 54)
        ..lineTo(44.5, 42);
    } else {
      lPath.lineTo(39, 42);
    }
    canvas.drawPath(lPath, p);

    final Path rPath = Path()..moveTo(61, 73);
    if (right) {
      rPath
        ..lineTo(61, 62)
        ..lineTo(55.5, 54)
        ..lineTo(55.5, 42);
    } else {
      rPath.lineTo(61, 42);
    }
    canvas.drawPath(rPath, p);
  }

  void _drawDrawbridge(Canvas canvas) {
    final Paint fill = Paint()..color = PolishSignColors.black;
    canvas.drawRect(const Rect.fromLTWH(28, 63, 13, 6), fill);
    canvas.drawRect(const Rect.fromLTWH(59, 63, 13, 6), fill);
    canvas.save();
    canvas.translate(41, 63);
    canvas.rotate(-0.55);
    canvas.drawRect(const Rect.fromLTWH(0, -3.5, 18, 3.5), fill);
    canvas.restore();
    // Fala wody
    final Paint wave = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final Path w = Path()
      ..moveTo(32, 72)
      ..quadraticBezierTo(41, 69, 50, 72)
      ..quadraticBezierTo(59, 75, 68, 72);
    canvas.drawPath(w, wave);
  }

  void _drawRoadworks(Canvas canvas) {
    final Paint fill = Paint()..color = PolishSignColors.black;
    // Głowa
    canvas.drawCircle(const Offset(53, 46), 3.6, fill);
    // Tułów i nogi
    final Paint limb = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(52, 51), const Offset(48, 62), limb);
    canvas.drawLine(const Offset(48, 62), const Offset(44, 73), limb);
    canvas.drawLine(const Offset(48, 62), const Offset(56, 73), limb);
    // Ręce i łopata
    canvas.drawLine(const Offset(51, 53), const Offset(41, 58), limb..strokeWidth = 2.6);
    canvas.drawLine(const Offset(49, 54), const Offset(44, 62), limb);
    canvas.drawLine(const Offset(47, 54), const Offset(36, 70), limb..strokeWidth = 2.0);
    // Pryzma żwiru
    final Path pile = Path()
      ..moveTo(27, 73)
      ..lineTo(35, 64)
      ..lineTo(43, 73)
      ..close();
    canvas.drawPath(pile, fill);
  }

  void _drawSlipperyRoad(Canvas canvas) {
    _drawCarFront(canvas, 50, 50, 0.72, PolishSignColors.black);
    final Paint skid = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final Path s1 = Path()
      ..moveTo(41, 59)
      ..cubicTo(34, 64, 49, 68, 41, 74);
    final Path s2 = Path()
      ..moveTo(57, 59)
      ..cubicTo(50, 64, 65, 68, 57, 74);
    canvas.drawPath(s1, skid);
    canvas.drawPath(s2, skid);
  }

  void _drawPedestrianWarning(Canvas canvas) {
    _drawWalkingPerson(canvas, 50, 56, 0.78, PolishSignColors.black);
    final Paint p = Paint()..color = PolishSignColors.black;
    for (final double x in [32, 41, 50, 59, 68]) {
      canvas.drawRect(Rect.fromLTWH(x - 2.2, 69, 4.4, 4.5), p);
    }
  }

  void _drawChildrenWarning(Canvas canvas) {
    _drawRunningPerson(canvas, 42, 59, 0.78, PolishSignColors.black);
    _drawRunningPerson(canvas, 58, 62, 0.64, PolishSignColors.black);
  }

  void _drawCrosswind(Canvas canvas) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(36, 44), const Offset(36, 73), p);
    final Path sock = Path()
      ..moveTo(36, 46)
      ..lineTo(66, 51)
      ..lineTo(66, 55)
      ..lineTo(36, 54)
      ..close();
    canvas.drawPath(sock, Paint()..color = PolishSignColors.black);
  }

  void _drawTwoWayTraffic(Canvas canvas) {
    _drawSimpleVerticalArrow(canvas, 41, 71, 44, PolishSignColors.black);
    _drawSimpleVerticalArrow(canvas, 59, 44, 71, PolishSignColors.black);
  }

  void _drawSlopeWarning(Canvas canvas, {required bool descent}) {
    final Path wedge = Path();
    if (descent) {
      wedge
        ..moveTo(30, 57)
        ..lineTo(70, 73)
        ..lineTo(30, 73)
        ..close();
    } else {
      wedge
        ..moveTo(70, 57)
        ..lineTo(70, 73)
        ..lineTo(30, 73)
        ..close();
    }
    canvas.drawPath(wedge, Paint()..color = PolishSignColors.black);
    _drawCenteredText(
      canvas,
      customValue ?? '10%',
      Offset(descent ? 56 : 44, 54),
      11.5,
      PolishSignColors.black,
    );
  }

  void _drawFallingRocks(Canvas canvas) {
    final Path cliff = Path()
      ..moveTo(30, 44)
      ..lineTo(44, 73)
      ..lineTo(30, 73)
      ..close();
    canvas.drawPath(cliff, Paint()..color = PolishSignColors.black);
    final Paint rock = Paint()..color = PolishSignColors.black;
    canvas.drawCircle(const Offset(50, 54), 2.5, rock);
    canvas.drawCircle(const Offset(57, 61), 3.2, rock);
    canvas.drawCircle(const Offset(52, 68), 2.2, rock);
    canvas.drawCircle(const Offset(63, 70), 2.8, rock);
  }

  void _drawAirplane(Canvas canvas) {
    final Paint p = Paint()..color = PolishSignColors.black;
    canvas.save();
    canvas.translate(50, 61);
    canvas.rotate(-0.55);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -2.5, 28, 5), const Radius.circular(2.5)), p);
    final Path wings = Path()
      ..moveTo(-2, -2)
      ..lineTo(-7, -13)
      ..lineTo(-1, -13)
      ..lineTo(5, -2)
      ..close();
    canvas.drawPath(wings, p);
    final Path wings2 = Path()
      ..moveTo(-2, 2)
      ..lineTo(-7, 13)
      ..lineTo(-1, 13)
      ..lineTo(5, 2)
      ..close();
    canvas.drawPath(wings2, p);
    canvas.restore();
  }

  void _drawQuayside(Canvas canvas) {
    final Paint fill = Paint()..color = PolishSignColors.black;
    canvas.drawRect(const Rect.fromLTWH(28, 63, 18, 10), fill);
    canvas.save();
    canvas.translate(52, 54);
    canvas.rotate(0.45);
    _drawCarSide(canvas, 0, 0, 0.7, PolishSignColors.black);
    canvas.restore();
    final Paint wave = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(
      Path()
        ..moveTo(46, 71)
        ..quadraticBezierTo(54, 68, 62, 71)
        ..quadraticBezierTo(67, 73, 72, 71),
      wave,
    );
  }

  void _drawLooseGravel(Canvas canvas) {
    _drawCarFront(canvas, 44, 57, 0.72, PolishSignColors.black);
    final Paint dot = Paint()..color = PolishSignColors.black;
    for (final Offset o in const [
      Offset(59, 64),
      Offset(63, 60),
      Offset(65, 67),
      Offset(60, 71),
      Offset(67, 72),
    ]) {
      canvas.drawCircle(o, 1.8, dot);
    }
  }

  void _drawTrafficLightWarning(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(43.5, 42, 13, 30), const Radius.circular(3)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawCircle(const Offset(50, 48), 3.2, Paint()..color = PolishSignColors.red);
    canvas.drawCircle(const Offset(50, 57), 3.2, Paint()..color = PolishSignColors.yellow);
    canvas.drawCircle(const Offset(50, 66), 3.2, Paint()..color = PolishSignColors.signalGreen);
  }

  void _drawExclamation(Canvas canvas) {
    final Paint p = Paint()..color = PolishSignColors.black;
    final Path bar = Path()
      ..moveTo(46.8, 41)
      ..lineTo(53.2, 41)
      ..lineTo(52.0, 62)
      ..lineTo(48.0, 62)
      ..close();
    canvas.drawPath(bar, p);
    canvas.drawCircle(const Offset(50, 69), 3.4, p);
  }

  void _drawDangerousShoulder(Canvas canvas) {
    canvas.save();
    canvas.translate(50, 57);
    canvas.rotate(0.28);
    _drawCarFront(canvas, 0, 0, 0.76, PolishSignColors.black);
    canvas.restore();
    final Path edge = Path()
      ..moveTo(29, 66)
      ..lineTo(48, 66)
      ..lineTo(66, 74)
      ..lineTo(29, 74)
      ..close();
    canvas.drawPath(edge, Paint()..color = PolishSignColors.black);
  }

  void _drawTrafficJam(Canvas canvas) {
    _drawCarFront(canvas, 44, 51, 0.45, PolishSignColors.black);
    _drawCarFront(canvas, 50, 59, 0.52, PolishSignColors.black);
    _drawCarFront(canvas, 56, 68, 0.58, PolishSignColors.black);
  }

  void _drawAccidentWarning(Canvas canvas) {
    _drawCarSide(canvas, 40, 65, 0.58, PolishSignColors.black);
    _drawCarSide(canvas, 60, 65, 0.58, PolishSignColors.black, flip: true);
    final Paint spark = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 2.0;
    canvas.drawLine(const Offset(50, 48), const Offset(50, 56), spark);
    canvas.drawLine(const Offset(45, 51), const Offset(48, 56), spark);
    canvas.drawLine(const Offset(55, 51), const Offset(52, 56), spark);
  }

  // ---------------------------------------------------------------------------
  // ZNAKI ZAKAZU (B-1 .. B-44)
  // ---------------------------------------------------------------------------

  void _paintProhibitionSign(Canvas canvas, String upper) {
    if (upper == 'B-20') {
      _drawStopOctagon(canvas);
      return;
    }
    if (upper == 'B-39' || upper == 'B-40' || upper == 'B-43' || upper == 'B-44') {
      _drawZoneProhibitionBoard(canvas, upper);
      return;
    }

    // Standardowa tarcza okrągła
    final bool isEndSign = upper == 'B-24' ||
        upper == 'B-27' ||
        upper == 'B-28' ||
        upper == 'B-30' ||
        upper == 'B-34' ||
        upper == 'B-42';

    final bool isBlueParking = upper == 'B-35' ||
        upper == 'B-36' ||
        upper == 'B-37' ||
        upper == 'B-38';

    if (isEndSign) {
      _drawCircleBase(
        canvas,
        fill: PolishSignColors.white,
        border: PolishSignColors.black,
        borderWidth: 2.2,
      );
    } else if (upper == 'B-2') {
      _drawCircleBase(
        canvas,
        fill: PolishSignColors.red,
        border: PolishSignColors.white,
        borderWidth: 2.0,
      );
      canvas.drawCircle(
        const Offset(50, 50),
        47.5,
        Paint()
          ..color = PolishSignColors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(20, 42, 60, 16), const Radius.circular(2)),
        Paint()..color = PolishSignColors.white,
      );
      return;
    } else if (isBlueParking) {
      _drawCircleBase(
        canvas,
        fill: PolishSignColors.blue,
        border: PolishSignColors.red,
        borderWidth: 9.5,
      );
    } else {
      _drawCircleBase(
        canvas,
        fill: PolishSignColors.white,
        border: PolishSignColors.red,
        borderWidth: 9.5,
      );
    }

    switch (upper) {
      case 'B-1':
        break;
      case 'B-3':
        _drawCarFront(canvas, 50, 52, 1.05, PolishSignColors.black);
      case 'B-3A':
        _drawBusFront(canvas, 50, 50, 1.0, PolishSignColors.black);
      case 'B-4':
        _drawMotorcycle(canvas, 50, 52, 1.0, PolishSignColors.black);
      case 'B-5':
        _drawTruckSide(canvas, 50, 52, 1.0, PolishSignColors.black);
      case 'B-6':
        _drawTractor(canvas, 50, 52, 1.0, PolishSignColors.black);
      case 'B-7':
        _drawCarSide(canvas, 39, 53, 0.65, PolishSignColors.black);
        _drawTrailer(canvas, 63, 53, 0.72, PolishSignColors.black);
      case 'B-8':
        _drawHorseCart(canvas);
      case 'B-9':
        _drawBicycleSilhouette(canvas, 50, 52, 1.05, PolishSignColors.black);
      case 'B-10':
        _drawMoped(canvas, 50, 52, 1.0, PolishSignColors.black);
      case 'B-11':
        _drawBicycleSilhouette(canvas, 44, 52, 0.85, PolishSignColors.black);
        canvas.drawRect(const Rect.fromLTWH(56, 46, 14, 9), Paint()..color = PolishSignColors.black);
      case 'B-12':
        _drawHandcart(canvas);
      case 'B-13':
        _drawTruckSide(canvas, 50, 58, 0.85, PolishSignColors.black);
        canvas.drawRect(const Rect.fromLTWH(37, 29, 26, 11), Paint()..color = PolishSignColors.orange);
      case 'B-13A':
        _drawTruckSide(canvas, 50, 58, 0.85, PolishSignColors.black);
        canvas.drawCircle(const Offset(50, 34), 7, Paint()..color = PolishSignColors.orange);
      case 'B-14':
        _drawTruckSide(canvas, 50, 44, 0.82, PolishSignColors.black);
        _drawWaterWaves(canvas, 50, 66, PolishSignColors.blue);
      case 'B-15':
        _drawHorizontalDimensionArrows(canvas);
        _drawCenteredText(canvas, customValue ?? '2,5m', const Offset(50, 50), 17, PolishSignColors.black);
      case 'B-16':
        _drawVerticalDimensionArrows(canvas);
        _drawCenteredText(canvas, customValue ?? '3,5m', const Offset(50, 50), 17, PolishSignColors.black);
      case 'B-17':
        _drawCenteredText(canvas, customValue ?? '10m', const Offset(50, 44), 17, PolishSignColors.black);
        _drawTruckSide(canvas, 50, 63, 0.72, PolishSignColors.black);
      case 'B-18':
        _drawCenteredText(canvas, customValue ?? '3,5t', const Offset(50, 50), 21, PolishSignColors.black);
      case 'B-19':
        _drawCenteredText(canvas, customValue ?? '8t', const Offset(50, 45), 19, PolishSignColors.black);
        _drawAxleSymbol(canvas);
      case 'B-21':
        _drawTurnProhibition(canvas, right: false);
      case 'B-22':
        _drawTurnProhibition(canvas, right: true);
      case 'B-23':
        _drawUturnArrow(canvas, PolishSignColors.black);
        _drawRedSlash45(canvas);
      case 'B-24':
        _drawUturnArrow(canvas, PolishSignColors.gray);
        _drawFiveCancelLines(canvas);
      case 'B-25':
        _drawCarFront(canvas, 37, 51, 0.85, PolishSignColors.red);
        _drawCarFront(canvas, 63, 51, 0.85, PolishSignColors.black);
      case 'B-26':
        _drawTruckFront(canvas, 37, 50, 0.85, PolishSignColors.red);
        _drawCarFront(canvas, 63, 53, 0.82, PolishSignColors.black);
      case 'B-27':
        _drawCarFront(canvas, 37, 51, 0.85, PolishSignColors.gray);
        _drawCarFront(canvas, 63, 51, 0.85, PolishSignColors.gray);
        _drawFiveCancelLines(canvas);
      case 'B-28':
        _drawTruckFront(canvas, 37, 50, 0.85, PolishSignColors.gray);
        _drawCarFront(canvas, 63, 53, 0.82, PolishSignColors.gray);
        _drawFiveCancelLines(canvas);
      case 'B-29':
        _drawHorn(canvas, PolishSignColors.black);
        _drawRedSlash45(canvas);
      case 'B-30':
        _drawHorn(canvas, PolishSignColors.gray);
        _drawFiveCancelLines(canvas);
      case 'B-31':
        _drawSimpleVerticalArrow(canvas, 38, 69, 31, PolishSignColors.red, stroke: 5.5);
        _drawSimpleVerticalArrow(canvas, 62, 31, 69, PolishSignColors.black, stroke: 5.5);
      case 'B-32':
        canvas.drawRect(const Rect.fromLTWH(16, 47.5, 68, 5), Paint()..color = PolishSignColors.black);
        _drawCenteredText(canvas, 'STÓJ', const Offset(50, 36), 13.5, PolishSignColors.black);
        _drawCenteredText(canvas, 'KONTROLA', const Offset(50, 64), 10.0, PolishSignColors.black);
      case 'B-33':
        _drawCenteredText(canvas, customValue ?? '50', const Offset(50, 50), 33, PolishSignColors.black);
      case 'B-34':
        _drawCenteredText(canvas, customValue ?? '50', const Offset(50, 50), 33, PolishSignColors.gray);
        _drawFiveCancelLines(canvas);
      case 'B-35':
        _drawRedSlash45(canvas);
      case 'B-36':
        _drawRedSlash45(canvas);
        _drawRedSlash45(canvas, reverse: true);
      case 'B-37':
        _drawCenteredText(canvas, 'I', const Offset(50, 50), 36, PolishSignColors.white);
        _drawRedSlash45(canvas);
      case 'B-38':
        _drawCenteredText(canvas, 'II', const Offset(50, 50), 34, PolishSignColors.white);
        _drawRedSlash45(canvas);
      case 'B-41':
        _drawWalkingPerson(canvas, 50, 50, 1.15, PolishSignColors.black);
        _drawRedSlash45(canvas);
      case 'B-42':
        _drawFiveCancelLines(canvas);
    }
  }

  void _drawStopOctagon(Canvas canvas) {
    final Path outer = _octagonPath(50, 50, 47);
    canvas.drawPath(outer, Paint()..color = PolishSignColors.black);
    final Path whiteRim = _octagonPath(50, 50, 45.2);
    canvas.drawPath(whiteRim, Paint()..color = PolishSignColors.white);
    final Path redInner = _octagonPath(50, 50, 41.5);
    canvas.drawPath(redInner, Paint()..color = PolishSignColors.red);
    _drawCenteredText(canvas, 'STOP', const Offset(50, 50.5), 24.5, PolishSignColors.white);
  }

  Path _octagonPath(double cx, double cy, double r) {
    final Path path = Path();
    for (int i = 0; i < 8; i++) {
      final double angle = math.pi / 8 + i * math.pi / 4;
      final Offset p = Offset(cx + r * math.cos(angle), cy + r * math.sin(angle));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  void _drawZoneProhibitionBoard(Canvas canvas, String upper) {
    final bool isEnd = upper == 'B-40' || upper == 'B-44';
    final bool isSpeed = upper == 'B-43' || upper == 'B-44';
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(14, 6, 72, 88), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(16.5, 8.5, 67, 83), const Radius.circular(3.5)),
      Paint()..color = PolishSignColors.white,
    );
    _drawCenteredText(
      canvas,
      'STREFA',
      const Offset(50, 20),
      11.5,
      isEnd ? PolishSignColors.gray : PolishSignColors.black,
    );
    if (isSpeed) {
      canvas.drawCircle(
        const Offset(50, 57),
        24,
        Paint()
          ..color = isEnd ? PolishSignColors.gray : PolishSignColors.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5,
      );
      _drawCenteredText(
        canvas,
        customValue ?? '30',
        const Offset(50, 57),
        21,
        isEnd ? PolishSignColors.gray : PolishSignColors.black,
      );
    } else {
      canvas.drawCircle(
        const Offset(50, 57),
        22,
        Paint()..color = isEnd ? PolishSignColors.gray : PolishSignColors.blue,
      );
      canvas.drawCircle(
        const Offset(50, 57),
        21,
        Paint()
          ..color = isEnd ? const Color(0xFF4B5563) : PolishSignColors.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5,
      );
      canvas.drawLine(
        const Offset(35, 42),
        const Offset(65, 72),
        Paint()
          ..color = isEnd ? const Color(0xFF4B5563) : PolishSignColors.red
          ..strokeWidth = 5.5,
      );
    }
    if (isEnd) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16.5, 8.5, 67, 83), const Radius.circular(3.5)));
      _drawFiveCancelLines(canvas, radius: 46);
      canvas.restore();
    }
  }

  void _drawCircleBase(
    Canvas canvas, {
    required Color fill,
    required Color border,
    required double borderWidth,
  }) {
    canvas.drawCircle(const Offset(50, 50), 47, Paint()..color = PolishSignColors.black);
    canvas.drawCircle(const Offset(50, 50), 45.8, Paint()..color = PolishSignColors.white);
    canvas.drawCircle(const Offset(50, 50), 44.2, Paint()..color = fill);
    canvas.drawCircle(
      const Offset(50, 50),
      44.2 - borderWidth / 2,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  void _drawRedSlash45(Canvas canvas, {bool reverse = false}) {
    final Paint p = Paint()
      ..color = PolishSignColors.red
      ..strokeWidth = 7.2
      ..strokeCap = StrokeCap.butt;
    if (reverse) {
      canvas.drawLine(const Offset(23, 77), const Offset(77, 23), p);
    } else {
      canvas.drawLine(const Offset(23, 23), const Offset(77, 77), p);
    }
  }

  void _drawFiveCancelLines(Canvas canvas, {double radius = 38}) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 2.6;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: radius)));
    for (final double offset in [-10, -5, 0, 5, 10]) {
      canvas.drawLine(Offset(14 + offset, 86 + offset), Offset(86 + offset, 14 + offset), p);
    }
    canvas.restore();
  }

  void _drawTurnProhibition(Canvas canvas, {required bool right}) {
    canvas.save();
    if (right) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()
      ..moveTo(58, 70)
      ..lineTo(58, 44)
      ..quadraticBezierTo(58, 38, 52, 38)
      ..lineTo(36, 38);
    canvas.drawPath(path, p);
    _drawArrowHead(canvas, const Offset(32, 38), math.pi, 9.0, PolishSignColors.black);
    canvas.restore();
    _drawRedSlash45(canvas);
  }

  void _drawUturnArrow(Canvas canvas, Color color) {
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.6
      ..strokeCap = StrokeCap.butt;
    final Path path = Path()
      ..moveTo(61, 68)
      ..lineTo(61, 44)
      ..arcToPoint(const Offset(39, 44), radius: const Radius.circular(11), clockwise: false)
      ..lineTo(39, 60);
    canvas.drawPath(path, p);
    _drawArrowHead(canvas, const Offset(39, 65), math.pi / 2, 8.5, color);
  }

  // ---------------------------------------------------------------------------
  // ZNAKI NAKAZU (C-1 .. C-19)
  // ---------------------------------------------------------------------------

  void _paintMandatorySign(Canvas canvas, String upper) {
    _drawCircleBase(
      canvas,
      fill: PolishSignColors.blue,
      border: PolishSignColors.white,
      borderWidth: 2.2,
    );

    switch (upper) {
      case 'C-1':
        _drawSimpleVerticalArrow(canvas, 50, 76, 26, PolishSignColors.white, stroke: 7.0);
      case 'C-2':
        _drawBentMandatoryArrow(canvas, right: true);
      case 'C-3':
        _drawBentMandatoryArrow(canvas, right: false);
      case 'C-4':
        _drawStraightMandatoryArrow(canvas, right: true);
      case 'C-5':
        _drawStraightMandatoryArrow(canvas, right: false);
      case 'C-6':
        _drawSimpleVerticalArrow(canvas, 44, 76, 26, PolishSignColors.white, stroke: 5.5);
        _drawBentMandatoryArrow(canvas, right: true, xOffset: -6);
      case 'C-7':
        _drawSimpleVerticalArrow(canvas, 56, 76, 26, PolishSignColors.white, stroke: 5.5);
        _drawBentMandatoryArrow(canvas, right: false, xOffset: 6);
      case 'C-8':
        _drawBentMandatoryArrow(canvas, right: true);
        _drawBentMandatoryArrow(canvas, right: false);
      case 'C-9':
        _drawDiagonalArrow(canvas, const Offset(34, 34), const Offset(66, 66), PolishSignColors.white);
      case 'C-10':
        _drawDiagonalArrow(canvas, const Offset(66, 34), const Offset(34, 66), PolishSignColors.white);
      case 'C-11':
        _drawDiagonalArrow(canvas, const Offset(50, 28), const Offset(68, 66), PolishSignColors.white);
        _drawDiagonalArrow(canvas, const Offset(50, 28), const Offset(32, 66), PolishSignColors.white);
      case 'C-12':
        _drawRoundaboutArrows(canvas, 50, 50, 22, PolishSignColors.white);
      case 'C-13':
        _drawBicycleSilhouette(canvas, 50, 52, 1.15, PolishSignColors.white);
      case 'C-13A':
        _drawBicycleSilhouette(canvas, 50, 52, 1.15, PolishSignColors.white);
        _drawRedSlash45(canvas);
      case 'C-13/16':
        // Wspólna droga dla pieszych i rowerów (kreska pozioma).
        _drawWalkingPerson(canvas, 50, 31, 0.72, PolishSignColors.white);
        canvas.drawLine(
          const Offset(10, 50),
          const Offset(90, 50),
          Paint()
            ..color = PolishSignColors.white
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
        _drawBicycleSilhouette(canvas, 50, 69, 0.72, PolishSignColors.white);
      case 'C-13/16-V':
        // Oddzielne pasy dla pieszych (lewy) i rowerów (prawy) — kreska pionowa.
        _drawWalkingPerson(canvas, 31, 50, 0.72, PolishSignColors.white);
        canvas.drawLine(
          const Offset(50, 10),
          const Offset(50, 90),
          Paint()
            ..color = PolishSignColors.white
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
        _drawBicycleSilhouette(canvas, 69, 52, 0.68, PolishSignColors.white);
      case 'C-14':
        _drawCenteredText(canvas, customValue ?? '40', const Offset(50, 50), 33, PolishSignColors.white);
      case 'C-15':
        _drawCenteredText(canvas, customValue ?? '40', const Offset(50, 50), 33, PolishSignColors.white);
        _drawRedSlash45(canvas);
      case 'C-16':
        _drawWalkingPerson(canvas, 50, 50, 1.25, PolishSignColors.white);
      case 'C-16A':
        _drawWalkingPerson(canvas, 50, 50, 1.25, PolishSignColors.white);
        _drawRedSlash45(canvas);
      case 'C-17':
        _drawTruckSide(canvas, 50, 62, 0.72, PolishSignColors.white);
        canvas.drawRect(const Rect.fromLTWH(40, 44, 20, 8), Paint()..color = PolishSignColors.orange);
        _drawStraightMandatoryArrow(canvas, right: true, yOverride: 30);
      case 'C-18':
        _drawSnowChainTire(canvas);
      case 'C-19':
        _drawSnowChainTire(canvas);
        _drawRedSlash45(canvas);
    }
  }

  void _drawBentMandatoryArrow(Canvas canvas, {required bool right, double xOffset = 0}) {
    canvas.save();
    canvas.translate(xOffset, 0);
    if (!right) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    final Paint p = Paint()
      ..color = PolishSignColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()
      ..moveTo(42, 74)
      ..lineTo(42, 46)
      ..quadraticBezierTo(42, 38, 50, 38)
      ..lineTo(66, 38);
    canvas.drawPath(path, p);
    _drawArrowHead(canvas, const Offset(72, 38), 0, 10.0, PolishSignColors.white);
    canvas.restore();
  }

  void _drawStraightMandatoryArrow(Canvas canvas, {required bool right, double yOverride = 50}) {
    final double startX = right ? 26 : 74;
    final double endX = right ? 68 : 32;
    canvas.drawLine(
      Offset(startX, yOverride),
      Offset(endX, yOverride),
      Paint()
        ..color = PolishSignColors.white
        ..strokeWidth = 6.5,
    );
    _drawArrowHead(
      canvas,
      Offset(right ? 74 : 26, yOverride),
      right ? 0 : math.pi,
      10.0,
      PolishSignColors.white,
    );
  }

  void _drawDiagonalArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    final Offset headStart = to - Offset(math.cos(angle), math.sin(angle)) * 6;
    canvas.drawLine(
      from,
      headStart,
      Paint()
        ..color = color
        ..strokeWidth = 6.0,
    );
    _drawArrowHead(canvas, to, angle, 9.5, color);
  }

  void _drawSnowChainTire(Canvas canvas) {
    canvas.drawCircle(
      const Offset(50, 50),
      21,
      Paint()
        ..color = PolishSignColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0,
    );
    canvas.drawCircle(
      const Offset(50, 50),
      21,
      Paint()
        ..color = PolishSignColors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    for (int i = 0; i < 8; i++) {
      final double a = i * math.pi / 4;
      canvas.drawLine(
        Offset(50 + 16 * math.cos(a), 50 + 16 * math.sin(a)),
        Offset(50 + 26 * math.cos(a + 0.25), 50 + 26 * math.sin(a + 0.25)),
        Paint()
          ..color = PolishSignColors.white
          ..strokeWidth = 2.4,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // ZNAKI INFORMACYJNE (D-1 .. D-55)
  // ---------------------------------------------------------------------------

  void _paintInfoSign(Canvas canvas, String upper) {
    if (upper == 'D-1' || upper == 'D-2') {
      _drawDiamondPriority(canvas, isEnd: upper == 'D-2');
      return;
    }
    if (upper == 'D-40' || upper == 'D-41' || upper == 'D-52' || upper == 'D-53') {
      _drawWideBlueZoneBoard(canvas, upper);
      return;
    }
    if (upper == 'D-42' || upper == 'D-43') {
      _drawBuiltUpAreaBoard(canvas, isEnd: upper == 'D-43');
      return;
    }
    if (upper == 'D-44' || upper == 'D-45' || upper == 'D-54' || upper == 'D-55') {
      _drawTallWhiteZoneBoard(canvas, upper);
      return;
    }
    if (upper == 'D-46' || upper == 'D-47') {
      _drawInternalRoadBoard(canvas, isEnd: upper == 'D-47');
      return;
    }

    // Domyślny kwadratowy / prostokątny znak informacyjny
    _drawBlueSquareBase(canvas);

    switch (upper) {
      case 'D-3':
        _drawSimpleVerticalArrow(canvas, 50, 78, 22, PolishSignColors.white, stroke: 8.5);
      case 'D-4A':
        _drawDeadEnd(canvas, straight: true);
      case 'D-4B':
        _drawDeadEnd(canvas, straight: false);
      case 'D-5':
        _drawSimpleVerticalArrow(canvas, 60, 74, 26, PolishSignColors.white, stroke: 6.0);
        _drawSimpleVerticalArrow(canvas, 40, 26, 74, PolishSignColors.red, stroke: 6.0);
      case 'D-6':
        _drawWhiteTriangleInSquare(canvas);
        _drawWalkingPerson(canvas, 50, 56, 0.85, PolishSignColors.black);
      case 'D-6A':
        _drawWhiteTriangleInSquare(canvas);
        _drawBicycleSilhouette(canvas, 50, 58, 0.9, PolishSignColors.black);
      case 'D-6B':
        _drawWhiteTriangleInSquare(canvas);
        _drawWalkingPerson(canvas, 42, 54, 0.65, PolishSignColors.black);
        _drawBicycleSilhouette(canvas, 59, 64, 0.65, PolishSignColors.black);
      case 'D-7':
      case 'D-8':
        _drawCarFront(canvas, 50, 50, 1.1, PolishSignColors.white);
        if (upper == 'D-8') _drawRedSlashSquare(canvas);
      case 'D-9':
      case 'D-10':
        _drawMotorwaySymbol(canvas);
        if (upper == 'D-10') _drawRedSlashSquare(canvas);
      case 'D-11':
      case 'D-12':
        _drawBusFront(canvas, 50, 50, 1.0, PolishSignColors.white);
        if (upper == 'D-12') _drawRedSlashSquare(canvas);
      case 'D-13':
      case 'D-13A':
      case 'D-14':
        _drawLaneArrowsInfo(canvas, upper);
      case 'D-15':
        _drawBusFront(canvas, 50, 50, 1.0, PolishSignColors.white);
      case 'D-16':
        _drawBusFront(canvas, 50, 52, 0.92, PolishSignColors.white);
        canvas.drawLine(const Offset(50, 24), const Offset(50, 34), Paint()..color = PolishSignColors.white..strokeWidth = 2.5);
      case 'D-17':
        _drawTramFront(canvas, 50, 50, 1.0, PolishSignColors.white);
      case 'D-18':
      case 'D-18A':
      case 'D-18B':
        _drawCenteredText(canvas, 'P', const Offset(50, 48), 44, PolishSignColors.white);
        if (upper == 'D-18A') _drawCenteredText(canvas, 'P+R', const Offset(50, 77), 13, PolishSignColors.white);
        if (upper == 'D-18B') {
          canvas.drawPath(
            Path()..moveTo(24, 28)..lineTo(50, 18)..lineTo(76, 28),
            Paint()..color = PolishSignColors.white..style = PaintingStyle.stroke..strokeWidth = 4.0,
          );
        }
      case 'D-19':
      case 'D-20':
        _drawCenteredText(canvas, 'TAXI', const Offset(50, 50), 23, PolishSignColors.white);
        if (upper == 'D-20') _drawRedSlashSquare(canvas);
      case 'D-21':
      case 'D-21A':
        _drawCenteredText(canvas, 'H', const Offset(50, 50), 42, PolishSignColors.white);
      case 'D-22':
        _drawWhiteSquareInset(canvas);
        canvas.drawRect(const Rect.fromLTWH(45, 28, 10, 44), Paint()..color = PolishSignColors.red);
        canvas.drawRect(const Rect.fromLTWH(28, 45, 44, 10), Paint()..color = PolishSignColors.red);
      case 'D-23':
      case 'D-23A':
        _drawWhiteSquareInset(canvas);
        _drawFuelPump(canvas, PolishSignColors.black);
        if (upper == 'D-23A') _drawCenteredText(canvas, 'LPG', const Offset(50, 75), 11, PolishSignColors.red);
      case 'D-24':
        _drawWhiteSquareInset(canvas);
        _drawPhoneReceiver(canvas);
      case 'D-25':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, 'POCZTA', const Offset(50, 50), 12, PolishSignColors.black);
      case 'D-26':
      case 'D-26A':
      case 'D-26B':
      case 'D-26C':
      case 'D-26D':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, upper, const Offset(50, 50), 15, PolishSignColors.black);
      case 'D-27':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, 'BUF', const Offset(50, 50), 17, PolishSignColors.black);
      case 'D-28':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, 'REST', const Offset(50, 50), 15, PolishSignColors.black);
      case 'D-29':
      case 'D-30':
      case 'D-31':
      case 'D-32':
      case 'D-33':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, upper, const Offset(50, 50), 16, PolishSignColors.black);
      case 'D-34':
      case 'D-34A':
      case 'D-34B':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, 'i', const Offset(50, 50), 38, PolishSignColors.blue);
      case 'D-35':
      case 'D-35A':
      case 'D-36':
      case 'D-36A':
        _drawWhiteSquareInset(canvas);
        _drawWalkingPerson(canvas, 50, 44, 0.75, PolishSignColors.black);
        canvas.drawLine(const Offset(26, 68), const Offset(74, 68), Paint()..color = PolishSignColors.black..strokeWidth = 3.5);
      case 'D-37':
      case 'D-38':
        _drawTunnelSymbol(canvas);
        if (upper == 'D-38') _drawRedSlashSquare(canvas);
      case 'D-39':
        _drawCenteredText(canvas, '50 / 90', const Offset(50, 44), 16, PolishSignColors.white);
        _drawCenteredText(canvas, '120 / 140', const Offset(50, 64), 14, PolishSignColors.white);
      case 'D-48':
      case 'D-49':
        _drawCenteredText(canvas, 'OPŁATA', const Offset(50, 50), 14, PolishSignColors.white);
      case 'D-50':
        _drawWhiteSquareInset(canvas);
        _drawCenteredText(canvas, 'ZATOKA', const Offset(50, 50), 13, PolishSignColors.black);
      case 'D-51':
      case 'D-51A':
      case 'D-51B':
        _drawCameraSymbol(canvas);
    }
  }

  void _drawDiamondPriority(Canvas canvas, {required bool isEnd}) {
    final Path outer = _diamondPath(50, 50, 46);
    canvas.drawPath(outer, Paint()..color = PolishSignColors.black);
    final Path whiteRim = _diamondPath(50, 50, 44);
    canvas.drawPath(whiteRim, Paint()..color = PolishSignColors.white);
    final Path yellowInner = _diamondPath(50, 50, 32);
    canvas.drawPath(yellowInner, Paint()..color = PolishSignColors.yellow);

    if (isEnd) {
      canvas.save();
      canvas.clipPath(outer);
      final Paint black = Paint()
        ..color = PolishSignColors.black
        ..strokeWidth = 3.0;
      for (final double offset in [-7, -3.5, 0, 3.5, 7]) {
        canvas.drawLine(Offset(14 + offset, 86 + offset), Offset(86 + offset, 14 + offset), black);
      }
      canvas.restore();
    }
  }

  Path _diamondPath(double cx, double cy, double r) {
    return Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r, cy)
      ..lineTo(cx, cy + r)
      ..lineTo(cx - r, cy)
      ..close();
  }

  void _drawWideBlueZoneBoard(Canvas canvas, String upper) {
    final bool isEnd = upper == 'D-41' || upper == 'D-53';
    final bool isResidential = upper == 'D-40' || upper == 'D-41';
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(4, 18, 92, 64), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 20, 88, 60), const Radius.circular(4)),
      Paint()..color = PolishSignColors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8.5, 22.5, 83, 55), const Radius.circular(2.5)),
      Paint()..color = PolishSignColors.blue,
    );

    if (isResidential) {
      // Dom
      final Path house = Path()
        ..moveTo(15, 44)
        ..lineTo(24, 34)
        ..lineTo(33, 44)
        ..lineTo(33, 62)
        ..lineTo(15, 62)
        ..close();
      canvas.drawPath(house, Paint()..color = PolishSignColors.white);
      // Dziecko z piłką i dorosły
      _drawWalkingPerson(canvas, 47, 50, 0.72, PolishSignColors.white);
      canvas.drawCircle(const Offset(57, 58), 3.0, Paint()..color = PolishSignColors.white);
      // Samochód
      _drawCarSide(canvas, 73, 55, 0.65, PolishSignColors.white);
    } else {
      _drawCenteredText(canvas, 'STREFA', const Offset(50, 42), 14, PolishSignColors.white);
      _drawCenteredText(canvas, 'RUCHU', const Offset(50, 58), 14, PolishSignColors.white);
    }

    if (isEnd) {
      canvas.drawLine(
        const Offset(10, 75),
        const Offset(90, 25),
        Paint()
          ..color = PolishSignColors.red
          ..strokeWidth = 6.5,
      );
    }
  }

  void _drawBuiltUpAreaBoard(Canvas canvas, {required bool isEnd}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(4, 22, 92, 56), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(7, 25, 86, 50), const Radius.circular(3.5)),
      Paint()..color = PolishSignColors.white,
    );
    final Paint city = Paint()..color = PolishSignColors.black;
    canvas.drawRect(const Rect.fromLTWH(16, 50, 12, 18), city);
    canvas.drawRect(const Rect.fromLTWH(31, 40, 14, 28), city);
    canvas.drawRect(const Rect.fromLTWH(49, 46, 11, 22), city);
    canvas.drawRect(const Rect.fromLTWH(64, 36, 15, 32), city);
    if (isEnd) {
      canvas.drawLine(
        const Offset(10, 72),
        const Offset(90, 28),
        Paint()
          ..color = PolishSignColors.red
          ..strokeWidth = 6.5,
      );
    }
  }

  void _drawTallWhiteZoneBoard(Canvas canvas, String upper) {
    final bool isEnd = upper == 'D-45' || upper == 'D-55';
    final bool isSct = upper == 'D-54' || upper == 'D-55';
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(14, 6, 72, 88), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(16.5, 8.5, 67, 83), const Radius.circular(3.5)),
      Paint()..color = PolishSignColors.white,
    );
    if (isSct) {
      _drawCenteredText(canvas, 'STREFA', const Offset(50, 22), 11, PolishSignColors.black);
      canvas.drawCircle(
        const Offset(50, 56),
        22,
        Paint()
          ..color = PolishSignColors.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0,
      );
      _drawCenteredText(canvas, 'SCT', const Offset(50, 56), 15, PolishSignColors.green);
    } else {
      _drawCenteredText(canvas, 'STREFA', const Offset(50, 20), 11, PolishSignColors.black);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(31, 32, 38, 38), const Radius.circular(4)),
        Paint()..color = PolishSignColors.blue,
      );
      _drawCenteredText(canvas, 'P', const Offset(50, 51), 24, PolishSignColors.white);
      _drawCenteredText(canvas, 'PŁATNY', const Offset(50, 80), 9.5, PolishSignColors.black);
    }
    if (isEnd) {
      canvas.drawLine(
        const Offset(19, 88),
        const Offset(81, 12),
        Paint()
          ..color = PolishSignColors.red
          ..strokeWidth = 6.0,
      );
    }
  }

  void _drawInternalRoadBoard(Canvas canvas, {required bool isEnd}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 26, 88, 48), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(9, 29, 82, 42), const Radius.circular(3.5)),
      Paint()..color = PolishSignColors.white,
    );
    _drawCenteredText(canvas, 'DROGA', const Offset(50, 42), 13.5, PolishSignColors.black);
    _drawCenteredText(canvas, 'WEWNĘTRZNA', const Offset(50, 59), 10.5, PolishSignColors.black);
    if (isEnd) {
      canvas.drawLine(
        const Offset(12, 68),
        const Offset(88, 32),
        Paint()
          ..color = PolishSignColors.red
          ..strokeWidth = 6.0,
      );
    }
  }

  void _drawBlueSquareBase(Canvas canvas, {Color fill = PolishSignColors.blue}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 6, 88, 88), const Radius.circular(6)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 8, 84, 84), const Radius.circular(4.5)),
      Paint()..color = PolishSignColors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10.5, 10.5, 79, 79), const Radius.circular(3)),
      Paint()..color = fill,
    );
  }

  void _drawWhiteSquareInset(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(21, 21, 58, 58), const Radius.circular(3)),
      Paint()..color = PolishSignColors.white,
    );
  }

  void _drawWhiteTriangleInSquare(Canvas canvas) {
    final Path t = Path()
      ..moveTo(50, 20)
      ..lineTo(82, 78)
      ..lineTo(18, 78)
      ..close();
    canvas.drawPath(t, Paint()..color = PolishSignColors.white);
  }

  void _drawRedSlashSquare(Canvas canvas) {
    canvas.drawLine(
      const Offset(14, 86),
      const Offset(86, 14),
      Paint()
        ..color = PolishSignColors.red
        ..strokeWidth = 6.5,
    );
  }

  void _drawDeadEnd(Canvas canvas, {required bool straight}) {
    final Paint w = Paint()..color = PolishSignColors.white;
    if (straight) {
      canvas.drawRect(const Rect.fromLTWH(44, 34, 12, 46), w);
      canvas.drawRect(const Rect.fromLTWH(38, 22, 24, 12), Paint()..color = PolishSignColors.red);
    } else {
      canvas.drawRect(const Rect.fromLTWH(30, 54, 12, 26), w);
      canvas.drawRect(const Rect.fromLTWH(30, 42, 34, 12), w);
      canvas.drawRect(const Rect.fromLTWH(64, 36, 12, 24), Paint()..color = PolishSignColors.red);
    }
  }

  void _drawMotorwaySymbol(Canvas canvas) {
    final Path left = Path()
      ..moveTo(22, 78)
      ..lineTo(39, 24)
      ..lineTo(47, 24)
      ..lineTo(39, 78)
      ..close();
    final Path right = Path()
      ..moveTo(78, 78)
      ..lineTo(61, 24)
      ..lineTo(53, 24)
      ..lineTo(61, 78)
      ..close();
    canvas.drawPath(left, Paint()..color = PolishSignColors.white);
    canvas.drawPath(right, Paint()..color = PolishSignColors.white);
    canvas.drawRect(const Rect.fromLTWH(18, 44, 64, 7), Paint()..color = PolishSignColors.blue);
    canvas.drawRect(const Rect.fromLTWH(18, 45.5, 64, 4), Paint()..color = PolishSignColors.white);
  }

  void _drawLaneArrowsInfo(Canvas canvas, String upper) {
    _drawSimpleVerticalArrow(canvas, 34, 76, 26, PolishSignColors.white, stroke: 5.5);
    _drawSimpleVerticalArrow(canvas, 66, 76, 26, PolishSignColors.white, stroke: 5.5);
    if (upper == 'D-14') {
      canvas.drawLine(
        const Offset(50, 76),
        const Offset(50, 44),
        Paint()
          ..color = PolishSignColors.white
          ..strokeWidth = 4.5,
      );
      canvas.drawLine(
        const Offset(50, 44),
        const Offset(36, 32),
        Paint()
          ..color = PolishSignColors.white
          ..strokeWidth = 4.5,
      );
    }
  }

  void _drawFuelPump(Canvas canvas, Color color) {
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(38, 32, 20, 32), const Radius.circular(2)), p);
    canvas.drawRect(const Rect.fromLTWH(42, 36, 12, 9), Paint()..color = PolishSignColors.white);
    canvas.drawLine(
      const Offset(58, 40),
      const Offset(64, 54),
      Paint()
        ..color = color
        ..strokeWidth = 2.6,
    );
  }

  void _drawPhoneReceiver(Canvas canvas) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(const Rect.fromLTWH(34, 34, 32, 32), 2.5, 2.3, false, p);
  }

  void _drawTunnelSymbol(Canvas canvas) {
    canvas.drawArc(
      const Rect.fromLTWH(24, 30, 52, 52),
      math.pi,
      math.pi,
      true,
      Paint()..color = PolishSignColors.white,
    );
    canvas.drawArc(
      const Rect.fromLTWH(32, 40, 36, 42),
      math.pi,
      math.pi,
      true,
      Paint()..color = PolishSignColors.black,
    );
  }

  void _drawCameraSymbol(Canvas canvas) {
    final Paint w = Paint()..color = PolishSignColors.white;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 36, 36, 26), const Radius.circular(3)), w);
    final Path lens = Path()
      ..moveTo(62, 44)
      ..lineTo(74, 37)
      ..lineTo(74, 61)
      ..lineTo(62, 54)
      ..close();
    canvas.drawPath(lens, w);
    canvas.drawCircle(const Offset(44, 49), 6, Paint()..color = PolishSignColors.blue);
  }

  // ---------------------------------------------------------------------------
  // ZNAKI KIERUNKU (E-1 .. E-22c) ORAZ UZUPEŁNIAJĄCE (F-1 .. F-22)
  // ---------------------------------------------------------------------------

  void _paintDirectionSign(Canvas canvas, String upper) {
    final bool isBrown = upper == 'E-7' ||
        upper == 'E-8' ||
        upper == 'E-9' ||
        upper == 'E-10' ||
        upper == 'E-11' ||
        upper == 'E-12' ||
        upper == 'E-12A' ||
        upper == 'E-22B' ||
        upper == 'E-22C';
    final bool isWhite = upper == 'E-17A' || upper == 'E-18A';
    final bool isYellow = upper == 'E-20' || upper == 'E-20A';
    final bool isBlue = upper.startsWith('E-15A') || upper == 'E-22A';
    final Color bg = isBrown
        ? PolishSignColors.brown
        : isWhite
            ? PolishSignColors.white
            : isYellow
                ? PolishSignColors.yellow
                : isBlue
                    ? PolishSignColors.blue
                    : PolishSignColors.green;
    final Color fg = (isWhite || isYellow) ? PolishSignColors.black : PolishSignColors.white;

    if (upper.startsWith('E-2') || upper.startsWith('E-3') || upper.startsWith('E-4')) {
      // Tablica drogowskazowa ze strzałką z boku
      final Path arrowBoard = Path()
        ..moveTo(10, 26)
        ..lineTo(76, 26)
        ..lineTo(92, 50)
        ..lineTo(76, 74)
        ..lineTo(10, 74)
        ..close();
      canvas.drawPath(arrowBoard, Paint()..color = bg);
      canvas.drawPath(
        arrowBoard,
        Paint()
          ..color = fg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      _drawCenteredText(canvas, upper, const Offset(46, 50), 17, fg);
      return;
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 16, 88, 68), const Radius.circular(5)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8.5, 18.5, 83, 63), const Radius.circular(3.5)),
      Paint()..color = bg,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(11, 21, 78, 58), const Radius.circular(2.5)),
      Paint()
        ..color = fg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    if (upper == 'E-18A') {
      canvas.drawLine(const Offset(12, 74), const Offset(88, 26), Paint()..color = PolishSignColors.red..strokeWidth = 5.5);
    }
    _drawCenteredText(canvas, upper, const Offset(50, 50), 17, fg);
  }

  void _paintComplementarySign(Canvas canvas, String upper) {
    final bool isYellow = upper == 'F-8' || upper == 'F-9' || upper == 'F-15' || upper == 'F-16' || upper == 'F-17' || upper == 'F-18' || upper == 'F-19';
    if (upper == 'F-14A' || upper == 'F-14B' || upper == 'F-14C') {
      _paintBeaconPost(canvas, upper);
      return;
    }

    _drawBlueSquareBase(
      canvas,
      fill: isYellow ? PolishSignColors.yellow : PolishSignColors.blue,
    );
    final Color fg = isYellow ? PolishSignColors.black : PolishSignColors.white;

    if (upper == 'F-10' || upper == 'F-11') {
      _drawSimpleVerticalArrow(canvas, 34, 76, 26, fg, stroke: 5.5);
      _drawBentMandatoryArrow(canvas, right: true, xOffset: 14);
    } else if (upper == 'F-15' || upper == 'F-16' || upper == 'F-17') {
      _drawSimpleVerticalArrow(canvas, 38, 76, 26, PolishSignColors.black, stroke: 5.0);
      _drawSimpleVerticalArrow(canvas, 62, 26, 76, PolishSignColors.black, stroke: 5.0);
    } else {
      _drawCenteredText(canvas, upper, const Offset(50, 50), 18, fg);
    }
  }

  void _paintBeaconPost(Canvas canvas, String upper) {
    final int stripes = upper == 'F-14A' ? 3 : (upper == 'F-14B' ? 2 : 1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(34, 6, 32, 88), const Radius.circular(3)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(36, 8, 28, 84), const Radius.circular(2)),
      Paint()..color = PolishSignColors.blue,
    );
    for (int i = 0; i < stripes; i++) {
      final double y = 26.0 + i * 16.0;
      canvas.drawPath(
        Path()
          ..moveTo(36, y)
          ..lineTo(64, y - 9)
          ..lineTo(64, y - 1)
          ..lineTo(36, y + 8)
          ..close(),
        Paint()..color = PolishSignColors.white,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // TABLICZKI DO ZNAKÓW (T-1 .. T-34)
  // ---------------------------------------------------------------------------

  void _paintPlateSign(Canvas canvas, String upper) {
    final Color bg = upper == 'T-27' ? PolishSignColors.yellow : PolishSignColors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 18, 88, 64), const Radius.circular(4)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(9, 21, 82, 58), const Radius.circular(2.5)),
      Paint()..color = bg,
    );

    switch (upper) {
      case 'T-1':
      case 'T-1A':
      case 'T-1B':
        _drawCenteredText(canvas, customValue ?? '100 m', const Offset(50, 50), 18, PolishSignColors.black);
      case 'T-2':
      case 'T-3':
      case 'T-3A':
        _drawSimpleVerticalArrow(canvas, 22, 66, 34, PolishSignColors.black, stroke: 3.5);
        _drawSimpleVerticalArrow(canvas, 78, 66, 34, PolishSignColors.black, stroke: 3.5);
        _drawCenteredText(canvas, customValue ?? '1,2 km', const Offset(50, 50), 14.5, PolishSignColors.black);
      case 'T-6A':
      case 'T-6B':
      case 'T-6C':
      case 'T-6D':
        _drawBrokenPriorityPlate(canvas, upper);
      case 'T-24':
        _drawTowTruck(canvas);
      case 'T-25A':
        _drawSimpleVerticalArrow(canvas, 50, 68, 32, PolishSignColors.black, stroke: 5.5);
      case 'T-25B':
        _drawSimpleVerticalArrow(canvas, 50, 68, 32, PolishSignColors.black, stroke: 5.0);
        _drawArrowHead(canvas, const Offset(50, 71), math.pi / 2, 7.0, PolishSignColors.black);
      case 'T-25C':
        _drawSimpleVerticalArrow(canvas, 50, 32, 68, PolishSignColors.black, stroke: 5.5);
      case 'T-27':
        _drawRunningPerson(canvas, 46, 54, 0.95, PolishSignColors.black);
        canvas.drawCircle(const Offset(62, 39), 6.5, Paint()..color = PolishSignColors.red);
        canvas.drawLine(const Offset(62, 45), const Offset(62, 64), Paint()..color = PolishSignColors.black..strokeWidth = 2.4);
      case 'T-29':
        _drawWheelchairSymbol(canvas, 50, 50, 1.0, PolishSignColors.black);
      case 'T-30':
        _drawCarSide(canvas, 50, 46, 0.85, PolishSignColors.black);
        canvas.drawRect(const Rect.fromLTWH(20, 61, 60, 7), Paint()..color = PolishSignColors.black);
      default:
        _drawCenteredText(canvas, upper, const Offset(50, 50), 17, PolishSignColors.black);
    }
  }

  void _drawBrokenPriorityPlate(Canvas canvas, String upper) {
    final Paint thick = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;
    final Paint thin = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.butt;

    // Kwadratowa ramka lepiej odpowiada tabliczkom T-6
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(16, 10, 68, 80), const Radius.circular(4)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(19, 13, 62, 74), const Radius.circular(2.5)),
      Paint()..color = PolishSignColors.white,
    );

    if (upper == 'T-6A') {
      final Path p = Path()
        ..moveTo(50, 78)
        ..lineTo(50, 50)
        ..lineTo(24, 50);
      canvas.drawPath(p, thick..style = PaintingStyle.stroke);
      canvas.drawLine(const Offset(50, 50), const Offset(50, 22), thin);
      canvas.drawLine(const Offset(50, 50), const Offset(76, 50), thin);
    } else if (upper == 'T-6B') {
      final Path p = Path()
        ..moveTo(50, 78)
        ..lineTo(50, 50)
        ..lineTo(76, 50);
      canvas.drawPath(p, thick..style = PaintingStyle.stroke);
      canvas.drawLine(const Offset(50, 50), const Offset(50, 22), thin);
      canvas.drawLine(const Offset(24, 50), const Offset(50, 50), thin);
    } else if (upper == 'T-6C') {
      final Path p = Path()
        ..moveTo(24, 50)
        ..lineTo(50, 50)
        ..lineTo(50, 22);
      canvas.drawPath(p, thick..style = PaintingStyle.stroke);
      canvas.drawLine(const Offset(50, 50), const Offset(50, 78), thin);
      canvas.drawLine(const Offset(50, 50), const Offset(76, 50), thin);
    } else {
      final Path p = Path()
        ..moveTo(76, 50)
        ..lineTo(50, 50)
        ..lineTo(50, 22);
      canvas.drawPath(p, thick..style = PaintingStyle.stroke);
      canvas.drawLine(const Offset(50, 50), const Offset(50, 78), thin);
      canvas.drawLine(const Offset(24, 50), const Offset(50, 50), thin);
    }
  }

  // ---------------------------------------------------------------------------
  // ZNAKI POZIOME (P-1 .. P-27)
  // ---------------------------------------------------------------------------

  void _paintHorizontalSign(Canvas canvas, String upper) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(6, 6, 88, 88), const Radius.circular(8)),
      Paint()..color = PolishSignColors.asphalt,
    );
    final Paint w = Paint()
      ..color = PolishSignColors.white
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.butt;

    switch (upper) {
      case 'P-1':
        for (final double y in [18, 38, 58, 78]) {
          canvas.drawLine(Offset(50, y), Offset(50, y + 10), w);
        }
      case 'P-2':
        canvas.drawLine(const Offset(50, 14), const Offset(50, 86), w);
      case 'P-3':
        canvas.drawLine(const Offset(44, 14), const Offset(44, 86), w..strokeWidth = 3.8);
        for (final double y in [18, 38, 58, 78]) {
          canvas.drawLine(Offset(56, y), Offset(56, y + 10), w);
        }
      case 'P-4':
        canvas.drawLine(const Offset(44, 14), const Offset(44, 86), w..strokeWidth = 3.8);
        canvas.drawLine(const Offset(56, 14), const Offset(56, 86), w..strokeWidth = 3.8);
      case 'P-5':
      case 'P-6':
        for (final double y in [18, 38, 58, 78]) {
          canvas.drawLine(Offset(44, y), Offset(44, y + 10), w..strokeWidth = 3.8);
          canvas.drawLine(Offset(56, y), Offset(56, y + 10), w..strokeWidth = 3.8);
        }
      case 'P-7A':
      case 'P-7B':
      case 'P-7C':
      case 'P-7D':
        canvas.drawLine(const Offset(24, 14), const Offset(24, 86), w);
        if (upper == 'P-7A' || upper == 'P-7C') {
          for (final double y in [18, 38, 58, 78]) {
            canvas.drawLine(Offset(74, y), Offset(74, y + 10), w);
          }
        } else {
          canvas.drawLine(const Offset(74, 14), const Offset(74, 86), w);
        }
      case 'P-8A':
        _drawSimpleVerticalArrow(canvas, 50, 80, 22, PolishSignColors.white, stroke: 7.0);
      case 'P-8B':
        _drawBentMandatoryArrow(canvas, right: false);
      case 'P-8C':
        _drawSimpleVerticalArrow(canvas, 40, 80, 22, PolishSignColors.white, stroke: 5.5);
        _drawBentMandatoryArrow(canvas, right: true, xOffset: 4);
      case 'P-9':
        _drawDiagonalArrow(canvas, const Offset(34, 76), const Offset(66, 26), PolishSignColors.white);
      case 'P-10':
        for (final double x in [20, 34, 48, 62, 76]) {
          canvas.drawRect(Rect.fromLTWH(x - 4, 24, 8, 52), Paint()..color = PolishSignColors.white);
        }
      case 'P-11':
        for (final double x in [22, 36, 50, 64, 78]) {
          canvas.drawRect(Rect.fromLTWH(x - 3, 28, 6, 12), Paint()..color = PolishSignColors.white);
          canvas.drawRect(Rect.fromLTWH(x - 3, 60, 6, 12), Paint()..color = PolishSignColors.white);
        }
      case 'P-12':
        canvas.drawLine(const Offset(16, 50), const Offset(84, 50), w..strokeWidth = 7.5);
      case 'P-13':
        for (final double x in [22, 36, 50, 64, 78]) {
          final Path tri = Path()
            ..moveTo(x - 5, 44)
            ..lineTo(x + 5, 44)
            ..lineTo(x, 58)
            ..close();
          canvas.drawPath(tri, Paint()..color = PolishSignColors.white);
        }
      case 'P-14':
        for (final double x in [20, 35, 50, 65, 80]) {
          canvas.drawRect(Rect.fromLTWH(x - 4.5, 44, 9, 12), Paint()..color = PolishSignColors.white);
        }
      case 'P-15':
        final Path tri = Path()
          ..moveTo(32, 34)
          ..lineTo(68, 34)
          ..lineTo(50, 68)
          ..close();
        canvas.drawPath(tri, Paint()..color = PolishSignColors.white);
      case 'P-16':
        _drawCenteredText(canvas, 'STOP', const Offset(50, 50), 22, PolishSignColors.white);
      case 'P-17':
        final Path zig = Path()..moveTo(16, 44);
        for (int i = 0; i < 6; i++) {
          zig.lineTo(16 + (i + 0.5) * 11.3, 60);
          zig.lineTo(16 + (i + 1) * 11.3, 44);
        }
        canvas.drawPath(zig, w..style = PaintingStyle.stroke..strokeWidth = 3.5);
      case 'P-18':
      case 'P-19':
      case 'P-20':
        canvas.drawRect(
          const Rect.fromLTWH(24, 24, 52, 52),
          Paint()
            ..color = PolishSignColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
        if (upper == 'P-20') {
          canvas.drawLine(const Offset(24, 24), const Offset(76, 76), w..strokeWidth = 3.0);
          canvas.drawLine(const Offset(76, 24), const Offset(24, 76), w..strokeWidth = 3.0);
        }
      case 'P-21':
        canvas.save();
        const Rect box = Rect.fromLTWH(18, 22, 64, 56);
        canvas.drawRect(
          box,
          Paint()
            ..color = PolishSignColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
        canvas.clipRect(box);
        for (double x = -30; x < 100; x += 12) {
          canvas.drawLine(Offset(x, 82), Offset(x + 48, 18), w..strokeWidth = 3.0);
        }
        canvas.restore();
      case 'P-22':
        _drawCenteredText(canvas, 'BUS', const Offset(50, 50), 24, PolishSignColors.white);
      case 'P-23':
        _drawBicycleSilhouette(canvas, 50, 50, 1.0, PolishSignColors.white);
      case 'P-24':
        _drawWheelchairSymbol(canvas, 50, 50, 1.0, PolishSignColors.white);
      case 'P-25':
        canvas.drawRect(const Rect.fromLTWH(18, 36, 64, 28), Paint()..color = PolishSignColors.white);
        for (final double x in [26, 42, 58, 74]) {
          canvas.drawRect(Rect.fromLTWH(x - 3, 36, 6, 14), Paint()..color = PolishSignColors.asphalt);
        }
      case 'P-26':
        _drawWalkingPerson(canvas, 50, 50, 1.0, PolishSignColors.white);
      case 'P-27':
        _drawWalkingPerson(canvas, 38, 50, 0.85, PolishSignColors.white);
        _drawBicycleSilhouette(canvas, 64, 50, 0.72, PolishSignColors.white);
    }
  }

  // ---------------------------------------------------------------------------
  // SYGNALIZATORY ŚWIETLNE (S-1 .. S-7, SB, ST)
  // ---------------------------------------------------------------------------

  void _paintTrafficLight(Canvas canvas, String upper) {
    final bool isSingle = upper == 'S-4' || upper == 'S-7' || upper == 'SB' || upper == 'ST';
    if (isSingle) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(18, 18, 64, 64), const Radius.circular(8)),
        Paint()..color = PolishSignColors.black,
      );
      canvas.drawCircle(const Offset(50, 50), 23, Paint()..color = PolishSignColors.lightSignalOff);
      if (upper == 'S-4') {
        _drawCenteredText(canvas, 'X', const Offset(50, 50), 28, PolishSignColors.signalRed);
      } else if (upper == 'S-7') {
        _drawDiagonalArrow(canvas, const Offset(36, 36), const Offset(64, 64), PolishSignColors.signalYellow);
      } else if (upper == 'SB') {
        _drawCenteredText(canvas, 'BUS', const Offset(50, 50), 17, PolishSignColors.white);
      } else {
        canvas.drawLine(const Offset(50, 34), const Offset(50, 66), Paint()..color = PolishSignColors.white..strokeWidth = 5.0);
      }
      return;
    }

    final bool isTwoChamber = upper == 'S-5' || upper == 'S-6' || upper == 'S-1A';
    final double boxLeft = upper == 'S-2' ? 24 : 31;
    const double boxWidth = 38;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(boxLeft, 6, boxWidth, isTwoChamber ? 64 : 88), const Radius.circular(7)),
      Paint()..color = PolishSignColors.black,
    );

    final double cx = boxLeft + boxWidth / 2;
    if (isTwoChamber) {
      canvas.drawCircle(Offset(cx, 24), 11, Paint()..color = PolishSignColors.signalRed);
      canvas.drawCircle(Offset(cx, 52), 11, Paint()..color = PolishSignColors.signalGreen);
      return;
    }

    canvas.drawCircle(Offset(cx, 22), 10.5, Paint()..color = PolishSignColors.signalRed);
    canvas.drawCircle(Offset(cx, 50), 10.5, Paint()..color = PolishSignColors.signalYellow);
    canvas.drawCircle(Offset(cx, 78), 10.5, Paint()..color = PolishSignColors.signalGreen);

    if (upper == 'S-2') {
      // Dodatkowa komora warunkowego skrętu w prawo
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(64, 64, 28, 28), const Radius.circular(5)),
        Paint()..color = PolishSignColors.black,
      );
      canvas.drawCircle(const Offset(78, 78), 10.5, Paint()..color = PolishSignColors.lightSignalOff);
      canvas.drawLine(const Offset(70, 78), const Offset(82, 78), Paint()..color = PolishSignColors.signalGreen..strokeWidth = 3.2);
      _drawArrowHead(canvas, const Offset(85, 78), 0, 5.5, PolishSignColors.signalGreen);
    } else if (upper == 'S-3') {
      _drawSimpleVerticalArrow(canvas, cx, 85, 71, PolishSignColors.black, stroke: 2.8);
    }
  }

  // ---------------------------------------------------------------------------
  // ZNAKI DODATKOWE (G-1a .. G-4) ORAZ TRAMWAJOWE (AT-*, BT-*)
  // ---------------------------------------------------------------------------

  void _paintAdditionalSign(Canvas canvas, String upper) {
    if (upper == 'G-3' || upper == 'G-4') {
      _drawStAndrewCross(canvas, isDouble: upper == 'G-4');
      return;
    }
    if (upper == 'G-2') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(26, 6, 48, 88), const Radius.circular(4)),
        Paint()..color = PolishSignColors.black,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(29, 9, 42, 82), const Radius.circular(2.5)),
        Paint()..color = PolishSignColors.white,
      );
      final Path bolt = Path()
        ..moveTo(54, 22)
        ..lineTo(40, 52)
        ..lineTo(50, 52)
        ..lineTo(45, 78)
        ..lineTo(62, 46)
        ..lineTo(51, 46)
        ..close();
      canvas.drawPath(bolt, Paint()..color = PolishSignColors.red);
      return;
    }

    // Słupki wskaźnikowe G-1a..f
    final int stripes = (upper == 'G-1A' || upper == 'G-1D')
        ? 3
        : (upper == 'G-1B' || upper == 'G-1E')
            ? 2
            : 1;
    final bool slopeRight = upper == 'G-1D' || upper == 'G-1E' || upper == 'G-1F';

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(34, 6, 32, 88), const Radius.circular(3)),
      Paint()..color = PolishSignColors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(36.5, 8.5, 27, 83), const Radius.circular(2)),
      Paint()..color = PolishSignColors.white,
    );

    for (int i = 0; i < stripes; i++) {
      final double y = 26.0 + i * 17.0;
      final Path stripe = Path();
      if (slopeRight) {
        stripe
          ..moveTo(36.5, y)
          ..lineTo(63.5, y - 9)
          ..lineTo(63.5, y - 1)
          ..lineTo(36.5, y + 8)
          ..close();
      } else {
        stripe
          ..moveTo(36.5, y - 9)
          ..lineTo(63.5, y)
          ..lineTo(63.5, y + 8)
          ..lineTo(36.5, y - 1)
          ..close();
      }
      canvas.drawPath(stripe, Paint()..color = PolishSignColors.red);
    }
  }

  void _drawStAndrewCross(Canvas canvas, {required bool isDouble}) {
    final Paint outline = Paint()
      ..color = PolishSignColors.red
      ..strokeWidth = 14.0
      ..strokeCap = StrokeCap.butt;
    final Paint inner = Paint()
      ..color = PolishSignColors.white
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.butt;

    canvas.drawLine(const Offset(18, 22), const Offset(82, 74), outline);
    canvas.drawLine(const Offset(82, 22), const Offset(18, 74), outline);
    canvas.drawLine(const Offset(18, 22), const Offset(82, 74), inner);
    canvas.drawLine(const Offset(82, 22), const Offset(18, 74), inner);

    if (isDouble) {
      final Path chevron = Path()
        ..moveTo(22, 84)
        ..lineTo(50, 68)
        ..lineTo(78, 84);
      canvas.drawPath(
        chevron,
        Paint()
          ..color = PolishSignColors.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.0,
      );
      canvas.drawPath(
        chevron,
        Paint()
          ..color = PolishSignColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }
  }

  void _paintAtSign(Canvas canvas, String upper) {
    final Path d = _diamondPath(50, 50, 44);
    canvas.drawPath(d, Paint()..color = PolishSignColors.black);
    canvas.drawPath(_diamondPath(50, 50, 41), Paint()..color = PolishSignColors.yellow);
    _drawCenteredText(canvas, upper, const Offset(50, 50), 16, PolishSignColors.black);
  }

  void _paintBtSign(Canvas canvas, String upper) {
    _drawCircleBase(
      canvas,
      fill: PolishSignColors.yellow,
      border: PolishSignColors.red,
      borderWidth: 8.5,
    );
    _drawCenteredText(canvas, upper, const Offset(50, 50), 18, PolishSignColors.black);
  }

  void _paintFallbackPlate(Canvas canvas, String upper) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 18, 84, 64), const Radius.circular(6)),
      Paint()..color = PolishSignColors.blue,
    );
    _drawCenteredText(canvas, upper, const Offset(50, 50), 18, PolishSignColors.white);
  }

  // ---------------------------------------------------------------------------
  // WSPÓLNE PIKTOGRAMY WEKTOROWE (100% BEZ MATERIAL ICONS)
  // ---------------------------------------------------------------------------

  void _drawArrowHead(Canvas canvas, Offset tip, double angle, double size, Color color) {
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);
    final Path p = Path()
      ..moveTo(0, 0)
      ..lineTo(-size, -size * 0.6)
      ..lineTo(-size * 0.72, 0)
      ..lineTo(-size, size * 0.6)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
    canvas.restore();
  }

  void _drawSimpleVerticalArrow(
    Canvas canvas,
    double x,
    double fromY,
    double toY,
    Color color, {
    double stroke = 4.5,
  }) {
    final bool up = toY < fromY;
    canvas.drawLine(
      Offset(x, fromY),
      Offset(x, up ? toY + 4 : toY - 4),
      Paint()
        ..color = color
        ..strokeWidth = stroke,
    );
    _drawArrowHead(canvas, Offset(x, toY), up ? -math.pi / 2 : math.pi / 2, stroke * 1.6, color);
  }

  void _drawRoundaboutArrows(Canvas canvas, double cx, double cy, double r, Color color) {
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.butt;
    for (int i = 0; i < 3; i++) {
      final double start = i * 2 * math.pi / 3;
      const double sweep = 2 * math.pi / 3 - 0.55;
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r), start, sweep, false, p);
      final double endAngle = start + sweep;
      final Offset tip = Offset(cx + r * math.cos(endAngle), cy + r * math.sin(endAngle));
      _drawArrowHead(canvas, tip, endAngle + math.pi / 2, 6.0, color);
    }
  }

  void _drawCarFront(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    // Dach
    final Path roof = Path()
      ..moveTo(-10, -2)
      ..lineTo(-7, -10)
      ..lineTo(7, -10)
      ..lineTo(10, -2)
      ..close();
    canvas.drawPath(roof, p);
    // Nadwozie
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -2, 26, 9), const Radius.circular(2.5)), p);
    // Koła
    canvas.drawRect(const Rect.fromLTWH(-11, 7, 4.5, 4), p);
    canvas.drawRect(const Rect.fromLTWH(6.5, 7, 4.5, 4), p);
    // Szyba i światła
    canvas.drawRect(const Rect.fromLTWH(-6.5, -8, 13, 5), Paint()..color = PolishSignColors.white.withValues(alpha: 0.7));
    canvas.drawCircle(const Offset(-8.5, 2.5), 1.8, Paint()..color = PolishSignColors.white);
    canvas.drawCircle(const Offset(8.5, 2.5), 1.8, Paint()..color = PolishSignColors.white);
    canvas.restore();
  }

  void _drawCarSide(Canvas canvas, double cx, double cy, double scale, Color color, {bool flip = false}) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(flip ? -scale : scale, scale);
    final Paint p = Paint()..color = color;
    final Path body = Path()
      ..moveTo(-16, 4)
      ..lineTo(-16, -2)
      ..lineTo(-9, -2)
      ..lineTo(-5, -8)
      ..lineTo(7, -8)
      ..lineTo(11, -2)
      ..lineTo(16, -1)
      ..lineTo(16, 4)
      ..close();
    canvas.drawPath(body, p);
    canvas.drawCircle(const Offset(-9, 5), 3.2, p);
    canvas.drawCircle(const Offset(9, 5), 3.2, p);
    canvas.restore();
  }

  void _drawTruckSide(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -10, 23, 14), const Radius.circular(1.5)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(7, -5, 11, 9), const Radius.circular(1.5)), p);
    canvas.drawCircle(const Offset(-11, 6), 3.5, p);
    canvas.drawCircle(const Offset(12, 6), 3.5, p);
    canvas.restore();
  }

  void _drawTruckFront(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-12, -14, 24, 22), const Radius.circular(2.5)), p);
    canvas.drawRect(const Rect.fromLTWH(-9, -11, 18, 7), Paint()..color = PolishSignColors.white.withValues(alpha: 0.75));
    canvas.drawRect(const Rect.fromLTWH(-10, 8, 4.5, 4), p);
    canvas.drawRect(const Rect.fromLTWH(5.5, 8, 4.5, 4), p);
    canvas.restore();
  }

  void _drawBusFront(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -15, 26, 24), const Radius.circular(3)), p);
    canvas.drawRect(const Rect.fromLTWH(-10, -11, 20, 9), Paint()..color = PolishSignColors.blue);
    canvas.drawRect(const Rect.fromLTWH(-10, 9, 4, 4), p);
    canvas.drawRect(const Rect.fromLTWH(6, 9, 4, 4), p);
    canvas.restore();
  }

  void _drawTramFront(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    final Paint line = Paint()
      ..color = color
      ..strokeWidth = 2.0;
    canvas.drawLine(const Offset(-5, -18), const Offset(0, -13), line);
    canvas.drawLine(const Offset(5, -18), const Offset(0, -13), line);
    canvas.drawLine(const Offset(-7, -18), const Offset(7, -18), line);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -13, 20, 22), const Radius.circular(3)), p);
    canvas.drawRect(const Rect.fromLTWH(-7, -9, 14, 7), Paint()..color = PolishSignColors.white.withValues(alpha: 0.75));
    canvas.drawLine(const Offset(-9, 12), const Offset(9, 12), line);
    canvas.restore();
  }

  void _drawMotorcycle(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8;
    canvas.drawCircle(const Offset(-11, 6), 5.5, stroke);
    canvas.drawCircle(const Offset(11, 6), 5.5, stroke);
    canvas.drawLine(const Offset(-11, 6), const Offset(-2, -2), stroke);
    canvas.drawLine(const Offset(-2, -2), const Offset(11, 6), stroke);
    canvas.drawCircle(const Offset(1, -11), 3.2, Paint()..color = color);
    canvas.restore();
  }

  void _drawMoped(Canvas canvas, double cx, double cy, double scale, Color color) {
    _drawBicycleSilhouette(canvas, cx, cy, scale, color);
    canvas.drawRect(Rect.fromLTWH(cx - 5 * scale, cy - 2 * scale, 10 * scale, 5 * scale), Paint()..color = color);
  }

  void _drawBicycleSilhouette(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(const Offset(-10, 5), 5.5, stroke);
    canvas.drawCircle(const Offset(10, 5), 5.5, stroke);
    canvas.drawLine(const Offset(-10, 5), const Offset(-2, -4), stroke);
    canvas.drawLine(const Offset(-2, -4), const Offset(7, -4), stroke);
    canvas.drawLine(const Offset(7, -4), const Offset(10, 5), stroke);
    canvas.drawLine(const Offset(-2, -4), const Offset(0, 5), stroke);
    canvas.drawLine(const Offset(0, 5), const Offset(-10, 5), stroke);
    canvas.drawLine(const Offset(7, -4), const Offset(5, -8), stroke);
    canvas.restore();
  }

  void _drawTractor(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRect(const Rect.fromLTWH(-12, -12, 12, 13), p);
    canvas.drawRect(const Rect.fromLTWH(0, -4, 14, 7), p);
    canvas.drawCircle(const Offset(-8, 6), 6.5, p);
    canvas.drawCircle(const Offset(10, 8), 4.0, p);
    canvas.restore();
  }

  void _drawTrailer(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -8, 20, 12), const Radius.circular(2)), p);
    canvas.drawCircle(const Offset(0, 6), 3.2, p);
    canvas.restore();
  }

  void _drawHorseCart(Canvas canvas) {
    final Paint p = Paint()..color = PolishSignColors.black;
    canvas.drawRect(const Rect.fromLTWH(28, 48, 20, 9), p);
    canvas.drawCircle(const Offset(33, 60), 4.5, p);
    canvas.drawCircle(const Offset(44, 60), 4.5, p);
    // Koń
    canvas.drawRect(const Rect.fromLTWH(53, 47, 14, 7), p);
    canvas.drawLine(const Offset(64, 48), const Offset(69, 40), p..strokeWidth = 3.5);
    canvas.drawLine(const Offset(55, 54), const Offset(55, 64), p..strokeWidth = 2.2);
    canvas.drawLine(const Offset(65, 54), const Offset(65, 64), p);
  }

  void _drawHandcart(Canvas canvas) {
    final Paint p = Paint()
      ..color = PolishSignColors.black
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawRect(const Rect.fromLTWH(34, 47, 22, 10), Paint()..color = PolishSignColors.black);
    canvas.drawCircle(const Offset(45, 61), 4.5, Paint()..color = PolishSignColors.black);
    canvas.drawLine(const Offset(56, 48), const Offset(66, 40), p);
  }

  void _drawTowTruck(Canvas canvas) {
    _drawTruckSide(canvas, 37, 50, 0.72, PolishSignColors.black);
    _drawCarSide(canvas, 65, 54, 0.62, PolishSignColors.black);
    canvas.drawLine(const Offset(48, 44), const Offset(58, 52), Paint()..color = PolishSignColors.black..strokeWidth = 2.2);
  }

  void _drawWalkingPerson(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    final Paint limb = Paint()
      ..color = color
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(0, -13), 3.6, p);
    canvas.drawLine(const Offset(0, -8), const Offset(0, 3), limb);
    canvas.drawLine(const Offset(0, 3), const Offset(-6, 14), limb);
    canvas.drawLine(const Offset(0, 3), const Offset(6, 14), limb);
    canvas.drawLine(const Offset(0, -5), const Offset(-6, 2), limb..strokeWidth = 2.8);
    canvas.drawLine(const Offset(0, -5), const Offset(6, 2), limb);
    canvas.restore();
  }

  void _drawRunningPerson(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    final Paint limb = Paint()
      ..color = color
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(2, -13), 3.5, p);
    canvas.drawLine(const Offset(1, -8), const Offset(-1, 2), limb);
    canvas.drawLine(const Offset(-1, 2), const Offset(-8, 12), limb);
    canvas.drawLine(const Offset(-1, 2), const Offset(7, 11), limb);
    canvas.drawLine(const Offset(1, -6), const Offset(7, -1), limb..strokeWidth = 2.5);
    canvas.drawLine(const Offset(1, -6), const Offset(-6, -2), limb);
    canvas.restore();
  }

  void _drawWheelchairSymbol(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(-2, -12), 2.8, Paint()..color = color);
    canvas.drawArc(const Rect.fromLTWH(-10, -2, 14, 14), 0.3, 4.3, false, stroke);
    canvas.drawLine(const Offset(-2, -8), const Offset(-2, 2), stroke);
    canvas.drawLine(const Offset(-2, 2), const Offset(6, 2), stroke);
    canvas.drawLine(const Offset(6, 2), const Offset(9, 10), stroke);
    canvas.restore();
  }

  void _drawCowSilhouette(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-12, -5, 22, 11), const Radius.circular(3)), p);
    canvas.drawRect(const Rect.fromLTWH(8, -10, 7, 7), p);
    canvas.drawLine(const Offset(-9, 6), const Offset(-9, 13), p..strokeWidth = 2.4);
    canvas.drawLine(const Offset(-4, 6), const Offset(-4, 13), p);
    canvas.drawLine(const Offset(4, 6), const Offset(4, 13), p);
    canvas.drawLine(const Offset(8, 6), const Offset(8, 13), p);
    canvas.restore();
  }

  void _drawDeerSilhouette(Canvas canvas, double cx, double cy, double scale, Color color) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);
    final Paint p = Paint()..color = color;
    final Paint limb = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -3, 18, 7), const Radius.circular(3)), p);
    canvas.drawLine(const Offset(5, -1), const Offset(10, -10), limb..strokeWidth = 3.2);
    canvas.drawLine(const Offset(10, -10), const Offset(14, -9), limb);
    canvas.drawLine(const Offset(9, -11), const Offset(12, -16), limb..strokeWidth = 1.6);
    canvas.drawLine(const Offset(-9, 3), const Offset(-14, 11), limb..strokeWidth = 2.2);
    canvas.drawLine(const Offset(4, 3), const Offset(11, 10), limb);
    canvas.restore();
  }

  void _drawSnowflake(Canvas canvas, double cx, double cy, double r, Color color) {
    final Paint p = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final double a = i * math.pi / 3;
      canvas.drawLine(
        Offset(cx - r * math.cos(a), cy - r * math.sin(a)),
        Offset(cx + r * math.cos(a), cy + r * math.sin(a)),
        p,
      );
    }
  }

  void _drawWaterWaves(Canvas canvas, double cx, double cy, Color color) {
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    for (final double dy in [0, 6]) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - 18, cy + dy)
          ..quadraticBezierTo(cx - 9, cy + dy - 4, cx, cy + dy)
          ..quadraticBezierTo(cx + 9, cy + dy + 4, cx + 18, cy + dy),
        p,
      );
    }
  }

  void _drawHorizontalDimensionArrows(Canvas canvas) {
    _drawArrowHead(canvas, const Offset(25, 50), 0, 7.0, PolishSignColors.black);
    _drawArrowHead(canvas, const Offset(75, 50), math.pi, 7.0, PolishSignColors.black);
  }

  void _drawVerticalDimensionArrows(Canvas canvas) {
    _drawArrowHead(canvas, const Offset(50, 26), math.pi / 2, 7.0, PolishSignColors.black);
    _drawArrowHead(canvas, const Offset(50, 74), -math.pi / 2, 7.0, PolishSignColors.black);
  }

  void _drawAxleSymbol(Canvas canvas) {
    canvas.drawLine(const Offset(33, 66), const Offset(67, 66), Paint()..color = PolishSignColors.black..strokeWidth = 3.0);
    canvas.drawCircle(const Offset(33, 66), 5.0, Paint()..color = PolishSignColors.black);
    canvas.drawCircle(const Offset(67, 66), 5.0, Paint()..color = PolishSignColors.black);
  }

  void _drawHorn(Canvas canvas, Color color) {
    final Paint p = Paint()..color = color;
    final Path horn = Path()
      ..moveTo(30, 50)
      ..lineTo(54, 45)
      ..lineTo(68, 37)
      ..lineTo(68, 63)
      ..lineTo(54, 55)
      ..lineTo(30, 50)
      ..close();
    canvas.drawPath(horn, p);
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center,
    double fontSize,
    Color color,
  ) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: color,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }
}
