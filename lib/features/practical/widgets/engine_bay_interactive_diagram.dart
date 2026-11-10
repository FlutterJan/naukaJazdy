import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Interaktywny schemat komory silnika z 5 punktami dotykowymi (Hotspots)
/// dostosowany położeniem do wybranego modelu samochodu egzaminacyjnego WORD.
class EngineBayInteractiveDiagram extends StatelessWidget {
  final ExamCarModel carModel;
  final EngineBayHotspotId? selectedHotspot;
  final ValueChanged<EngineBayHotspotSpec> onHotspotTap;

  const EngineBayInteractiveDiagram({
    super.key,
    required this.carModel,
    required this.selectedHotspot,
    required this.onHotspotTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final hotspots = hotspotsForCarModel(carModel);

    return AspectRatio(
      aspectRatio: 1.12,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                CustomPaint(
                  size: size,
                  painter: _EngineBayBlueprintPainter(
                    carModel: carModel,
                    hotspots: hotspots,
                    selectedHotspot: selectedHotspot,
                    isDark: isDark,
                    borderColor: colors.border,
                  ),
                ),
                // Etykiety orientacyjne ułatwiające zachowanie właściwej strony auta
                Positioned(
                  top: 8,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: _BayOrientationPill(
                          label: T.t('Podszybie • Str. pasażera'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: _BayOrientationPill(
                          label: T.t('Str. kierowcy ↗'),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _BayOrientationPill(
                      label: T.tf(
                        '{car} • Przód (chłodnica)',
                        {'car': carModel.displayName},
                      ),
                    ),
                  ),
                ),
                // Interaktywne przyciski dotykowe 1..5 (Hotspots)
                for (final spec in hotspots)
                  _buildHotspotButton(
                    size: size,
                    spec: spec,
                    isSelected: spec.id == selectedHotspot,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHotspotButton({
    required Size size,
    required EngineBayHotspotSpec spec,
    required bool isSelected,
  }) {
    const double buttonSize = 44.0;
    final double left = (spec.normalizedPos.dx * size.width - buttonSize / 2)
        .clamp(6.0, size.width - buttonSize - 6.0);
    final double top = (spec.normalizedPos.dy * size.height - buttonSize / 2)
        .clamp(28.0, size.height - buttonSize - 28.0);

    return Positioned(
      left: left,
      top: top,
      width: buttonSize,
      height: buttonSize,
      child: Semantics(
        button: true,
        label: '${spec.id.number}. ${T.t(spec.id.title)}',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            key: Key('engine_hotspot_${spec.id.name}'),
            customBorder: const CircleBorder(),
            onTap: () => onHotspotTap(spec),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? spec.id.accentColor
                    : spec.id.accentColor.withValues(alpha: 0.90),
                border: Border.all(
                  color: isSelected ? Colors.white : Colors.white70,
                  width: isSelected ? 3.2 : 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: spec.id.accentColor
                        .withValues(alpha: isSelected ? 0.55 : 0.30),
                    blurRadius: isSelected ? 14 : 6,
                    spreadRadius: isSelected ? 2 : 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${spec.id.number}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BayOrientationPill extends StatelessWidget {
  final String label;

  const _BayOrientationPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: AppTypography.labelSmall.copyWith(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _EngineBayBlueprintPainter extends CustomPainter {
  final ExamCarModel carModel;
  final List<EngineBayHotspotSpec> hotspots;
  final EngineBayHotspotId? selectedHotspot;
  final bool isDark;
  final Color borderColor;

  const _EngineBayBlueprintPainter({
    required this.carModel,
    required this.hotspots,
    required this.selectedHotspot,
    required this.isDark,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Tło komory silnika
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..color = isDark ? const Color(0xFF131820) : const Color(0xFF1E242E),
    );

    // 2. Zarys błotników, pasa przedniego i ściany grodziowej
    final chassisRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.11, w * 0.88, h * 0.78),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      chassisRect,
      Paint()..color = const Color(0xFF28303D),
    );
    canvas.drawRRect(
      chassisRect,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Pas przedni i reflektory (dół schematu)
    final headlightPaint = Paint()
      ..color = const Color(0xFFFEF08A).withValues(alpha: 0.35);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.10, h * 0.82, w * 0.14, h * 0.05),
        const Radius.circular(8),
      ),
      headlightPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.76, h * 0.82, w * 0.14, h * 0.05),
        const Radius.circular(8),
      ),
      headlightPaint,
    );
    // Atrapa chłodnicy
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.32, h * 0.83, w * 0.36, h * 0.045),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );

    // 3. Główny blok silnika i pokrywa zaworów w centrum
    final engineRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.48, h * 0.49),
        width: w * 0.28,
        height: h * 0.28,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      engineRect,
      Paint()..color = const Color(0xFF3A4352),
    );
    canvas.drawRRect(
      engineRect,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Żeberka pokrywy zaworów
    final ribPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 2;
    for (int i = -2; i <= 2; i++) {
      final y = h * 0.48 + i * (h * 0.032);
      canvas.drawLine(Offset(w * 0.37, y), Offset(w * 0.59, y), ribPaint);
    }

    // 4. Akumulator (po stronie kierowcy w większości analizowanych modeli)
    final double batteryX = carModel == ExamCarModel.suzukiSwift ? 0.65 : 0.68;
    const double batteryY = 0.43;
    final batteryRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * batteryX, h * batteryY),
        width: w * 0.14,
        height: h * 0.12,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(batteryRect, Paint()..color = const Color(0xFF111827));
    canvas.drawRRect(
      batteryRect,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawCircle(
      Offset(w * (batteryX - 0.035), h * batteryY),
      3.5,
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawCircle(
      Offset(w * (batteryX + 0.035), h * batteryY),
      3.5,
      Paint()..color = const Color(0xFF3B82F6),
    );

    // 5. Zarysy zbiorniczków pod punktami dotykowymi
    for (final spec in hotspots) {
      final center = Offset(
        spec.normalizedPos.dx * w,
        spec.normalizedPos.dy * h,
      );
      if (spec.id != EngineBayHotspotId.horn &&
          spec.id != EngineBayHotspotId.engineOil) {
        canvas.drawCircle(
          center,
          w * 0.068,
          Paint()
            ..color = spec.id.accentColor.withValues(alpha: 0.20),
        );
        canvas.drawCircle(
          center,
          w * 0.068,
          Paint()
            ..color = spec.id.accentColor.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      if (spec.id == selectedHotspot) {
        canvas.drawCircle(
          center,
          w * 0.095,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.16),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EngineBayBlueprintPainter oldDelegate) {
    return oldDelegate.carModel != carModel ||
        oldDelegate.selectedHotspot != selectedHotspot ||
        oldDelegate.isDark != isDark;
  }
}
