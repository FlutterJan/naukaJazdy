import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/features/knowledge/models/intersection_lesson_model.dart';

/// Interaktywny diagram Canvas ilustrujący sytuację drogową na skrzyżowaniu
/// lub rondzie wraz ze znakami, sygnalizacją, policjantem oraz wybraną przez
/// użytkownika kolejnością przejazdu (`1 -> 2 -> 3`).
class IntersectionDiagramCanvas extends StatelessWidget {
  final IntersectionLessonCard lesson;
  final List<String> selectedOrder;
  final ValueChanged<String>? onVehicleTap;

  const IntersectionDiagramCanvas({
    super.key,
    required this.lesson,
    required this.selectedOrder,
    this.onVehicleTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AspectRatio(
      aspectRatio: 1.08,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                CustomPaint(
                  size: size,
                  painter: _IntersectionPainter(
                    lesson: lesson,
                    selectedOrder: selectedOrder,
                    isDark: isDark,
                    borderColor: colors.border,
                  ),
                ),
                // Niewidoczne, precyzyjnie spozycjonowane pola dotyku nad każdym pojazdem na schemacie.
                for (final vehicle in lesson.vehicles)
                  _buildVehicleHitTarget(size, vehicle),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildVehicleHitTarget(Size size, IntersectionVehicleSpec vehicle) {
    final Offset normPos = _IntersectionGeometry.vehiclePosition(vehicle);
    const double tapBox = 64.0;
    return Positioned(
      left: (normPos.dx * size.width - tapBox / 2).clamp(0.0, size.width - tapBox),
      top: (normPos.dy * size.height - tapBox / 2).clamp(0.0, size.height - tapBox),
      width: tapBox,
      height: tapBox,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onVehicleTap != null ? () => onVehicleTap!(vehicle.id) : null,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _IntersectionGeometry {
  static Offset vehiclePosition(IntersectionVehicleSpec vehicle) {
    if (vehicle.customNormalizedPos != null) {
      return vehicle.customNormalizedPos!;
    }
    return switch (vehicle.approach) {
      CompassSide.south => const Offset(0.56, 0.78),
      CompassSide.north => const Offset(0.44, 0.22),
      CompassSide.west => const Offset(0.22, 0.56),
      CompassSide.east => const Offset(0.78, 0.44),
    };
  }

  static double vehicleHeading(IntersectionVehicleSpec vehicle) {
    if (vehicle.customHeadingRadians != null) {
      return vehicle.customHeadingRadians!;
    }
    return switch (vehicle.approach) {
      CompassSide.south => -math.pi / 2,
      CompassSide.north => math.pi / 2,
      CompassSide.west => 0.0,
      CompassSide.east => math.pi,
    };
  }
}

class _IntersectionPainter extends CustomPainter {
  final IntersectionLessonCard lesson;
  final List<String> selectedOrder;
  final bool isDark;
  final Color borderColor;

  const _IntersectionPainter({
    required this.lesson,
    required this.selectedOrder,
    required this.isDark,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Tło zieleni / pobocza
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..color = isDark ? const Color(0xFF17261D) : const Color(0xFFDFF0E3),
    );

    // 2. Jezdnia (krzyżówka albo rondo)
    if (lesson.layoutType == IntersectionLayoutType.fourWay) {
      _drawFourWayRoad(canvas, size);
    } else {
      _drawRoundaboutRoad(
        canvas,
        size,
        dualLane: lesson.layoutType == IntersectionLayoutType.roundaboutDualLane,
      );
    }

    // 3. Opcjonalne torowisko tramwajowe
    if (lesson.hasTramTracks &&
        lesson.tramEntrySide != null &&
        lesson.tramExitSide != null) {
      _drawTramTracks(
        canvas,
        size,
        lesson.tramEntrySide!,
        lesson.tramExitSide!,
      );
    }

    // 4. Strzałki trajektorii ruchu pojazdów (pod pojazdami, na asfalcie)
    for (final v in lesson.vehicles) {
      _drawTrajectory(canvas, size, v);
    }

    // 5. Sygnalizacja świetlna i znaki drogowe przy wlotach
    for (final ctrl in lesson.controls) {
      _drawApproachControls(canvas, size, ctrl);
    }

    // 6. Policjant kierujący ruchem na środku skrzyżowania
    if (lesson.policeStance ==
        PoliceOfficerStance.openEastWestCloseNorthSouth) {
      _drawPoliceOfficer(canvas, Offset(w * 0.5, h * 0.5), w * 0.078);
    }

    // 7. Pojazdy wraz z odznakami literowymi i wybranym numerem kolejności (1/2/3)
    for (final v in lesson.vehicles) {
      _drawVehicle(canvas, size, v);
    }
  }

  void _drawFourWayRoad(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final double roadWidth = w * 0.28;
    final double left = (w - roadWidth) / 2;
    final double right = left + roadWidth;
    final double top = (h - roadWidth) / 2;
    final double bottom = top + roadWidth;

    final asphalt = Paint()..color = const Color(0xFF2B313B);
    final curb = Paint()
      ..color = isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Pasy pionowy i poziomy asfaltu
    canvas.drawRect(Rect.fromLTWH(left, 0, roadWidth, h), asphalt);
    canvas.drawRect(Rect.fromLTWH(0, top, w, roadWidth), asphalt);

    // Krawężniki zewnętrzne 4 narożników
    canvas.drawLine(Offset(0, top), Offset(left, top), curb);
    canvas.drawLine(Offset(left, top), Offset(left, 0), curb);

    canvas.drawLine(Offset(right, 0), Offset(right, top), curb);
    canvas.drawLine(Offset(right, top), Offset(w, top), curb);

    canvas.drawLine(Offset(0, bottom), Offset(left, bottom), curb);
    canvas.drawLine(Offset(left, bottom), Offset(left, h), curb);

    canvas.drawLine(Offset(right, h), Offset(right, bottom), curb);
    canvas.drawLine(Offset(right, bottom), Offset(w, bottom), curb);

    // Przerywane linie osi jezdni na wlotach
    final centerLine = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    _drawDashedLine(canvas, Offset(w * 0.5, 8), Offset(w * 0.5, top - 12), centerLine);
    _drawDashedLine(canvas, Offset(w * 0.5, bottom + 12), Offset(w * 0.5, h - 8), centerLine);
    _drawDashedLine(canvas, Offset(8, h * 0.5), Offset(left - 12, h * 0.5), centerLine);
    _drawDashedLine(canvas, Offset(right + 12, h * 0.5), Offset(w - 8, h * 0.5), centerLine);

    // Linie zatrzymania P-12 / P-14 na wlotach ze światłami lub znakami
    final stopPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.6;
    canvas.drawLine(Offset(w * 0.50, bottom + 6), Offset(right - 4, bottom + 6), stopPaint);
    canvas.drawLine(Offset(left + 4, top - 6), Offset(w * 0.50, top - 6), stopPaint);
    canvas.drawLine(Offset(left - 6, h * 0.50), Offset(left - 6, bottom - 4), stopPaint);
    canvas.drawLine(Offset(right + 6, top + 4), Offset(right + 6, h * 0.50), stopPaint);
  }

  void _drawRoundaboutRoad(
    Canvas canvas,
    Size size, {
    required bool dualLane,
  }) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    final double armWidth = w * 0.24;
    final double armHalf = armWidth / 2;
    final double outerR = w * (dualLane ? 0.34 : 0.31);
    final double islandR = w * (dualLane ? 0.12 : 0.14);

    final asphalt = Paint()..color = const Color(0xFF2B313B);

    // Ramiona dojazdowe (4 kierunki)
    canvas.drawRect(
      Rect.fromLTWH(center.dx - armHalf, 0, armWidth, h),
      asphalt,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, center.dy - armHalf, w, armWidth),
      asphalt,
    );

    // Obwiednia ronda
    canvas.drawCircle(center, outerR, asphalt);

    // Obramowanie zewnętrzne obwiedni
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Dodatkowy pas przy rondzie dwupasmowym (Karta 8)
    if (dualLane) {
      final double midR = (outerR + islandR) / 2;
      final ringPaint = Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      _drawDashedCircle(canvas, center, midR, ringPaint);
    }

    // Wyspa centralna
    canvas.drawCircle(
      center,
      islandR,
      Paint()
        ..color = isDark ? const Color(0xFF1E3A2A) : const Color(0xFFA7F3D0),
    );
    canvas.drawCircle(
      center,
      islandR,
      Paint()
        ..color = isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Linie osi na ramionach poza obwiednią
    final axisPaint = Paint()
      ..color = Colors.white60
      ..strokeWidth = 1.8;
    _drawDashedLine(canvas, Offset(center.dx, 8), Offset(center.dx, center.dy - outerR - 8), axisPaint);
    _drawDashedLine(canvas, Offset(center.dx, center.dy + outerR + 8), Offset(center.dx, h - 8), axisPaint);
    _drawDashedLine(canvas, Offset(8, center.dy), Offset(center.dx - outerR - 8, center.dy), axisPaint);
    _drawDashedLine(canvas, Offset(center.dx + outerR + 8, center.dy), Offset(w - 8, center.dy), axisPaint);

    // Strzałka kierunku ruchu okrężnego na wyspie (przeciwnie do zegara)
    final cwIconPaint = Paint()
      ..color = isDark ? Colors.white60 : const Color(0xFF065F46)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: islandR * 0.56),
      0.3,
      -math.pi * 1.4,
      false,
      cwIconPaint,
    );
  }

  void _drawTramTracks(
    Canvas canvas,
    Size size,
    CompassSide entry,
    CompassSide exit,
  ) {
    final w = size.width;
    final h = size.height;

    Offset edgePoint(CompassSide side) => switch (side) {
          CompassSide.west => Offset(0, h * 0.56),
          CompassSide.east => Offset(w, h * 0.56),
          CompassSide.north => Offset(w * 0.44, 0),
          CompassSide.south => Offset(w * 0.44, h),
        };

    final Path centerPath = Path();
    final Offset start = edgePoint(entry);
    final Offset end = edgePoint(exit);

    // Specjalna gładka krzywa dla torowisk kart 4 i 6
    if (entry == CompassSide.west && exit == CompassSide.north) {
      centerPath
        ..moveTo(0, h * 0.56)
        ..quadraticBezierTo(w * 0.56, h * 0.56, w * 0.56, 0);
    } else if (entry == CompassSide.north && exit == CompassSide.east) {
      centerPath
        ..moveTo(w * 0.44, 0)
        ..quadraticBezierTo(w * 0.44, h * 0.56, w, h * 0.56);
    } else {
      centerPath
        ..moveTo(start.dx, start.dy)
        ..lineTo(end.dx, end.dy);
    }

    // Dwie równoległe szyny (szerszy podkład + 2 cienkie jasne szyny)
    canvas.drawPath(
      centerPath,
      Paint()
        ..color = const Color(0xFF111827)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    canvas.drawPath(
      centerPath,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawPath(
      centerPath,
      Paint()
        ..color = const Color(0xFF2B313B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  void _drawTrajectory(
    Canvas canvas,
    Size size,
    IntersectionVehicleSpec v,
  ) {
    final w = size.width;
    final h = size.height;
    final Offset start = _IntersectionGeometry.vehiclePosition(v);
    final Offset startPx = Offset(start.dx * w, start.dy * h);

    final Path path = Path()..moveTo(startPx.dx, startPx.dy);
    Offset tip;
    Offset prevTangent;

    if (lesson.layoutType == IntersectionLayoutType.fourWay) {
      switch (v.maneuver) {
        case VehicleManeuver.straight:
          tip = switch (v.approach) {
            CompassSide.south => Offset(w * 0.56, h * 0.14),
            CompassSide.north => Offset(w * 0.44, h * 0.86),
            CompassSide.west => Offset(w * 0.86, h * 0.56),
            CompassSide.east => Offset(w * 0.14, h * 0.44),
          };
          prevTangent = startPx;
          path.lineTo(tip.dx, tip.dy);
        case VehicleManeuver.turnLeft:
          final Offset ctrl;
          (ctrl, tip) = switch (v.approach) {
            CompassSide.south => (Offset(w * 0.56, h * 0.44), Offset(w * 0.14, h * 0.44)),
            CompassSide.north => (Offset(w * 0.44, h * 0.56), Offset(w * 0.86, h * 0.56)),
            CompassSide.west => (Offset(w * 0.56, h * 0.56), Offset(w * 0.56, h * 0.14)),
            CompassSide.east => (Offset(w * 0.44, h * 0.44), Offset(w * 0.44, h * 0.86)),
          };
          prevTangent = ctrl;
          path.quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
        case VehicleManeuver.turnRight:
        case VehicleManeuver.roundaboutEnterAndGo:
        case VehicleManeuver.roundaboutOuterCircle:
        case VehicleManeuver.roundaboutInnerExit:
          final Offset ctrl;
          (ctrl, tip) = switch (v.approach) {
            CompassSide.south => (Offset(w * 0.56, h * 0.56), Offset(w * 0.86, h * 0.56)),
            CompassSide.north => (Offset(w * 0.44, h * 0.44), Offset(w * 0.14, h * 0.44)),
            CompassSide.west => (Offset(w * 0.44, h * 0.56), Offset(w * 0.44, h * 0.86)),
            CompassSide.east => (Offset(w * 0.56, h * 0.44), Offset(w * 0.56, h * 0.14)),
          };
          prevTangent = ctrl;
          path.quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
      }
    } else {
      // Trajektorie na rondzie
      if (v.maneuver == VehicleManeuver.roundaboutOuterCircle) {
        final bool isDual =
            lesson.layoutType == IntersectionLayoutType.roundaboutDualLane;
        final double r = w * (isDual ? 0.285 : 0.234);
        final rect = Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: r);
        final double startAngle = math.atan2(start.dy - 0.5, start.dx - 0.5);
        const double sweep = -2.25;
        path.reset();
        path.addArc(rect, startAngle, sweep);
        final double endAngle = startAngle + sweep;
        tip = Offset(
          w * 0.5 + r * math.cos(endAngle),
          h * 0.5 + r * math.sin(endAngle),
        );
        // Wektor styczny przy ruchu przeciwnym do ruchu wskazówek zegara: (sin, -cos)
        prevTangent = Offset(
          tip.dx - math.sin(endAngle) * 18,
          tip.dy + math.cos(endAngle) * 18,
        );
      } else if (v.maneuver == VehicleManeuver.roundaboutInnerExit) {
        final ctrl = Offset(w * 0.54, h * 0.72);
        tip = Offset(w * 0.84, h * 0.56);
        prevTangent = ctrl;
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
      } else if (v.approach == CompassSide.east) {
        final ctrl = Offset(w * 0.74, h * 0.28);
        tip = Offset(w * 0.50, h * 0.24);
        prevTangent = ctrl;
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
      } else {
        // Wjazd z Południa na rondo
        final ctrl = Offset(w * 0.68, h * 0.68);
        tip = Offset(w * 0.74, h * 0.44);
        prevTangent = ctrl;
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = v.color.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // Grot strzałki na końcu trajektorii
    final double angle = math.atan2(tip.dy - prevTangent.dy, tip.dx - prevTangent.dx);
    const double headLen = 9.0;
    final Path head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - headLen * math.cos(angle - 0.48),
        tip.dy - headLen * math.sin(angle - 0.48),
      )
      ..lineTo(
        tip.dx - headLen * math.cos(angle + 0.48),
        tip.dy - headLen * math.sin(angle + 0.48),
      )
      ..close();
    canvas.drawPath(head, Paint()..color = v.color);
  }

  void _drawApproachControls(
    Canvas canvas,
    Size size,
    ApproachControlSpec ctrl,
  ) {
    final w = size.width;
    final h = size.height;

    final bool isRoundabout =
        lesson.layoutType != IntersectionLayoutType.fourWay;
    final (Offset signCenter, Offset signalCenter) = switch (ctrl.side) {
      CompassSide.south => (
          Offset(w * 0.69, h * (isRoundabout ? 0.88 : 0.76)),
          Offset(w * 0.69, h * 0.65),
        ),
      CompassSide.north => (
          Offset(w * 0.31, h * (isRoundabout ? 0.12 : 0.24)),
          Offset(w * 0.31, h * 0.33),
        ),
      CompassSide.west => (
          Offset(w * (isRoundabout ? 0.12 : 0.24), h * 0.69),
          Offset(w * 0.34, h * 0.69),
        ),
      CompassSide.east => (
          Offset(w * (isRoundabout ? 0.88 : 0.76), h * 0.31),
          Offset(w * 0.66, h * 0.31),
        ),
    };

    if (ctrl.signal != ApproachSignalType.none) {
      _drawSignal(canvas, signalCenter, ctrl.signal, w * 0.042);
    }
    if (ctrl.sign != ApproachSignType.none) {
      _drawMiniSign(canvas, signCenter, ctrl.sign, w * 0.056);
    }
  }

  void _drawSignal(
    Canvas canvas,
    Offset center,
    ApproachSignalType signal,
    double size,
  ) {
    final rect = Rect.fromCenter(center: center, width: size * 0.9, height: size * 1.45);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF111827),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()
        ..color = Colors.white30
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    if (signal == ApproachSignalType.tramGoBar) {
      // Pionowa biała kreska tramwajowa ST (zezwolenie na jazdę)
      canvas.drawLine(
        Offset(center.dx, center.dy - size * 0.35),
        Offset(center.dx, center.dy + size * 0.35),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final bool isGreen = signal == ApproachSignalType.greenLight;
    final Color activeColor =
        isGreen ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    final Offset lampPos = Offset(
      center.dx,
      center.dy + (isGreen ? size * 0.32 : -size * 0.32),
    );
    canvas.drawCircle(
      lampPos,
      size * 0.25,
      Paint()..color = activeColor,
    );
    canvas.drawCircle(
      lampPos,
      size * 0.42,
      Paint()..color = activeColor.withValues(alpha: 0.28),
    );
  }

  void _drawMiniSign(
    Canvas canvas,
    Offset center,
    ApproachSignType type,
    double size,
  ) {
    switch (type) {
      case ApproachSignType.none:
        return;
      case ApproachSignType.d1Priority:
        _drawD1Diamond(canvas, center, size * 0.56);
      case ApproachSignType.a7Yield:
        _drawA7Triangle(canvas, center, size * 0.58);
      case ApproachSignType.d1BrokenSouthEast:
        _drawD1Diamond(canvas, center.translate(0, -size * 0.45), size * 0.48);
        _drawT6Plate(canvas, center.translate(0, size * 0.45), size * 0.86, onMain: true);
      case ApproachSignType.a7BrokenFromSouthEast:
        _drawA7Triangle(canvas, center.translate(0, -size * 0.45), size * 0.50);
        _drawT6Plate(canvas, center.translate(0, size * 0.45), size * 0.86, onMain: false);
      case ApproachSignType.c12RoundaboutOnly:
        _drawC12Circle(canvas, center, size * 0.52);
      case ApproachSignType.c12AndA7Roundabout:
        _drawA7Triangle(canvas, center.translate(-size * 0.48, 0), size * 0.46);
        _drawC12Circle(canvas, center.translate(size * 0.48, 0), size * 0.46);
    }
  }

  void _drawD1Diamond(Canvas canvas, Offset c, double r) {
    final Path outer = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    final double ir = r * 0.65;
    final Path inner = Path()
      ..moveTo(c.dx, c.dy - ir)
      ..lineTo(c.dx + ir, c.dy)
      ..lineTo(c.dx, c.dy + ir)
      ..lineTo(c.dx - ir, c.dy)
      ..close();
    canvas.drawPath(outer, Paint()..color = Colors.white);
    canvas.drawPath(
      outer,
      Paint()
        ..color = Colors.black45
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFACC15));
  }

  void _drawA7Triangle(Canvas canvas, Offset c, double r) {
    final Path tri = Path()
      ..moveTo(c.dx - r, c.dy - r * 0.72)
      ..lineTo(c.dx + r, c.dy - r * 0.72)
      ..lineTo(c.dx, c.dy + r * 0.95)
      ..close();
    canvas.drawPath(tri, Paint()..color = const Color(0xFFFFD000));
    canvas.drawPath(
      tri,
      Paint()
        ..color = const Color(0xFFDC2626)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawC12Circle(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0055A4));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.54),
      0.3,
      -math.pi * 1.45,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawT6Plate(Canvas canvas, Offset c, double s, {required bool onMain}) {
    final rect = Rect.fromCenter(center: c, width: s, height: s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    // Cienkie linie drogi podporządkowanej
    final thin = Paint()
      ..color = Colors.black45
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(c.dx, c.dy - s * 0.36), Offset(c.dx, c.dy + s * 0.36), thin);
    canvas.drawLine(Offset(c.dx - s * 0.36, c.dy), Offset(c.dx + s * 0.36, c.dy), thin);
    // Gruba łamana linia pierwszeństwa (Południe <-> Wschód)
    final thick = Paint()
      ..color = onMain ? Colors.black : Colors.black87
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final Path broken = Path()
      ..moveTo(c.dx, c.dy + s * 0.34)
      ..lineTo(c.dx, c.dy)
      ..lineTo(c.dx + s * 0.34, c.dy);
    canvas.drawPath(broken, thick);
  }

  void _drawPoliceOfficer(Canvas canvas, Offset center, double r) {
    // Aureola aktywnego kierowania
    canvas.drawCircle(
      center,
      r * 1.18,
      Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.24),
    );
    // Wyciągnięte ramiona poziomo (Wschód - Zachód -> OTWARTY kierunek W<->E!)
    canvas.drawLine(
      Offset(center.dx - r * 1.12, center.dy),
      Offset(center.dx + r * 1.12, center.dy),
      Paint()
        ..color = Colors.white
        ..strokeWidth = r * 0.36
        ..strokeCap = StrokeCap.round,
    );
    // Korpus granatowy (przód/tył zwrócony Północ-Południe -> STOP dla N/S)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: r * 1.15, height: r * 0.72),
        Radius.circular(r * 0.3),
      ),
      Paint()..color = const Color(0xFF1E3A8A),
    );
    // Biała czapka służbowa na głowie policjanta
    canvas.drawCircle(center, r * 0.38, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      r * 0.38,
      Paint()
        ..color = const Color(0xFF1E3A8A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawVehicle(Canvas canvas, Size size, IntersectionVehicleSpec v) {
    final w = size.width;
    final h = size.height;
    final Offset norm = _IntersectionGeometry.vehiclePosition(v);
    final Offset center = Offset(norm.dx * w, norm.dy * h);
    final double heading = _IntersectionGeometry.vehicleHeading(v);

    final bool isTram = v.kind == IntersectionVehicleKind.tram;
    final double length = w * (isTram ? 0.145 : 0.102);
    final double breadth = w * (isTram ? 0.064 : 0.058);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(heading);

    // Cień pod pojazdem
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: length, height: breadth),
      Radius.circular(isTram ? 5 : 7),
    );
    canvas.drawRRect(
      bodyRect.shift(const Offset(0, 2)),
      Paint()..color = Colors.black38,
    );
    canvas.drawRRect(bodyRect, Paint()..color = v.color);
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    if (isTram) {
      // Pantograf i przednia szyba tramwaju (+x to przód)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(length * 0.32, 0),
            width: length * 0.18,
            height: breadth * 0.72,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white70,
      );
      canvas.drawLine(
        Offset(-length * 0.12, -breadth * 0.25),
        Offset(-length * 0.12, breadth * 0.25),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.8,
      );
    } else {
      // Przednia szyba i światła samochodu (+x to przód)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(length * 0.18, 0),
            width: length * 0.22,
            height: breadth * 0.74,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.65),
      );
      final headlight = Paint()..color = const Color(0xFFFEF08A);
      canvas.drawCircle(Offset(length * 0.46, -breadth * 0.28), 2.3, headlight);
      canvas.drawCircle(Offset(length * 0.46, breadth * 0.28), 2.3, headlight);
    }

    canvas.restore();

    // Nieobrócona odznaka literowa pojazdu (`A` / `B` / `C`) oraz przypisany numer (`1/2/3`)
    final int selectedIndex = selectedOrder.indexOf(v.id);
    final bool hasOrder = selectedIndex >= 0;

    final Offset badgeCenter = center.translate(-w * 0.048, -h * 0.048);
    canvas.drawCircle(
      badgeCenter,
      w * 0.036,
      Paint()..color = v.color,
    );
    canvas.drawCircle(
      badgeCenter,
      w * 0.036,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _paintCenteredLabel(
      canvas,
      v.id,
      badgeCenter,
      fontSize: w * 0.038,
      color: Colors.white,
    );

    if (hasOrder) {
      final Offset orderCenter = center.translate(w * 0.048, -h * 0.048);
      canvas.drawCircle(
        orderCenter,
        w * 0.034,
        Paint()..color = const Color(0xFF111827),
      );
      canvas.drawCircle(
        orderCenter,
        w * 0.034,
        Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      _paintCenteredLabel(
        canvas,
        '${selectedIndex + 1}',
        orderCenter,
        fontSize: w * 0.034,
        color: const Color(0xFFFACC15),
      );
    }
  }

  void _paintCenteredLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dash = 7.0;
    const double gap = 6.0;
    final double dx = p2.dx - p1.dx;
    final double dy = p2.dy - p1.dy;
    final double dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= 0) return;
    final double ux = dx / dist;
    final double uy = dy / dist;
    double d = 0.0;
    while (d < dist) {
      final double end = math.min(d + dash, dist);
      canvas.drawLine(
        Offset(p1.dx + ux * d, p1.dy + uy * d),
        Offset(p1.dx + ux * end, p1.dy + uy * end),
        paint,
      );
      d += dash + gap;
    }
  }

  void _drawDashedCircle(Canvas canvas, Offset c, double r, Paint paint) {
    const int segments = 18;
    const double step = (math.pi * 2) / segments;
    for (int i = 0; i < segments; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        i * step,
        step * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IntersectionPainter oldDelegate) {
    return oldDelegate.lesson.index != lesson.index ||
        oldDelegate.isDark != isDark ||
        !_listEquals(oldDelegate.selectedOrder, selectedOrder);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
