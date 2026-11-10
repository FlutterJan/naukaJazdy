import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/features/knowledge/models/dashboard_light_model.dart';

/// Renderuje realistyczną ikonę kontrolki na ciemnym tle zegarów samochodowych
/// (korzystając z `assets/kontrolki.png` dla ESP/ASR oraz wektorowych symboli ISO).
class DashboardLightIcon extends StatelessWidget {
  final DashboardLightItem item;
  final double size;

  const DashboardLightIcon({
    super.key,
    required this.item,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final double radius = size * 0.24;

    if (item.useAssetKontrolki) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.08),
        decoration: BoxDecoration(
          color: const Color(0xFF0E131B),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: item.iconColor.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius * 0.72),
          child: Image.asset(
            'assets/kontrolki.png',
            fit: BoxFit.contain,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0E131B),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: item.iconColor.withValues(alpha: 0.42),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: item.iconColor.withValues(alpha: 0.22),
            blurRadius: 10,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _DashboardSymbolPainter(
          symbol: item.symbol,
          color: item.iconColor,
        ),
      ),
    );
  }
}

class _DashboardSymbolPainter extends CustomPainter {
  final DashboardLightSymbol symbol;
  final Color color;

  const _DashboardSymbolPainter({
    required this.symbol,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.056
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    switch (symbol) {
      case DashboardLightSymbol.oilPressure:
        // Oliwiarka z kroplą oleju
        final body = Path()
          ..moveTo(s * 0.22, s * 0.50)
          ..lineTo(s * 0.22, s * 0.66)
          ..lineTo(s * 0.58, s * 0.66)
          ..lineTo(s * 0.76, s * 0.45)
          ..lineTo(s * 0.52, s * 0.48)
          ..lineTo(s * 0.48, s * 0.44)
          ..lineTo(s * 0.28, s * 0.44)
          ..close();
        canvas.drawPath(body, stroke);
        // Uchwyt i korek górny
        canvas.drawArc(
          Rect.fromLTWH(s * 0.14, s * 0.44, s * 0.12, s * 0.14),
          math.pi * 0.5,
          math.pi * 1.1,
          false,
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.38, s * 0.36),
          Offset(s * 0.38, s * 0.44),
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.31, s * 0.36),
          Offset(s * 0.45, s * 0.36),
          stroke,
        );
        // Kropla oleju
        final drop = Path()
          ..moveTo(s * 0.80, s * 0.52)
          ..quadraticBezierTo(s * 0.87, s * 0.63, s * 0.80, s * 0.69)
          ..quadraticBezierTo(s * 0.73, s * 0.63, s * 0.80, s * 0.52);
        canvas.drawPath(drop, fill);

      case DashboardLightSymbol.brakeSystem:
        // Okrąg hamulcowy (!) w nawiasach szczęk
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.23, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.5, s * 0.5), radius: s * 0.33),
          math.pi * 0.72,
          math.pi * 0.56,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.5, s * 0.5), radius: s * 0.33),
          -math.pi * 0.28,
          math.pi * 0.56,
          false,
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.5, s * 0.38),
          Offset(s * 0.5, s * 0.53),
          stroke,
        );
        canvas.drawCircle(Offset(s * 0.5, s * 0.61), s * 0.032, fill);

      case DashboardLightSymbol.batteryCharging:
        // Obudowa akumulatora z klemami - / +
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(s * 0.5, s * 0.54),
              width: s * 0.58,
              height: s * 0.42,
            ),
            Radius.circular(s * 0.06),
          ),
          stroke,
        );
        canvas.drawLine(Offset(s * 0.29, s * 0.33), Offset(s * 0.37, s * 0.33), stroke);
        canvas.drawLine(Offset(s * 0.63, s * 0.33), Offset(s * 0.71, s * 0.33), stroke);
        // Minus
        canvas.drawLine(Offset(s * 0.31, s * 0.54), Offset(s * 0.41, s * 0.54), stroke);
        // Plus
        canvas.drawLine(Offset(s * 0.59, s * 0.54), Offset(s * 0.69, s * 0.54), stroke);
        canvas.drawLine(Offset(s * 0.64, s * 0.49), Offset(s * 0.64, s * 0.59), stroke);

      case DashboardLightSymbol.coolantTemp:
        // Termometr pionowy + fale płynu
        canvas.drawLine(Offset(s * 0.5, s * 0.22), Offset(s * 0.5, s * 0.56), stroke);
        canvas.drawCircle(Offset(s * 0.5, s * 0.58), s * 0.065, fill);
        for (int i = 0; i < 3; i++) {
          final dy = s * (0.28 + i * 0.08);
          canvas.drawLine(Offset(s * 0.5, dy), Offset(s * 0.62, dy), stroke);
        }
        for (final y in <double>[s * 0.70, s * 0.80]) {
          final wave = Path()
            ..moveTo(s * 0.24, y)
            ..quadraticBezierTo(s * 0.37, y - s * 0.06, s * 0.50, y)
            ..quadraticBezierTo(s * 0.63, y + s * 0.06, s * 0.76, y);
          canvas.drawPath(wave, stroke);
        }

      case DashboardLightSymbol.airbag:
        // Kierowca + okrągła poduszka przed nim
        canvas.drawCircle(Offset(s * 0.64, s * 0.27), s * 0.065, fill);
        canvas.drawLine(Offset(s * 0.62, s * 0.36), Offset(s * 0.50, s * 0.68), stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.68), Offset(s * 0.30, s * 0.68), stroke);
        canvas.drawCircle(Offset(s * 0.36, s * 0.46), s * 0.14, fill);

      case DashboardLightSymbol.seatbelt:
        // Osoba przypięta ukośnym pasem
        canvas.drawCircle(Offset(s * 0.50, s * 0.26), s * 0.068, fill);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(s * 0.50, s * 0.56),
              width: s * 0.28,
              height: s * 0.36,
            ),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.34, s * 0.36),
          Offset(s * 0.66, s * 0.74),
          Paint()
            ..color = color
            ..strokeWidth = s * 0.075
            ..strokeCap = StrokeCap.round,
        );

      case DashboardLightSymbol.checkEngine:
        // Kontur bloku silnika
        final eng = Path()
          ..moveTo(s * 0.28, s * 0.38)
          ..lineTo(s * 0.66, s * 0.38)
          ..lineTo(s * 0.74, s * 0.46)
          ..lineTo(s * 0.74, s * 0.68)
          ..lineTo(s * 0.36, s * 0.68)
          ..lineTo(s * 0.28, s * 0.58)
          ..close();
        canvas.drawPath(eng, stroke);
        canvas.drawLine(Offset(s * 0.46, s * 0.28), Offset(s * 0.46, s * 0.38), stroke);
        canvas.drawLine(Offset(s * 0.38, s * 0.28), Offset(s * 0.54, s * 0.28), stroke);
        canvas.drawLine(Offset(s * 0.20, s * 0.42), Offset(s * 0.20, s * 0.60), stroke);
        canvas.drawLine(Offset(s * 0.20, s * 0.50), Offset(s * 0.28, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.74, s * 0.56), Offset(s * 0.82, s * 0.56), stroke);

      case DashboardLightSymbol.abs:
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.24, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.5, s * 0.5), radius: s * 0.34),
          math.pi * 0.72,
          math.pi * 0.56,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.5, s * 0.5), radius: s * 0.34),
          -math.pi * 0.28,
          math.pi * 0.56,
          false,
          stroke,
        );
        _paintCenterText(canvas, size, 'ABS', s * 0.19);

      case DashboardLightSymbol.esp:
        // Fallback wektorowy gdyby nie użyto zasobu PNG
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(s * 0.5, s * 0.36), width: s * 0.36, height: s * 0.20),
            Radius.circular(s * 0.05),
          ),
          fill,
        );
        final skidL = Path()
          ..moveTo(s * 0.40, s * 0.54)
          ..quadraticBezierTo(s * 0.30, s * 0.64, s * 0.42, s * 0.76);
        final skidR = Path()
          ..moveTo(s * 0.60, s * 0.54)
          ..quadraticBezierTo(s * 0.50, s * 0.64, s * 0.62, s * 0.76);
        canvas.drawPath(skidL, stroke);
        canvas.drawPath(skidR, stroke);

      case DashboardLightSymbol.lowFuel:
        // Dystrybutor paliwa
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.28, s * 0.24, s * 0.34, s * 0.52),
            Radius.circular(s * 0.05),
          ),
          stroke,
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.34, s * 0.31, s * 0.22, s * 0.16),
          fill,
        );
        final hose = Path()
          ..moveTo(s * 0.62, s * 0.44)
          ..lineTo(s * 0.72, s * 0.44)
          ..lineTo(s * 0.72, s * 0.68)
          ..quadraticBezierTo(s * 0.64, s * 0.72, s * 0.62, s * 0.62);
        canvas.drawPath(hose, stroke);

      case DashboardLightSymbol.tpms:
        // Przekrój opony z wykrzyknikiem (!)
        final tire = Path()
          ..moveTo(s * 0.34, s * 0.26)
          ..quadraticBezierTo(s * 0.20, s * 0.44, s * 0.28, s * 0.68)
          ..lineTo(s * 0.72, s * 0.68)
          ..quadraticBezierTo(s * 0.80, s * 0.44, s * 0.66, s * 0.26);
        canvas.drawPath(tire, stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.32), Offset(s * 0.50, s * 0.48), stroke);
        canvas.drawCircle(Offset(s * 0.50, s * 0.58), s * 0.032, fill);

      case DashboardLightSymbol.glowPlugs:
        // Podwójna spirala świec żarowych
        final coil = Path()
          ..moveTo(s * 0.20, s * 0.54)
          ..lineTo(s * 0.34, s * 0.54)
          ..quadraticBezierTo(s * 0.46, s * 0.34, s * 0.42, s * 0.54)
          ..quadraticBezierTo(s * 0.50, s * 0.70, s * 0.54, s * 0.54)
          ..quadraticBezierTo(s * 0.62, s * 0.34, s * 0.60, s * 0.54)
          ..lineTo(s * 0.80, s * 0.54);
        canvas.drawPath(coil, stroke);

      case DashboardLightSymbol.rearFogLight:
        _drawLampBody(canvas, size, stroke, fill, faceRight: true);
        // Proste promienie + falista pionowa kreska przeciwmgłowa
        for (final dy in <double>[s * 0.38, s * 0.50, s * 0.62]) {
          canvas.drawLine(Offset(s * 0.56, dy), Offset(s * 0.78, dy), stroke);
        }
        final fogWave = Path()
          ..moveTo(s * 0.67, s * 0.30)
          ..quadraticBezierTo(s * 0.62, s * 0.42, s * 0.67, s * 0.50)
          ..quadraticBezierTo(s * 0.72, s * 0.58, s * 0.67, s * 0.70);
        canvas.drawPath(fogWave, stroke);

      case DashboardLightSymbol.lowBeam:
        _drawLampBody(canvas, size, stroke, fill, faceRight: false);
        for (final dy in <double>[s * 0.38, s * 0.50, s * 0.62]) {
          canvas.drawLine(
            Offset(s * 0.42, dy),
            Offset(s * 0.22, dy + s * 0.09),
            stroke,
          );
        }

      case DashboardLightSymbol.positionLights:
        // Dwie małe lampki zwrócone w przeciwne strony
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.40, s * 0.50), radius: s * 0.14),
          math.pi * 0.5,
          math.pi,
          true,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(s * 0.60, s * 0.50), radius: s * 0.14),
          -math.pi * 0.5,
          math.pi,
          true,
          stroke,
        );
        for (final dy in <double>[s * 0.40, s * 0.50, s * 0.60]) {
          canvas.drawLine(Offset(s * 0.22, dy), Offset(s * 0.14, dy), stroke);
          canvas.drawLine(Offset(s * 0.78, dy), Offset(s * 0.86, dy), stroke);
        }

      case DashboardLightSymbol.highBeam:
        _drawLampBody(canvas, size, stroke, fill, faceRight: false);
        for (final dy in <double>[s * 0.38, s * 0.50, s * 0.62]) {
          canvas.drawLine(Offset(s * 0.42, dy), Offset(s * 0.18, dy), stroke);
        }

      case DashboardLightSymbol.indicators:
        // Strzałki kierunkowskazów < >
        final leftArrow = Path()
          ..moveTo(s * 0.42, s * 0.36)
          ..lineTo(s * 0.20, s * 0.50)
          ..lineTo(s * 0.42, s * 0.64)
          ..close();
        final rightArrow = Path()
          ..moveTo(s * 0.58, s * 0.36)
          ..lineTo(s * 0.80, s * 0.50)
          ..lineTo(s * 0.58, s * 0.64)
          ..close();
        canvas.drawPath(leftArrow, fill);
        canvas.drawPath(rightArrow, fill);

      case DashboardLightSymbol.frontFogLights:
        _drawLampBody(canvas, size, stroke, fill, faceRight: false);
        for (final dy in <double>[s * 0.38, s * 0.50, s * 0.62]) {
          canvas.drawLine(
            Offset(s * 0.42, dy),
            Offset(s * 0.22, dy + s * 0.09),
            stroke,
          );
        }
        final fogWave = Path()
          ..moveTo(s * 0.31, s * 0.32)
          ..quadraticBezierTo(s * 0.26, s * 0.44, s * 0.31, s * 0.52)
          ..quadraticBezierTo(s * 0.36, s * 0.60, s * 0.31, s * 0.72);
        canvas.drawPath(fogWave, stroke);
    }
  }

  void _drawLampBody(
    Canvas canvas,
    Size size,
    Paint stroke,
    Paint fill, {
    required bool faceRight,
  }) {
    final s = size.width;
    if (faceRight) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(s * 0.44, s * 0.50), radius: s * 0.17),
        math.pi * 0.5,
        math.pi,
        true,
        stroke,
      );
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(s * 0.56, s * 0.50), radius: s * 0.17),
        -math.pi * 0.5,
        math.pi,
        true,
        stroke,
      );
    }
  }

  void _paintCenterText(
    Canvas canvas,
    Size size,
    String text,
    double fontSize,
  ) {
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
    tp.paint(
      canvas,
      Offset(
        (size.width - tp.width) / 2,
        (size.height - tp.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _DashboardSymbolPainter oldDelegate) {
    return oldDelegate.symbol != symbol || oldDelegate.color != color;
  }
}
