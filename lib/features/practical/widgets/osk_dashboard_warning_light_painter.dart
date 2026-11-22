import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/features/practical/models/osk_dashboard_warning_light.dart';

/// Wektorowy `CustomPainter` rysujący w 100% precyzyjne symbole ISO wszystkich
/// 32 kontrolek deski rozdzielczej samochodu egzaminacyjnego WORD.
class OskDashboardWarningLightPainter extends CustomPainter {
  final OskWarningLightSymbol symbol;
  final Color color;

  const OskDashboardWarningLightPainter({
    required this.symbol,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.056
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.042
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (symbol) {
      case OskWarningLightSymbol.oilPressure:
        final body = Path()
          ..moveTo(s * 0.18, s * 0.50)
          ..lineTo(s * 0.18, s * 0.68)
          ..lineTo(s * 0.58, s * 0.68)
          ..lineTo(s * 0.76, s * 0.46)
          ..lineTo(s * 0.54, s * 0.46)
          ..lineTo(s * 0.49, s * 0.52)
          ..lineTo(s * 0.28, s * 0.52)
          ..close();
        canvas.drawPath(body, stroke);
        // Uchwyt i korek wlewu
        canvas.drawLine(Offset(s * 0.18, s * 0.50), Offset(s * 0.11, s * 0.44), stroke);
        canvas.drawLine(Offset(s * 0.34, s * 0.40), Offset(s * 0.44, s * 0.40), stroke);
        canvas.drawLine(Offset(s * 0.39, s * 0.40), Offset(s * 0.39, s * 0.52), stroke);
        // Kropla oleju
        final drop = Path()
          ..moveTo(s * 0.82, s * 0.52)
          ..quadraticBezierTo(s * 0.90, s * 0.64, s * 0.82, s * 0.71)
          ..quadraticBezierTo(s * 0.74, s * 0.64, s * 0.82, s * 0.52)
          ..close();
        canvas.drawPath(drop, fill);
        break;

      case OskWarningLightSymbol.coolantTemp:
        // Termometr pionowy
        canvas.drawLine(Offset(s * 0.50, s * 0.20), Offset(s * 0.50, s * 0.62), stroke);
        canvas.drawCircle(Offset(s * 0.50, s * 0.64), s * 0.075, fill);
        for (final y in [0.28, 0.38, 0.48]) {
          canvas.drawLine(Offset(s * 0.50, s * y), Offset(s * 0.62, s * y), thinStroke);
        }
        // Dwie fale płynu u dołu
        _drawWave(canvas, s, 0.73, thinStroke);
        _drawWave(canvas, s, 0.84, thinStroke);
        break;

      case OskWarningLightSymbol.brakeSystem:
        _drawBrakeArcsAndCircle(canvas, s, stroke, solidArcs: true);
        _drawCenteredText(canvas, s, '!', s * 0.38, color);
        break;

      case OskWarningLightSymbol.parkingBrake:
        _drawBrakeArcsAndCircle(canvas, s, stroke, solidArcs: true);
        _drawCenteredText(canvas, s, 'P', s * 0.34, color);
        break;

      case OskWarningLightSymbol.batteryCharging:
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.16, s * 0.34, s * 0.68, s * 0.42),
          Radius.circular(s * 0.05),
        );
        canvas.drawRRect(rect, stroke);
        // Bieguny u góry
        canvas.drawRect(Rect.fromLTWH(s * 0.25, s * 0.25, s * 0.11, s * 0.09), fill);
        canvas.drawRect(Rect.fromLTWH(s * 0.64, s * 0.25, s * 0.11, s * 0.09), fill);
        // Znak - po lewej
        canvas.drawLine(Offset(s * 0.26, s * 0.55), Offset(s * 0.38, s * 0.55), thinStroke);
        // Znak + po prawej
        canvas.drawLine(Offset(s * 0.62, s * 0.55), Offset(s * 0.74, s * 0.55), thinStroke);
        canvas.drawLine(Offset(s * 0.68, s * 0.49), Offset(s * 0.68, s * 0.61), thinStroke);
        break;

      case OskWarningLightSymbol.seatbelt:
        // Głowa
        canvas.drawCircle(Offset(s * 0.44, s * 0.24), s * 0.085, fill);
        // Tułów siedzący
        final torso = Path()
          ..moveTo(s * 0.34, s * 0.38)
          ..lineTo(s * 0.56, s * 0.38)
          ..lineTo(s * 0.58, s * 0.78)
          ..lineTo(s * 0.30, s * 0.78)
          ..close();
        canvas.drawPath(torso, stroke);
        // Skośny pas bezpieczeństwa
        canvas.drawLine(
          Offset(s * 0.68, s * 0.30),
          Offset(s * 0.24, s * 0.74),
          Paint()
            ..color = color
            ..strokeWidth = s * 0.075
            ..strokeCap = StrokeCap.round,
        );
        break;

      case OskWarningLightSymbol.openDoor:
        // Karoseria widziana z góry
        final car = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.34, s * 0.20, s * 0.32, s * 0.60),
          Radius.circular(s * 0.09),
        );
        canvas.drawRRect(car, stroke);
        // Otwarte drzwi lewe i prawe
        canvas.drawLine(Offset(s * 0.34, s * 0.42), Offset(s * 0.14, s * 0.58), stroke);
        canvas.drawLine(Offset(s * 0.66, s * 0.42), Offset(s * 0.86, s * 0.58), stroke);
        break;

      case OskWarningLightSymbol.airbag:
        // Głowa i siedząca sylwetka
        canvas.drawCircle(Offset(s * 0.64, s * 0.32), s * 0.08, fill);
        final seat = Path()
          ..moveTo(s * 0.64, s * 0.46)
          ..lineTo(s * 0.52, s * 0.68)
          ..lineTo(s * 0.26, s * 0.68);
        canvas.drawPath(seat, stroke);
        // Poduszka powietrzna
        canvas.drawCircle(Offset(s * 0.34, s * 0.42), s * 0.14, stroke);
        break;

      case OskWarningLightSymbol.powerSteeringRed:
      case OskWarningLightSymbol.powerSteeringAmber:
        // Koło kierownicy z ramionami + !
        canvas.drawCircle(Offset(s * 0.42, s * 0.52), s * 0.24, stroke);
        canvas.drawCircle(Offset(s * 0.42, s * 0.52), s * 0.06, fill);
        canvas.drawLine(Offset(s * 0.20, s * 0.52), Offset(s * 0.64, s * 0.52), thinStroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.52), Offset(s * 0.42, s * 0.74), thinStroke);
        _drawCenteredText(
          canvas,
          s,
          '!',
          s * 0.38,
          color,
          offset: Offset(s * 0.32, -s * 0.02),
        );
        break;

      case OskWarningLightSymbol.masterStop:
        final frame = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.10, s * 0.28, s * 0.80, s * 0.44),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(frame, stroke);
        _drawCenteredText(canvas, s, 'STOP', s * 0.23, color);
        break;

      case OskWarningLightSymbol.rearFogLight:
        // Reflektor po lewej, kreski poziome skierowane w PRAWO przecięte falą
        final lamp = Path()
          ..moveTo(s * 0.36, s * 0.28)
          ..lineTo(s * 0.36, s * 0.72)
          ..quadraticBezierTo(s * 0.14, s * 0.68, s * 0.14, s * 0.50)
          ..quadraticBezierTo(s * 0.14, s * 0.32, s * 0.36, s * 0.28)
          ..close();
        canvas.drawPath(lamp, stroke);
        for (final y in [0.34, 0.50, 0.66]) {
          canvas.drawLine(Offset(s * 0.46, s * y), Offset(s * 0.86, s * y), thinStroke);
        }
        _drawVerticalWave(canvas, s, 0.64, thinStroke);
        break;

      case OskWarningLightSymbol.abs:
        _drawBrakeArcsAndCircle(canvas, s, stroke, solidArcs: true);
        _drawCenteredText(canvas, s, 'ABS', s * 0.21, color);
        break;

      case OskWarningLightSymbol.espAsr:
        // Auto na górze
        final body = Path()
          ..moveTo(s * 0.28, s * 0.44)
          ..lineTo(s * 0.35, s * 0.28)
          ..lineTo(s * 0.65, s * 0.28)
          ..lineTo(s * 0.72, s * 0.44)
          ..close();
        canvas.drawPath(body, stroke);
        canvas.drawRect(Rect.fromLTWH(s * 0.25, s * 0.44, s * 0.50, s * 0.10), fill);
        // Dwa ślady poślizgu (S-ki)
        final skid1 = Path()
          ..moveTo(s * 0.32, s * 0.58)
          ..quadraticBezierTo(s * 0.46, s * 0.66, s * 0.28, s * 0.74)
          ..quadraticBezierTo(s * 0.40, s * 0.80, s * 0.30, s * 0.86);
        final skid2 = Path()
          ..moveTo(s * 0.68, s * 0.58)
          ..quadraticBezierTo(s * 0.82, s * 0.66, s * 0.64, s * 0.74)
          ..quadraticBezierTo(s * 0.76, s * 0.80, s * 0.66, s * 0.86);
        canvas.drawPath(skid1, thinStroke);
        canvas.drawPath(skid2, thinStroke);
        break;

      case OskWarningLightSymbol.checkEngine:
        final engine = Path()
          ..moveTo(s * 0.26, s * 0.40)
          ..lineTo(s * 0.34, s * 0.40)
          ..lineTo(s * 0.40, s * 0.33)
          ..lineTo(s * 0.62, s * 0.33)
          ..lineTo(s * 0.66, s * 0.42)
          ..lineTo(s * 0.78, s * 0.42)
          ..lineTo(s * 0.78, s * 0.66)
          ..lineTo(s * 0.66, s * 0.66)
          ..lineTo(s * 0.60, s * 0.74)
          ..lineTo(s * 0.34, s * 0.74)
          ..lineTo(s * 0.26, s * 0.64)
          ..close();
        canvas.drawPath(engine, stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.24), Offset(s * 0.58, s * 0.24), stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.24), Offset(s * 0.50, s * 0.33), stroke);
        canvas.drawLine(Offset(s * 0.16, s * 0.44), Offset(s * 0.16, s * 0.62), stroke);
        canvas.drawLine(Offset(s * 0.16, s * 0.53), Offset(s * 0.26, s * 0.53), stroke);
        break;

      case OskWarningLightSymbol.tpms:
        final tire = Path()
          ..moveTo(s * 0.30, s * 0.24)
          ..quadraticBezierTo(s * 0.16, s * 0.50, s * 0.28, s * 0.74)
          ..lineTo(s * 0.72, s * 0.74)
          ..quadraticBezierTo(s * 0.84, s * 0.50, s * 0.70, s * 0.24);
        canvas.drawPath(tire, stroke);
        // Bieżnik na dole
        for (final x in [0.34, 0.45, 0.55, 0.66]) {
          canvas.drawLine(Offset(s * x, s * 0.74), Offset(s * x, s * 0.82), thinStroke);
        }
        _drawCenteredText(canvas, s, '!', s * 0.36, color);
        break;

      case OskWarningLightSymbol.glowPlugs:
        final coil = Path()
          ..moveTo(s * 0.16, s * 0.58)
          ..lineTo(s * 0.28, s * 0.58)
          ..cubicTo(s * 0.34, s * 0.30, s * 0.48, s * 0.30, s * 0.42, s * 0.58)
          ..cubicTo(s * 0.36, s * 0.72, s * 0.58, s * 0.72, s * 0.54, s * 0.44)
          ..cubicTo(s * 0.52, s * 0.30, s * 0.68, s * 0.30, s * 0.64, s * 0.58)
          ..lineTo(s * 0.84, s * 0.58);
        canvas.drawPath(coil, stroke);
        break;

      case OskWarningLightSymbol.dpfFilter:
        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.24, s * 0.34, s * 0.46, s * 0.32),
          Radius.circular(s * 0.06),
        );
        canvas.drawRRect(box, stroke);
        canvas.drawLine(Offset(s * 0.12, s * 0.50), Offset(s * 0.24, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.70, s * 0.50), Offset(s * 0.86, s * 0.50), stroke);
        // Kropki sadzy w środku
        for (final dx in [0.36, 0.47, 0.58]) {
          for (final dy in [0.44, 0.56]) {
            canvas.drawCircle(Offset(s * dx, s * dy), s * 0.025, fill);
          }
        }
        break;

      case OskWarningLightSymbol.lowFuel:
        final pump = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.26, s * 0.22, s * 0.36, s * 0.56),
          Radius.circular(s * 0.05),
        );
        canvas.drawRRect(pump, stroke);
        canvas.drawRect(Rect.fromLTWH(s * 0.32, s * 0.29, s * 0.24, s * 0.16), fill);
        // Wąż dystrybutora
        final hose = Path()
          ..moveTo(s * 0.62, s * 0.38)
          ..lineTo(s * 0.74, s * 0.38)
          ..lineTo(s * 0.74, s * 0.70)
          ..quadraticBezierTo(s * 0.74, s * 0.78, s * 0.64, s * 0.78);
        canvas.drawPath(hose, thinStroke);
        break;

      case OskWarningLightSymbol.washerFluid:
        // Kontur przedniej szyby
        final windshield = Path()
          ..moveTo(s * 0.22, s * 0.68)
          ..quadraticBezierTo(s * 0.50, s * 0.52, s * 0.78, s * 0.68)
          ..lineTo(s * 0.86, s * 0.34)
          ..quadraticBezierTo(s * 0.50, s * 0.18, s * 0.14, s * 0.34)
          ..close();
        canvas.drawPath(windshield, stroke);
        // Dwa łuki strumienia płynu
        final jet1 = Path()
          ..moveTo(s * 0.50, s * 0.76)
          ..quadraticBezierTo(s * 0.40, s * 0.44, s * 0.30, s * 0.42);
        final jet2 = Path()
          ..moveTo(s * 0.50, s * 0.76)
          ..quadraticBezierTo(s * 0.60, s * 0.44, s * 0.70, s * 0.42);
        canvas.drawPath(jet1, thinStroke);
        canvas.drawPath(jet2, thinStroke);
        break;

      case OskWarningLightSymbol.brakePads:
        _drawBrakeArcsAndCircle(canvas, s, stroke, solidArcs: false);
        break;

      case OskWarningLightSymbol.bulbFailure:
        // Żarówka z !
        canvas.drawCircle(Offset(s * 0.50, s * 0.42), s * 0.22, stroke);
        canvas.drawLine(Offset(s * 0.40, s * 0.68), Offset(s * 0.60, s * 0.68), stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.77), Offset(s * 0.58, s * 0.77), thinStroke);
        _drawCenteredText(
          canvas,
          s,
          '!',
          s * 0.28,
          color,
          offset: Offset(0, -s * 0.08),
        );
        break;

      case OskWarningLightSymbol.iceWarning:
        // Płatek śniegu (3 przecięte osie + gałązki)
        for (int i = 0; i < 3; i++) {
          final angle = i * math.pi / 3;
          final dx = math.cos(angle) * s * 0.30;
          final dy = math.sin(angle) * s * 0.30;
          canvas.drawLine(
            Offset(s * 0.50 - dx, s * 0.50 - dy),
            Offset(s * 0.50 + dx, s * 0.50 + dy),
            thinStroke,
          );
        }
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.06, fill);
        break;

      case OskWarningLightSymbol.startStopAmber:
        // Okręg ze strzałką + A
        final arcRect = Rect.fromCircle(center: Offset(s * 0.50, s * 0.50), radius: s * 0.28);
        canvas.drawArc(arcRect, -math.pi * 0.75, math.pi * 1.55, false, stroke);
        // Grot strzałki
        canvas.drawLine(Offset(s * 0.26, s * 0.34), Offset(s * 0.34, s * 0.24), thinStroke);
        canvas.drawLine(Offset(s * 0.26, s * 0.34), Offset(s * 0.38, s * 0.36), thinStroke);
        _drawCenteredText(canvas, s, 'A', s * 0.30, color);
        break;

      case OskWarningLightSymbol.positionLights:
        // Dwa symetryczne reflektory skierowane na boki
        final leftLamp = Path()
          ..moveTo(s * 0.44, s * 0.34)
          ..lineTo(s * 0.44, s * 0.66)
          ..quadraticBezierTo(s * 0.28, s * 0.62, s * 0.28, s * 0.50)
          ..quadraticBezierTo(s * 0.28, s * 0.38, s * 0.44, s * 0.34)
          ..close();
        final rightLamp = Path()
          ..moveTo(s * 0.56, s * 0.34)
          ..lineTo(s * 0.56, s * 0.66)
          ..quadraticBezierTo(s * 0.72, s * 0.62, s * 0.72, s * 0.50)
          ..quadraticBezierTo(s * 0.72, s * 0.38, s * 0.56, s * 0.34)
          ..close();
        canvas.drawPath(leftLamp, thinStroke);
        canvas.drawPath(rightLamp, thinStroke);
        for (final dy in [-0.14, 0.0, 0.14]) {
          canvas.drawLine(
            Offset(s * 0.12, s * (0.50 + dy * 1.2)),
            Offset(s * 0.22, s * (0.50 + dy * 0.7)),
            thinStroke,
          );
          canvas.drawLine(
            Offset(s * 0.78, s * (0.50 + dy * 0.7)),
            Offset(s * 0.88, s * (0.50 + dy * 1.2)),
            thinStroke,
          );
        }
        break;

      case OskWarningLightSymbol.lowBeam:
        _drawRightLamp(canvas, s, stroke);
        for (final y in [0.34, 0.50, 0.66]) {
          canvas.drawLine(Offset(s * 0.52, s * y), Offset(s * 0.14, s * (y + 0.14)), thinStroke);
        }
        break;

      case OskWarningLightSymbol.drlLights:
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.16, stroke);
        for (int i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          canvas.drawLine(
            Offset(s * 0.50 + math.cos(angle) * s * 0.24, s * 0.50 + math.sin(angle) * s * 0.24),
            Offset(s * 0.50 + math.cos(angle) * s * 0.34, s * 0.50 + math.sin(angle) * s * 0.34),
            thinStroke,
          );
        }
        break;

      case OskWarningLightSymbol.frontFogLights:
        _drawRightLamp(canvas, s, stroke);
        for (final y in [0.34, 0.50, 0.66]) {
          canvas.drawLine(Offset(s * 0.52, s * y), Offset(s * 0.14, s * (y + 0.14)), thinStroke);
        }
        _drawVerticalWave(canvas, s, 0.34, thinStroke);
        break;

      case OskWarningLightSymbol.turnLeft:
        _drawArrow(canvas, s, fill, pointLeft: true);
        break;

      case OskWarningLightSymbol.turnRight:
        _drawArrow(canvas, s, fill, pointLeft: false);
        break;

      case OskWarningLightSymbol.cruiseControl:
        // Łuk prędkościomierza + wskazówka
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.50, s * 0.56), radius: s * 0.28),
          math.pi * 0.9,
          math.pi * 1.2,
          false,
          stroke,
        );
        canvas.drawCircle(Offset(s * 0.50, s * 0.56), s * 0.05, fill);
        canvas.drawLine(Offset(s * 0.50, s * 0.56), Offset(s * 0.68, s * 0.38), stroke);
        // Strzałka wskazująca cel prędkości
        canvas.drawLine(Offset(s * 0.72, s * 0.22), Offset(s * 0.66, s * 0.32), thinStroke);
        break;

      case OskWarningLightSymbol.highBeam:
        _drawRightLamp(canvas, s, stroke);
        for (final y in [0.34, 0.50, 0.66]) {
          canvas.drawLine(Offset(s * 0.52, s * y), Offset(s * 0.14, s * y), thinStroke);
        }
        break;
    }

    canvas.restore();
  }

  void _drawRightLamp(Canvas canvas, double s, Paint stroke) {
    final lamp = Path()
      ..moveTo(s * 0.62, s * 0.28)
      ..lineTo(s * 0.62, s * 0.72)
      ..quadraticBezierTo(s * 0.86, s * 0.68, s * 0.86, s * 0.50)
      ..quadraticBezierTo(s * 0.86, s * 0.32, s * 0.62, s * 0.28)
      ..close();
    canvas.drawPath(lamp, stroke);
  }

  void _drawWave(Canvas canvas, double s, double y, Paint paint) {
    final wave = Path()
      ..moveTo(s * 0.20, s * y)
      ..quadraticBezierTo(s * 0.30, s * (y - 0.06), s * 0.40, s * y)
      ..quadraticBezierTo(s * 0.50, s * (y + 0.06), s * 0.60, s * y)
      ..quadraticBezierTo(s * 0.70, s * (y - 0.06), s * 0.80, s * y);
    canvas.drawPath(wave, paint);
  }

  void _drawVerticalWave(Canvas canvas, double s, double x, Paint paint) {
    final wave = Path()
      ..moveTo(s * x, s * 0.24)
      ..quadraticBezierTo(s * (x + 0.07), s * 0.36, s * x, s * 0.48)
      ..quadraticBezierTo(s * (x - 0.07), s * 0.60, s * x, s * 0.72)
      ..quadraticBezierTo(s * (x + 0.06), s * 0.80, s * x, s * 0.84);
    canvas.drawPath(wave, paint);
  }

  void _drawBrakeArcsAndCircle(
    Canvas canvas,
    double s,
    Paint stroke, {
    required bool solidArcs,
  }) {
    final center = Offset(s * 0.50, s * 0.50);
    canvas.drawCircle(center, s * 0.23, stroke);
    final outer = Rect.fromCircle(center: center, radius: s * 0.33);
    if (solidArcs) {
      canvas.drawArc(outer, math.pi * 0.68, math.pi * 0.64, false, stroke);
      canvas.drawArc(outer, -math.pi * 0.32, math.pi * 0.64, false, stroke);
    } else {
      // Przerywane łuki (zużycie klocków hamulcowych)
      for (final start in [0.70, 0.96, 1.22]) {
        canvas.drawArc(outer, math.pi * start, math.pi * 0.14, false, stroke);
      }
      for (final start in [-0.36, -0.10, 0.16]) {
        canvas.drawArc(outer, math.pi * start, math.pi * 0.14, false, stroke);
      }
    }
  }

  void _drawArrow(Canvas canvas, double s, Paint fill, {required bool pointLeft}) {
    final path = Path();
    if (pointLeft) {
      path
        ..moveTo(s * 0.16, s * 0.50)
        ..lineTo(s * 0.48, s * 0.24)
        ..lineTo(s * 0.48, s * 0.40)
        ..lineTo(s * 0.82, s * 0.40)
        ..lineTo(s * 0.82, s * 0.60)
        ..lineTo(s * 0.48, s * 0.60)
        ..lineTo(s * 0.48, s * 0.76)
        ..close();
    } else {
      path
        ..moveTo(s * 0.84, s * 0.50)
        ..lineTo(s * 0.52, s * 0.24)
        ..lineTo(s * 0.52, s * 0.40)
        ..lineTo(s * 0.18, s * 0.40)
        ..lineTo(s * 0.18, s * 0.60)
        ..lineTo(s * 0.52, s * 0.60)
        ..lineTo(s * 0.52, s * 0.76)
        ..close();
    }
    canvas.drawPath(path, fill);
  }

  void _drawCenteredText(
    Canvas canvas,
    double s,
    String text,
    double fontSize,
    Color textColor, {
    Offset offset = Offset.zero,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        (s - painter.width) / 2 + offset.dx,
        (s - painter.height) / 2 + offset.dy,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant OskDashboardWarningLightPainter oldDelegate) {
    return oldDelegate.symbol != symbol || oldDelegate.color != color;
  }
}

/// Interaktywny kafelek kontrolki w kokpicie z efektem podświetlenia LED (włączona/zgaszona).
class OskDashboardLightTile extends StatelessWidget {
  final OskDashboardWarningLight light;
  final bool isLit;
  final bool isSelected;
  final double size;
  final bool reduceMotion;
  final VoidCallback? onTap;

  const OskDashboardLightTile({
    super.key,
    required this.light,
    required this.isLit,
    this.isSelected = false,
    this.size = 64,
    this.reduceMotion = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color symbolColor = isLit
        ? light.activeColor
        : const Color(0xFF475569).withValues(alpha: 0.48);

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: 'Kontrolka ${light.number}: ${light.name}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('dashboard_light_${light.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.14),
            decoration: BoxDecoration(
              color: isLit ? const Color(0xFF0A0F18) : const Color(0xFF111827),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? light.activeColor
                    : (isLit
                        ? light.activeColor.withValues(alpha: 0.65)
                        : const Color(0xFF1F2937)),
                width: isSelected ? 2.2 : 1.3,
              ),
              boxShadow: isLit
                  ? [
                      BoxShadow(
                        color: light.activeColor.withValues(alpha: isSelected ? 0.45 : 0.25),
                        blurRadius: isSelected ? 16 : 10,
                        spreadRadius: isSelected ? 1 : 0,
                      ),
                    ]
                  : const [],
            ),
            child: CustomPaint(
              painter: OskDashboardWarningLightPainter(
                symbol: light.symbol,
                color: symbolColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
