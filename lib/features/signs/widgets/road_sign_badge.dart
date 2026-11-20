import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Wektorowy generator polskich tarcz znaków drogowych z obsługą
/// `CachedNetworkImage` oraz automatycznym fallbackiem do rysowania wektorowego.
class RoadSignBadge extends StatelessWidget {
  final String code;
  final String? category;
  final String? svgOrIconType;
  final String? imageUrl;
  final double size;
  final bool showCodeLabel;

  const RoadSignBadge({
    super.key,
    required this.code,
    this.category,
    this.svgOrIconType,
    this.imageUrl,
    this.size = 76,
    this.showCodeLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final int decodeWidthPx =
        (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(64, 512);
    final Widget shield = ExcludeSemantics(
      child: _buildShieldOrImage(decodeWidthPx: decodeWidthPx),
    );
    if (!showCodeLabel) {
      return SizedBox(width: size, height: size, child: shield);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Center(child: shield),
        ),
        const SizedBox(height: 6),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: (size * 0.12).clamp(6.0, 12.0),
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2937),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            code,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: (size * 0.16).clamp(10.0, 15.0),
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShieldOrImage({required int decodeWidthPx}) {
    final Widget vectorShield = _VectorRoadSignShield(
      code: code,
      category: category ?? _inferCategory(code),
      svgOrIconType: svgOrIconType ?? '',
      size: size,
    );

    final String url = imageUrl?.trim() ?? '';
    if (url.isEmpty) {
      return vectorShield;
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        width: size,
        height: size,
        cacheWidth: decodeWidthPx,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => vectorShield,
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      memCacheWidth: decodeWidthPx,
      fit: BoxFit.contain,
      placeholder: (_, __) => vectorShield,
      errorWidget: (_, __, ___) => vectorShield,
    );
  }

  static String _inferCategory(String code) {
    final upper = code.trim().toUpperCase();
    if (upper.startsWith('AT-')) return 'additional';
    if (upper.startsWith('BT-')) return 'additional';
    if (upper.startsWith('G-')) return 'additional';
    if (upper.startsWith('A-')) return 'warning';
    if (upper.startsWith('B-')) return 'prohibition';
    if (upper.startsWith('C-')) return 'mandatory';
    if (upper.startsWith('D-')) return 'information';
    if (upper.startsWith('E-')) return 'direction';
    if (upper.startsWith('F-')) return 'complementary';
    if (upper.startsWith('T-')) return 'plates';
    if (upper.startsWith('P-')) return 'horizontal';
    if (upper.startsWith('S')) return 'traffic_lights';
    return 'information';
  }
}

class _SignColors {
  static const Color yellow = Color(0xFFFFD000);
  static const Color red = Color(0xFFD61F26);
  static const Color blue = Color(0xFF0055A4);
  static const Color green = Color(0xFF007A3D);
  static const Color brown = Color(0xFF7A4B2A);
  static const Color dark = Color(0xFF1A1D21);
  static const Color asphalt = Color(0xFF2B3036);
}

class _VectorRoadSignShield extends StatelessWidget {
  final String code;
  final String category;
  final String svgOrIconType;
  final double size;

  const _VectorRoadSignShield({
    required this.code,
    required this.category,
    required this.svgOrIconType,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final String upper = code.trim().toUpperCase();

    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size.square(size),
          painter: _RoadSignCanvasPainter(
            code: upper,
            category: category,
            iconType: svgOrIconType,
          ),
        ),
        _buildCenterGlyph(upper),
      ],
    );
  }

  Widget _buildCenterGlyph(String upper) {
    // Znaki mające dedykowaną grafikę w CustomPaint nie potrzebują nakładki ikony.
    if (_usesPureCanvasDrawing(upper)) {
      return const SizedBox.shrink();
    }

    final double glyphSize = size * 0.36;
    final Color color = _glyphColor(upper);

    // Znak B-33 (Ograniczenie prędkości) i C-14 / BT-1
    if (upper == 'B-33' || upper == 'B-43') {
      return _centerText(
        '50',
        size * (upper == 'B-43' ? 0.22 : 0.30),
        _SignColors.dark,
        offset: upper == 'B-43' ? Offset(0, size * 0.08) : Offset.zero,
      );
    }
    if (upper == 'B-34' || upper == 'B-44') {
      return _centerText(
        '50',
        size * (upper == 'B-44' ? 0.22 : 0.28),
        Colors.black38,
        offset: upper == 'B-44' ? Offset(0, size * 0.08) : Offset.zero,
      );
    }
    if (upper == 'C-14' || upper == 'C-15') {
      return _centerText('30', size * 0.29, Colors.white);
    }
    if (upper == 'BT-1' || upper == 'BT-2') {
      return _centerText(
        '20',
        size * 0.28,
        upper == 'BT-1' ? _SignColors.dark : Colors.black38,
      );
    }
    if (upper == 'B-15') return _centerText('2,5m', size * 0.22, _SignColors.dark);
    if (upper == 'B-16') return _centerText('3,5m', size * 0.22, _SignColors.dark);
    if (upper == 'B-17') return _centerText('10m', size * 0.22, _SignColors.dark);
    if (upper == 'B-18') return _centerText('10t', size * 0.24, _SignColors.dark);
    if (upper == 'B-19') return _centerText('8t', size * 0.25, _SignColors.dark);
    if (upper == 'B-20') {
      return _centerText('STOP', size * 0.24, Colors.white, bold: true);
    }
    if (upper == 'D-18' || upper == 'D-18A' || upper == 'D-18B') {
      return _centerText(
        'P',
        size * 0.44,
        Colors.white,
        offset: upper == 'D-18B' ? Offset(0, size * 0.06) : Offset.zero,
      );
    }
    if (upper == 'D-34') return _centerText('i', size * 0.44, _SignColors.blue);
    if (upper == 'D-39') return _centerText('50\n90', size * 0.19, _SignColors.dark);
    if (upper == 'E-15A') return _centerText('94', size * 0.27, Colors.white);
    if (upper == 'E-15B') return _centerText('395', size * 0.25, _SignColors.dark);
    if (upper == 'E-15C') return _centerText('A4', size * 0.27, Colors.white);
    if (upper == 'E-15D') return _centerText('S8', size * 0.27, Colors.white);
    if (upper == 'E-16') return _centerText('E40', size * 0.25, Colors.white);
    if (upper == 'T-1' || upper == 'T-1A' || upper == 'T-21') {
      return _centerText('200 m', size * 0.19, _SignColors.dark);
    }
    if (upper == 'T-1B') {
      return _centerText('500 m', size * 0.19, _SignColors.dark);
    }
    if (upper == 'T-2' || upper == 'T-20') {
      return _centerText(T.t('↑ 2 km ↑'), size * 0.15, _SignColors.dark);
    }
    if (upper == 'T-3' || upper == 'T-3A') {
      return _centerText('KONIEC', size * 0.16, _SignColors.dark);
    }
    if (upper == 'T-4') {
      return _centerText(T.t('3 zakręty'), size * 0.14, _SignColors.dark);
    }
    if (upper == 'T-9') {
      return _centerText('10%', size * 0.20, _SignColors.dark);
    }
    if (upper == 'T-24') {
      return Icon(Icons.local_shipping, size: glyphSize * 0.72, color: _SignColors.dark);
    }
    if (upper == 'T-28' || upper == 'T-28A' || upper == 'T-34') {
      return Icon(Icons.credit_card, size: glyphSize * 0.72, color: _SignColors.dark);
    }
    if (upper == 'P-16') {
      return _centerText('STOP', size * 0.22, Colors.white);
    }
    if (upper == 'P-22') {
      return _centerText('BUS', size * 0.22, Colors.white);
    }

    final IconData? icon = _resolveIcon(upper, svgOrIconType);
    if (icon == null) {
      return _centerText(upper, size * 0.18, color);
    }

    final double yOffset = (category == 'warning' && upper != 'A-7')
        ? size * 0.10
        : (upper == 'D-44' || upper == 'D-52' || upper == 'D-54')
            ? size * 0.05
            : 0;

    return Transform.translate(
      offset: Offset(0, yOffset),
      child: Icon(
        icon,
        size: glyphSize * (category == 'warning' ? 0.72 : 0.90),
        color: color,
      ),
    );
  }

  Widget _centerText(
    String text,
    double fontSize,
    Color color, {
    Offset offset = Offset.zero,
    bool bold = true,
  }) {
    return Transform.translate(
      offset: offset,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          height: 1.05,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Color _glyphColor(String upper) {
    if (category == 'warning' ||
        category == 'prohibition' ||
        category == 'plates' ||
        upper == 'D-42' ||
        upper == 'D-43' ||
        upper.startsWith('AT-') ||
        upper.startsWith('BT-')) {
      return _SignColors.dark;
    }
    if (category == 'direction' &&
        (upper == 'E-5' ||
            upper == 'E-6' ||
            upper == 'E-6A' ||
            upper == 'E-6B' ||
            upper == 'E-6C' ||
            upper == 'E-7' ||
            upper == 'E-8' ||
            upper == 'E-9' ||
            upper == 'E-11' ||
            upper == 'E-12' ||
            upper == 'E-12A' ||
            upper == 'E-21')) {
      return _SignColors.dark;
    }
    if (category == 'complementary' &&
        (upper == 'F-5' ||
            upper == 'F-6' ||
            upper == 'F-7' ||
            upper == 'F-8' ||
            upper == 'F-9' ||
            upper == 'F-21' ||
            upper == 'F-22')) {
      return _SignColors.dark;
    }
    return Colors.white;
  }

  static bool _usesPureCanvasDrawing(String upper) {
    const pureCanvasCodes = <String>{
      // Warning geometry
      'A-1', 'A-2', 'A-3', 'A-4', 'A-5', 'A-6A', 'A-6B', 'A-6C', 'A-6D', 'A-6E',
      'A-7', 'A-8', 'A-11', 'A-11A', 'A-12A', 'A-12B', 'A-12C', 'A-20', 'A-29', 'A-30',
      // Prohibition geometry
      'B-1', 'B-2', 'B-21', 'B-22', 'B-23', 'B-24', 'B-31', 'B-35', 'B-36',
      'B-37', 'B-38', 'B-42',
      // Mandatory geometry
      'C-1', 'C-2', 'C-3', 'C-4', 'C-5', 'C-6', 'C-7', 'C-8', 'C-9', 'C-10',
      'C-11', 'C-12',
      // Information geometry
      'D-1', 'D-2', 'D-3', 'D-4A', 'D-4B', 'D-5', 'D-13', 'D-13A', 'D-14',
      // Complementary geometry
      'F-10', 'F-11', 'F-14A', 'F-14B', 'F-14C', 'F-15', 'F-16', 'F-17',
      // Plates geometry
      'T-6A', 'T-6B', 'T-6C', 'T-6D', 'T-7', 'T-25A', 'T-25B', 'T-25C',
      // Horizontal road markings
      'P-1', 'P-2', 'P-3', 'P-4', 'P-5', 'P-6', 'P-7A', 'P-7B', 'P-7C', 'P-7D',
      'P-8A', 'P-8B', 'P-8C', 'P-9', 'P-10', 'P-11', 'P-12', 'P-13', 'P-14',
      'P-15', 'P-17', 'P-18', 'P-19', 'P-20', 'P-21', 'P-25',
      // Traffic lights
      'S-1', 'S-1A', 'S-2', 'S-3', 'S-4', 'S-5', 'S-6', 'S-7', 'SB', 'ST',
      // Additional beacons & crosses
      'G-1A', 'G-1B', 'G-1C', 'G-1D', 'G-1E', 'G-1F', 'G-3', 'G-4',
    };
    return pureCanvasCodes.contains(upper);
  }

  IconData? _resolveIcon(String upper, String type) {
    if (type.contains('rail') || upper == 'A-9' || upper == 'A-10') {
      return Icons.directions_railway;
    }
    if (type.contains('roadworks')) return Icons.construction;
    if (type.contains('slippery')) return Icons.directions_car;
    if (type.contains('pedestrian') || type == 'p_pedestrian') {
      return Icons.directions_walk;
    }
    if (type.contains('children') || type == 'plate_t27') {
      return Icons.escalator_warning;
    }
    if (type.contains('cattle') || type.contains('deer')) {
      return Icons.pets;
    }
    if (type.contains('wind')) return Icons.air;
    if (type.contains('tram') || upper.startsWith('AT-')) return Icons.tram;
    if (type.contains('steep') || type.contains('rocks')) {
      return Icons.terrain;
    }
    if (type.contains('cyclist') ||
        type.contains('bike') ||
        type.contains('t22') ||
        type == 'p_bike' ||
        type == 'p_bike_arrow') {
      return Icons.directions_bike;
    }
    if (type.contains('airport')) return Icons.flight;
    if (type.contains('river') || type.contains('ferry') || type.contains('anchor')) {
      return Icons.directions_boat;
    }
    if (type.contains('gravel')) return Icons.grain;
    if (type.contains('ice')) return Icons.ac_unit;
    if (type.contains('jam') || type.contains('accident') || type.contains('t14')) {
      return Icons.car_crash;
    }
    if (type.contains('drawbridge')) return Icons.water;
    if (type.contains('verge') || type.contains('t12') || type.contains('t13')) {
      return Icons.warning_amber_rounded;
    }
    if (type.contains('no_cars')) return Icons.directions_car;
    if (type.contains('bus') || type.contains('trolley') || type == 'plate_t23f') {
      return Icons.directions_bus;
    }
    if (type.contains('motorcycle') || type.contains('moped') || type == 'plate_t23a') {
      return Icons.two_wheeler;
    }
    if (type.contains('truck') || type.contains('hazmat') || type.contains('t23')) {
      return Icons.local_shipping;
    }
    if (type.contains('tractor')) return Icons.agriculture;
    if (type.contains('horn')) return Icons.volume_off;
    if (type.contains('explosives')) return Icons.local_fire_department;
    if (type.contains('water_pollutant')) return Icons.water_drop;
    if (type.contains('snow_chains')) return Icons.ac_unit;
    if (type.contains('hospital') || type.contains('first_aid')) {
      return Icons.local_hospital;
    }
    if (type.contains('police')) return Icons.local_police;
    if (type.contains('fuel')) return Icons.local_gas_station;
    if (type.contains('phone') || type == 'plate_t33') return Icons.phone;
    if (type.contains('post')) return Icons.mail;
    if (type.contains('wrench') || type.contains('tyre')) return Icons.build;
    if (type.contains('car_wash')) return Icons.local_car_wash;
    if (type.contains('wc')) return Icons.wc;
    if (type.contains('shower')) return Icons.shower;
    if (type.contains('cafe')) return Icons.local_cafe;
    if (type.contains('restaurant')) return Icons.restaurant;
    if (type.contains('hotel') || type.contains('hostel')) return Icons.hotel;
    if (type.contains('camping') || type.contains('tent') || type.contains('caravan')) {
      return Icons.holiday_village;
    }
    if (type.contains('taxi')) return Icons.local_taxi;
    if (type.contains('tunnel')) return Icons.subway;
    if (type.contains('speed_cam')) return Icons.camera_alt;
    if (type.contains('motorway') || type.contains('expressway')) {
      return Icons.add_road;
    }
    if (type.contains('living_zone')) return Icons.home;
    if (type.contains('built_up')) return Icons.location_city;
    if (type.contains('disabled') || type == 'plate_t29' || type == 'p_disabled') {
      return Icons.accessible;
    }
    if (type.contains('g2')) return Icons.bolt;
    if (type.contains('museum') || type.contains('monument')) {
      return Icons.museum;
    }
    if (type.contains('nature')) return Icons.park;
    if (type.contains('viewpoint')) return Icons.photo_camera;
    if (type.contains('beach')) return Icons.beach_access;
    if (type.contains('train')) return Icons.train;
    if (type.contains('dir_') || type.contains('arrow') || type.contains('bypass')) {
      return Icons.turn_right;
    }
    if (type.contains('plate_') || type.contains('zone') || type.contains('place')) {
      return Icons.signpost;
    }
    return Icons.signpost_outlined;
  }
}

class _RoadSignCanvasPainter extends CustomPainter {
  final String code;
  final String category;
  final String iconType;

  const _RoadSignCanvasPainter({
    required this.code,
    required this.category,
    required this.iconType,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    if (category == 'warning' && !code.startsWith('AT-')) {
      _paintWarningTriangle(canvas, w, h);
      return;
    }
    if (category == 'prohibition' || code.startsWith('BT-')) {
      _paintProhibitionSign(canvas, w, h);
      return;
    }
    if (category == 'mandatory') {
      _paintMandatoryCircle(canvas, w, h);
      return;
    }
    if (category == 'horizontal') {
      _paintHorizontalMarking(canvas, w, h);
      return;
    }
    if (category == 'traffic_lights') {
      _paintTrafficLight(canvas, w, h);
      return;
    }
    if (category == 'additional') {
      _paintAdditionalSign(canvas, w, h);
      return;
    }
    if (category == 'plates') {
      _paintPlate(canvas, w, h);
      return;
    }
    _paintRectInfoOrDirection(canvas, w, h);
  }

  void _paintWarningTriangle(Canvas canvas, double w, double h) {
    final bool inverted = code == 'A-7';
    final Path tri = Path();
    if (inverted) {
      tri.moveTo(w * 0.08, h * 0.12);
      tri.lineTo(w * 0.92, h * 0.12);
      tri.lineTo(w * 0.50, h * 0.90);
      tri.close();
    } else {
      tri.moveTo(w * 0.50, h * 0.08);
      tri.lineTo(w * 0.92, h * 0.86);
      tri.lineTo(w * 0.08, h * 0.86);
      tri.close();
    }

    canvas.drawShadow(tri, Colors.black.withValues(alpha: 0.25), 3, false);

    final Paint fill = Paint()
      ..color = _SignColors.yellow
      ..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..color = _SignColors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.105
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(tri, fill);
    canvas.drawPath(tri, stroke);

    final Paint symbolPaint = Paint()
      ..color = _SignColors.dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (code) {
      case 'A-1':
      case 'A-2':
        final double dir = code == 'A-1' ? 1 : -1;
        final Path p = Path()
          ..moveTo(w * (0.50 - 0.10 * dir), h * 0.72)
          ..lineTo(w * (0.50 - 0.10 * dir), h * 0.55)
          ..quadraticBezierTo(
            w * (0.50 - 0.10 * dir),
            h * 0.44,
            w * (0.50 + 0.12 * dir),
            h * 0.44,
          );
        canvas.drawPath(p, symbolPaint);
        _drawArrowHead(
          canvas,
          Offset(w * (0.50 + 0.14 * dir), h * 0.44),
          dir > 0 ? 0 : math.pi,
          w * 0.09,
          _SignColors.dark,
        );
        break;
      case 'A-3':
      case 'A-4':
        final double dir = code == 'A-3' ? 1 : -1;
        final Path p = Path()
          ..moveTo(w * (0.50 - 0.08 * dir), h * 0.74)
          ..lineTo(w * (0.50 + 0.08 * dir), h * 0.57)
          ..lineTo(w * (0.50 - 0.06 * dir), h * 0.44)
          ..lineTo(w * (0.50 + 0.04 * dir), h * 0.35);
        canvas.drawPath(p, symbolPaint);
        break;
      case 'A-5':
        canvas.drawLine(Offset(w * 0.50, h * 0.38), Offset(w * 0.50, h * 0.74), symbolPaint);
        canvas.drawLine(Offset(w * 0.32, h * 0.56), Offset(w * 0.68, h * 0.56), symbolPaint);
        break;
      case 'A-6A':
      case 'A-6B':
      case 'A-6C':
      case 'A-6D':
      case 'A-6E':
        canvas.drawLine(
          Offset(w * 0.50, h * 0.36),
          Offset(w * 0.50, h * 0.74),
          symbolPaint..strokeWidth = w * 0.075,
        );
        final Paint thin = Paint()
          ..color = _SignColors.dark
          ..strokeWidth = w * 0.045
          ..strokeCap = StrokeCap.round;
        if (code == 'A-6A' || code == 'A-6B' || code == 'A-6D') {
          canvas.drawLine(Offset(w * 0.50, h * 0.56), Offset(w * 0.68, h * 0.56), thin);
        }
        if (code == 'A-6A' || code == 'A-6C' || code == 'A-6E') {
          canvas.drawLine(Offset(w * 0.32, h * 0.56), Offset(w * 0.50, h * 0.56), thin);
        }
        break;
      case 'A-8':
        final Rect arcRect = Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.57),
          width: w * 0.28,
          height: w * 0.28,
        );
        for (int i = 0; i < 3; i++) {
          final double start = i * (2 * math.pi / 3) + 0.2;
          canvas.drawArc(arcRect, start, 1.35, false, symbolPaint..strokeWidth = w * 0.05);
        }
        break;
      case 'A-11':
      case 'A-11A':
        final Path bump = Path()
          ..moveTo(w * 0.28, h * 0.68)
          ..lineTo(w * 0.40, h * 0.68)
          ..quadraticBezierTo(w * 0.50, h * 0.48, w * 0.60, h * 0.68)
          ..lineTo(w * 0.72, h * 0.68);
        canvas.drawPath(bump, symbolPaint..strokeWidth = w * 0.055);
        break;
      case 'A-12A':
      case 'A-12B':
      case 'A-12C':
        final Paint p = Paint()
          ..color = _SignColors.dark
          ..strokeWidth = w * 0.05
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        if (code != 'A-12B') {
          canvas.drawPath(
            Path()
              ..moveTo(w * 0.36, h * 0.73)
              ..lineTo(w * 0.36, h * 0.58)
              ..lineTo(w * 0.43, h * 0.50)
              ..lineTo(w * 0.43, h * 0.38),
            p,
          );
        } else {
          canvas.drawLine(Offset(w * 0.40, h * 0.73), Offset(w * 0.40, h * 0.38), p);
        }
        if (code != 'A-12C') {
          canvas.drawPath(
            Path()
              ..moveTo(w * 0.64, h * 0.73)
              ..lineTo(w * 0.64, h * 0.58)
              ..lineTo(w * 0.57, h * 0.50)
              ..lineTo(w * 0.57, h * 0.38),
            p,
          );
        } else {
          canvas.drawLine(Offset(w * 0.60, h * 0.73), Offset(w * 0.60, h * 0.38), p);
        }
        break;
      case 'A-20':
        _drawDoubleArrow(canvas, Offset(w * 0.42, h * 0.68), Offset(w * 0.42, h * 0.44), w * 0.045, _SignColors.dark);
        _drawDoubleArrow(canvas, Offset(w * 0.58, h * 0.44), Offset(w * 0.58, h * 0.68), w * 0.045, _SignColors.dark);
        break;
      case 'A-29':
        final Paint dot = Paint()..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(w * 0.50, h * 0.42), w * 0.05, dot..color = _SignColors.red);
        canvas.drawCircle(Offset(w * 0.50, h * 0.55), w * 0.05, dot..color = Colors.amber.shade700);
        canvas.drawCircle(Offset(w * 0.50, h * 0.68), w * 0.05, dot..color = _SignColors.green);
        break;
      case 'A-30':
        canvas.drawLine(Offset(w * 0.50, h * 0.39), Offset(w * 0.50, h * 0.59), symbolPaint);
        canvas.drawCircle(Offset(w * 0.50, h * 0.69), w * 0.04, Paint()..color = _SignColors.dark);
        break;
    }
  }

  void _paintProhibitionSign(Canvas canvas, double w, double h) {
    final Offset c = Offset(w / 2, h / 2);
    final double r = w * 0.43;

    if (code == 'B-20') {
      final Path oct = Path();
      for (int i = 0; i < 8; i++) {
        final double angle = (math.pi / 8) + i * (math.pi / 4);
        final Offset pt = Offset(c.dx + r * math.cos(angle), c.dy + r * math.sin(angle));
        if (i == 0) {
          oct.moveTo(pt.dx, pt.dy);
        } else {
          oct.lineTo(pt.dx, pt.dy);
        }
      }
      oct.close();
      canvas.drawShadow(oct, Colors.black.withValues(alpha: 0.25), 3, false);
      canvas.drawPath(oct, Paint()..color = _SignColors.red);
      canvas.drawPath(
        oct,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.04,
      );
      return;
    }

    if (code == 'B-39' || code == 'B-40' || code == 'B-43' || code == 'B-44') {
      final RRect zone = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.08, w * 0.76, h * 0.84),
        Radius.circular(w * 0.08),
      );
      canvas.drawRRect(zone, Paint()..color = Colors.white);
      canvas.drawRRect(
        zone,
        Paint()
          ..color = _SignColors.dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.03,
      );
      final Offset subCenter = Offset(w * 0.50, h * 0.58);
      final double subR = w * 0.23;
      canvas.drawCircle(
        subCenter,
        subR,
        Paint()
          ..color = (code == 'B-39') ? _SignColors.blue : Colors.white
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        subCenter,
        subR,
        Paint()
          ..color = (code == 'B-40' || code == 'B-44') ? Colors.black38 : _SignColors.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.055,
      );
      if (code == 'B-39') {
        canvas.drawLine(
          Offset(subCenter.dx - subR * 0.65, subCenter.dy - subR * 0.65),
          Offset(subCenter.dx + subR * 0.65, subCenter.dy + subR * 0.65),
          Paint()
            ..color = _SignColors.red
            ..strokeWidth = w * 0.055,
        );
      }
      if (code == 'B-40' || code == 'B-44') {
        _drawCancellationStripes(canvas, w, h, w * 0.22, h * 0.84, w * 0.78, h * 0.16);
      }
      return;
    }

    final Path circlePath = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.drawShadow(circlePath, Colors.black.withValues(alpha: 0.25), 3, false);

    if (code == 'B-2') {
      canvas.drawCircle(c, r, Paint()..color = _SignColors.red);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.45, height: r * 0.38),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white,
      );
      return;
    }

    final bool isEndSign = code == 'B-24' ||
        code == 'B-27' ||
        code == 'B-28' ||
        code == 'B-30' ||
        code == 'B-34' ||
        code == 'B-42' ||
        code == 'BT-2';

    final bool blueInterior =
        code == 'B-35' || code == 'B-36' || code == 'B-37' || code == 'B-38';

    canvas.drawCircle(
      c,
      r,
      Paint()..color = blueInterior ? _SignColors.blue : Colors.white,
    );
    canvas.drawCircle(
      c,
      r - w * 0.04,
      Paint()
        ..color = isEndSign ? Colors.black38 : _SignColors.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = isEndSign ? w * 0.04 : w * 0.105,
    );

    if (isEndSign) {
      _drawCancellationStripes(canvas, w, h, w * 0.24, h * 0.76, w * 0.76, h * 0.24);
      return;
    }

    if (blueInterior) {
      final Paint slash = Paint()
        ..color = _SignColors.red
        ..strokeWidth = w * 0.095
        ..strokeCap = StrokeCap.butt;
      canvas.drawLine(
        Offset(c.dx - r * 0.62, c.dy - r * 0.62),
        Offset(c.dx + r * 0.62, c.dy + r * 0.62),
        slash,
      );
      if (code == 'B-36') {
        canvas.drawLine(
          Offset(c.dx + r * 0.62, c.dy - r * 0.62),
          Offset(c.dx - r * 0.62, c.dy + r * 0.62),
          slash,
        );
      }
      return;
    }

    if (code == 'B-21' || code == 'B-22' || code == 'B-23') {
      final Paint black = Paint()
        ..color = _SignColors.dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.065
        ..strokeCap = StrokeCap.round;
      final Path arrow = Path();
      if (code == 'B-21') {
        arrow.moveTo(w * 0.62, h * 0.68);
        arrow.lineTo(w * 0.62, h * 0.44);
        arrow.lineTo(w * 0.36, h * 0.44);
      } else if (code == 'B-22') {
        arrow.moveTo(w * 0.38, h * 0.68);
        arrow.lineTo(w * 0.38, h * 0.44);
        arrow.lineTo(w * 0.64, h * 0.44);
      } else {
        arrow.moveTo(w * 0.62, h * 0.68);
        arrow.lineTo(w * 0.62, h * 0.44);
        arrow.arcToPoint(Offset(w * 0.38, h * 0.44), radius: Radius.circular(w * 0.12), clockwise: false);
        arrow.lineTo(w * 0.38, h * 0.62);
      }
      canvas.drawPath(arrow, black);
      canvas.drawLine(
        Offset(c.dx - r * 0.64, c.dy - r * 0.64),
        Offset(c.dx + r * 0.64, c.dy + r * 0.64),
        Paint()
          ..color = _SignColors.red
          ..strokeWidth = w * 0.075,
      );
    } else if (code == 'B-31') {
      _drawDoubleArrow(canvas, Offset(w * 0.38, h * 0.66), Offset(w * 0.38, h * 0.34), w * 0.055, _SignColors.red);
      _drawDoubleArrow(canvas, Offset(w * 0.62, h * 0.34), Offset(w * 0.62, h * 0.66), w * 0.055, _SignColors.dark);
    }
  }

  void _paintMandatoryCircle(Canvas canvas, double w, double h) {
    final Offset c = Offset(w / 2, h / 2);
    final double r = w * 0.43;

    final Path circlePath = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.drawShadow(circlePath, Colors.black.withValues(alpha: 0.22), 3, false);

    canvas.drawCircle(c, r, Paint()..color = _SignColors.blue);
    canvas.drawCircle(
      c,
      r - w * 0.03,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025,
    );

    final Paint whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (code) {
      case 'C-1':
      case 'C-2':
        _drawDoubleArrow(canvas, Offset(w * 0.30, h * 0.50), Offset(w * 0.70, h * 0.50), w * 0.07, Colors.white);
        break;
      case 'C-3':
      case 'C-4':
        _drawDoubleArrow(canvas, Offset(w * 0.70, h * 0.50), Offset(w * 0.30, h * 0.50), w * 0.07, Colors.white);
        break;
      case 'C-5':
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.70), Offset(w * 0.50, h * 0.30), w * 0.07, Colors.white);
        break;
      case 'C-6':
        _drawDoubleArrow(canvas, Offset(w * 0.42, h * 0.72), Offset(w * 0.42, h * 0.30), w * 0.06, Colors.white);
        _drawDoubleArrow(canvas, Offset(w * 0.42, h * 0.54), Offset(w * 0.70, h * 0.54), w * 0.06, Colors.white);
        break;
      case 'C-7':
        _drawDoubleArrow(canvas, Offset(w * 0.58, h * 0.72), Offset(w * 0.58, h * 0.30), w * 0.06, Colors.white);
        _drawDoubleArrow(canvas, Offset(w * 0.58, h * 0.54), Offset(w * 0.30, h * 0.54), w * 0.06, Colors.white);
        break;
      case 'C-8':
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.50), Offset(w * 0.72, h * 0.50), w * 0.055, Colors.white);
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.50), Offset(w * 0.28, h * 0.50), w * 0.055, Colors.white);
        canvas.drawLine(Offset(w * 0.50, h * 0.72), Offset(w * 0.50, h * 0.50), whiteStroke..strokeWidth = w * 0.055);
        break;
      case 'C-9':
        _drawDoubleArrow(canvas, Offset(w * 0.32, h * 0.32), Offset(w * 0.68, h * 0.68), w * 0.065, Colors.white);
        break;
      case 'C-10':
        _drawDoubleArrow(canvas, Offset(w * 0.68, h * 0.32), Offset(w * 0.32, h * 0.68), w * 0.065, Colors.white);
        break;
      case 'C-11':
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.32), Offset(w * 0.68, h * 0.66), w * 0.055, Colors.white);
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.32), Offset(w * 0.32, h * 0.66), w * 0.055, Colors.white);
        break;
      case 'C-12':
        final Rect arcRect = Rect.fromCenter(center: c, width: w * 0.42, height: w * 0.42);
        for (int i = 0; i < 3; i++) {
          canvas.drawArc(arcRect, i * (2 * math.pi / 3) + 0.2, 1.3, false, whiteStroke..strokeWidth = w * 0.06);
        }
        break;
    }

    if (code == 'C-13A' || code == 'C-15' || code == 'C-16A' || code == 'C-19') {
      canvas.drawLine(
        Offset(c.dx + r * 0.64, c.dy - r * 0.64),
        Offset(c.dx - r * 0.64, c.dy + r * 0.64),
        Paint()
          ..color = _SignColors.red
          ..strokeWidth = w * 0.09,
      );
    }
  }

  void _paintRectInfoOrDirection(Canvas canvas, double w, double h) {
    if (code == 'D-1' || code == 'D-2') {
      final Offset c = Offset(w / 2, h / 2);
      final double r = w * 0.44;
      final Path outer = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close();
      final double ri = w * 0.30;
      final Path inner = Path()
        ..moveTo(c.dx, c.dy - ri)
        ..lineTo(c.dx + ri, c.dy)
        ..lineTo(c.dx, c.dy + ri)
        ..lineTo(c.dx - ri, c.dy)
        ..close();
      canvas.drawShadow(outer, Colors.black.withValues(alpha: 0.22), 3, false);
      canvas.drawPath(outer, Paint()..color = Colors.white);
      canvas.drawPath(
        outer,
        Paint()
          ..color = _SignColors.dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.02,
      );
      canvas.drawPath(inner, Paint()..color = _SignColors.yellow);
      canvas.drawPath(
        inner,
        Paint()
          ..color = _SignColors.dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.025,
      );
      if (code == 'D-2') {
        _drawCancellationStripes(canvas, w, h, w * 0.25, h * 0.75, w * 0.75, h * 0.25);
      }
      return;
    }

    Color bg = _SignColors.blue;
    Color border = Colors.white;
    if (code == 'D-39' || code == 'D-42' || code == 'D-43' || code == 'D-34') {
      bg = Colors.white;
      border = _SignColors.dark;
    } else if (category == 'direction') {
      if (code.startsWith('E-1A') ||
          code.startsWith('E-1B') ||
          code.startsWith('E-2C') ||
          code.startsWith('E-2D') ||
          code.startsWith('E-2E') ||
          code.startsWith('E-2F') ||
          code == 'E-14A' ||
          code == 'E-20' ||
          code == 'E-20A') {
        bg = _SignColors.blue;
      } else if (code == 'E-15A' || code == 'E-15C' || code == 'E-15D') {
        bg = _SignColors.red;
      } else if (code == 'E-15B') {
        bg = _SignColors.yellow;
        border = _SignColors.dark;
      } else if (code == 'E-10' || code.startsWith('E-22')) {
        bg = _SignColors.brown;
      } else if (code == 'E-5' ||
          code.startsWith('E-6') ||
          code == 'E-7' ||
          code == 'E-8' ||
          code == 'E-9' ||
          code == 'E-11' ||
          code == 'E-12' ||
          code == 'E-12A' ||
          code == 'E-21') {
        bg = Colors.white;
        border = _SignColors.dark;
      } else {
        bg = _SignColors.green;
      }
    } else if (category == 'complementary') {
      if (code == 'F-5' ||
          code == 'F-6' ||
          code == 'F-7' ||
          code == 'F-8' ||
          code == 'F-9' ||
          code == 'F-21' ||
          code == 'F-22') {
        bg = _SignColors.yellow;
        border = _SignColors.dark;
      }
    }

    final RRect rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.12, w * 0.80, h * 0.76),
      Radius.circular(w * 0.08),
    );
    canvas.drawShadow(Path()..addRRect(rect), Colors.black.withValues(alpha: 0.2), 3, false);
    canvas.drawRRect(rect, Paint()..color = bg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035,
    );

    if (code == 'D-3') {
      _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.72), Offset(w * 0.50, h * 0.28), w * 0.075, Colors.white);
    } else if (code == 'D-4A' || code == 'D-4B') {
      final Paint white = Paint()
        ..color = Colors.white
        ..strokeWidth = w * 0.10
        ..strokeCap = StrokeCap.butt;
      canvas.drawLine(Offset(w * 0.50, h * 0.74), Offset(w * 0.50, h * 0.34), white);
      canvas.drawLine(
        Offset(w * 0.32, h * 0.32),
        Offset(w * 0.68, h * 0.32),
        Paint()
          ..color = _SignColors.red
          ..strokeWidth = w * 0.10,
      );
    } else if (code == 'D-5') {
      _drawDoubleArrow(canvas, Offset(w * 0.60, h * 0.70), Offset(w * 0.60, h * 0.30), w * 0.055, Colors.white);
      _drawDoubleArrow(canvas, Offset(w * 0.38, h * 0.30), Offset(w * 0.38, h * 0.70), w * 0.055, _SignColors.red);
    } else if (code == 'D-13' || code == 'D-13A' || code == 'D-14' || code == 'F-10' || code == 'F-11' || code == 'F-15' || code == 'F-16' || code == 'F-17') {
      _drawDoubleArrow(canvas, Offset(w * 0.36, h * 0.70), Offset(w * 0.36, h * 0.30), w * 0.045, Colors.white);
      _drawDoubleArrow(canvas, Offset(w * 0.64, h * 0.70), Offset(w * 0.64, h * 0.30), w * 0.045, Colors.white);
    } else if (code == 'F-14A' || code == 'F-14B' || code == 'F-14C') {
      final int bars = code == 'F-14A' ? 3 : (code == 'F-14B' ? 2 : 1);
      final Paint stripe = Paint()
        ..color = Colors.white
        ..strokeWidth = w * 0.09;
      for (int i = 0; i < bars; i++) {
        final double y = h * (0.34 + i * 0.16);
        canvas.drawLine(Offset(w * 0.24, y + h * 0.08), Offset(w * 0.76, y - h * 0.04), stripe);
      }
    }

    final bool hasEndSlash = code == 'D-8' ||
        code == 'D-10' ||
        code == 'D-20' ||
        code == 'D-38' ||
        code == 'D-41' ||
        code == 'D-43' ||
        code == 'D-45' ||
        code == 'D-47' ||
        code == 'D-51B' ||
        code == 'D-53' ||
        code == 'D-55' ||
        code == 'E-18A';

    if (hasEndSlash) {
      canvas.drawLine(
        Offset(w * 0.16, h * 0.82),
        Offset(w * 0.84, h * 0.18),
        Paint()
          ..color = _SignColors.red
          ..strokeWidth = w * 0.085,
      );
    }
  }

  void _paintPlate(Canvas canvas, double w, double h) {
    final bool isWhitePlate =
        code == 'T-22' || code == 'T-29' || code == 'T-30' || code == 'T-34';
    final RRect plate = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.20, w * 0.84, h * 0.60),
      Radius.circular(w * 0.06),
    );
    canvas.drawShadow(Path()..addRRect(plate), Colors.black.withValues(alpha: 0.18), 2, false);
    canvas.drawRRect(plate, Paint()..color = isWhitePlate ? Colors.white : _SignColors.yellow);
    canvas.drawRRect(
      plate,
      Paint()
        ..color = _SignColors.dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035,
    );

    final Paint thick = Paint()
      ..color = _SignColors.dark
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.butt;
    final Paint thin = Paint()
      ..color = _SignColors.dark
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.butt;

    if (code == 'T-6A' || code == 'T-6B' || code == 'T-6C' || code == 'T-6D') {
      canvas.drawLine(Offset(w * 0.50, h * 0.72), Offset(w * 0.50, h * 0.50), thick);
      canvas.drawLine(Offset(w * 0.50, h * 0.50), Offset(w * 0.72, h * 0.50), thick);
      canvas.drawLine(Offset(w * 0.50, h * 0.50), Offset(w * 0.50, h * 0.28), thin);
      canvas.drawLine(Offset(w * 0.28, h * 0.50), Offset(w * 0.50, h * 0.50), thin);
    } else if (code == 'T-7') {
      canvas.drawLine(Offset(w * 0.30, h * 0.70), Offset(w * 0.70, h * 0.30), thin);
      canvas.drawLine(Offset(w * 0.50, h * 0.72), Offset(w * 0.50, h * 0.28), thick);
    } else if (code == 'T-25A') {
      _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.68), Offset(w * 0.50, h * 0.32), w * 0.055, _SignColors.dark);
    } else if (code == 'T-25B') {
      _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.50), Offset(w * 0.50, h * 0.30), w * 0.05, _SignColors.dark);
      _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.50), Offset(w * 0.50, h * 0.70), w * 0.05, _SignColors.dark);
    } else if (code == 'T-25C') {
      _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.32), Offset(w * 0.50, h * 0.68), w * 0.055, _SignColors.dark);
    }
  }

  void _paintHorizontalMarking(Canvas canvas, double w, double h) {
    final RRect asphalt = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.10, w * 0.80, h * 0.80),
      Radius.circular(w * 0.10),
    );
    canvas.drawRRect(
      asphalt,
      Paint()..color = code == 'P-24' ? _SignColors.blue : _SignColors.asphalt,
    );

    final Paint white = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.butt
      ..style = PaintingStyle.stroke;

    switch (code) {
      case 'P-1':
      case 'P-6':
      case 'P-7A':
      case 'P-7C':
        for (double y = 0.22; y < 0.78; y += 0.20) {
          canvas.drawLine(Offset(w * 0.50, h * y), Offset(w * 0.50, h * (y + 0.11)), white);
        }
        break;
      case 'P-2':
      case 'P-7B':
      case 'P-7D':
        canvas.drawLine(Offset(w * 0.50, h * 0.18), Offset(w * 0.50, h * 0.82), white);
        break;
      case 'P-3':
        canvas.drawLine(Offset(w * 0.43, h * 0.18), Offset(w * 0.43, h * 0.82), white..strokeWidth = w * 0.045);
        for (double y = 0.22; y < 0.78; y += 0.20) {
          canvas.drawLine(Offset(w * 0.57, h * y), Offset(w * 0.57, h * (y + 0.11)), white);
        }
        break;
      case 'P-4':
        canvas.drawLine(Offset(w * 0.43, h * 0.18), Offset(w * 0.43, h * 0.82), white..strokeWidth = w * 0.045);
        canvas.drawLine(Offset(w * 0.57, h * 0.18), Offset(w * 0.57, h * 0.82), white);
        break;
      case 'P-5':
        for (double y = 0.22; y < 0.78; y += 0.20) {
          canvas.drawLine(Offset(w * 0.43, h * y), Offset(w * 0.43, h * (y + 0.11)), white..strokeWidth = w * 0.045);
          canvas.drawLine(Offset(w * 0.57, h * y), Offset(w * 0.57, h * (y + 0.11)), white);
        }
        break;
      case 'P-8A':
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.78), Offset(w * 0.50, h * 0.22), w * 0.06, Colors.white);
        break;
      case 'P-8B':
      case 'P-8C':
        _drawDoubleArrow(canvas, Offset(w * 0.36, h * 0.70), Offset(w * 0.68, h * 0.38), w * 0.06, Colors.white);
        break;
      case 'P-9':
        _drawDoubleArrow(canvas, Offset(w * 0.32, h * 0.68), Offset(w * 0.68, h * 0.32), w * 0.06, Colors.white);
        break;
      case 'P-10':
      case 'P-11':
        for (double x = 0.24; x <= 0.76; x += 0.17) {
          canvas.drawLine(Offset(w * x, h * 0.30), Offset(w * x, h * 0.70), white..strokeWidth = w * 0.08);
        }
        break;
      case 'P-12':
      case 'P-14':
        canvas.drawLine(Offset(w * 0.20, h * 0.50), Offset(w * 0.80, h * 0.50), white..strokeWidth = w * 0.09);
        break;
      case 'P-13':
      case 'P-15':
        final Path tri = Path()
          ..moveTo(w * 0.34, h * 0.38)
          ..lineTo(w * 0.66, h * 0.38)
          ..lineTo(w * 0.50, h * 0.66)
          ..close();
        canvas.drawPath(tri, Paint()..color = Colors.white);
        break;
      case 'P-17':
        final Path zig = Path()
          ..moveTo(w * 0.20, h * 0.62)
          ..lineTo(w * 0.35, h * 0.38)
          ..lineTo(w * 0.50, h * 0.62)
          ..lineTo(w * 0.65, h * 0.38)
          ..lineTo(w * 0.80, h * 0.62);
        canvas.drawPath(zig, white..strokeWidth = w * 0.05);
        break;
      case 'P-18':
      case 'P-19':
      case 'P-20':
        final Rect box = Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.52, h * 0.44);
        canvas.drawRect(box, white..strokeWidth = w * 0.045);
        if (code == 'P-20') {
          canvas.drawLine(box.topLeft, box.bottomRight, white);
          canvas.drawLine(box.topRight, box.bottomLeft, white);
        }
        break;
      case 'P-21':
        final Rect box = Rect.fromLTWH(w * 0.22, h * 0.24, w * 0.56, h * 0.52);
        canvas.drawRect(box, white..strokeWidth = w * 0.045);
        for (double x = 0.28; x <= 0.64; x += 0.14) {
          canvas.drawLine(Offset(w * x, h * 0.72), Offset(w * (x + 0.14), h * 0.28), white..strokeWidth = w * 0.04);
        }
        break;
      case 'P-25':
        canvas.drawRect(
          Rect.fromLTWH(w * 0.22, h * 0.40, w * 0.56, h * 0.20),
          Paint()..color = Colors.amber,
        );
        break;
    }
  }

  void _paintTrafficLight(Canvas canvas, double w, double h) {
    final RRect housing = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.08, w * 0.48, h * 0.84),
      Radius.circular(w * 0.12),
    );
    canvas.drawShadow(Path()..addRRect(housing), Colors.black.withValues(alpha: 0.25), 3, false);
    canvas.drawRRect(housing, Paint()..color = _SignColors.dark);

    if (code == 'S-5' || code == 'S-6') {
      canvas.drawCircle(Offset(w * 0.50, h * 0.34), w * 0.13, Paint()..color = _SignColors.red);
      canvas.drawCircle(Offset(w * 0.50, h * 0.66), w * 0.13, Paint()..color = const Color(0xFF1DB954));
      return;
    }

    if (code == 'SB' || code == 'ST') {
      final Paint white = Paint()
        ..color = Colors.white
        ..strokeWidth = w * 0.06
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(w * 0.50, h * 0.26), Offset(w * 0.50, h * 0.50), white);
      canvas.drawCircle(Offset(w * 0.50, h * 0.70), w * 0.05, Paint()..color = Colors.white);
      return;
    }

    if (code == 'S-4' || code == 'S-7') {
      final Paint green = Paint()..color = const Color(0xFF1DB954);
      final Paint amber = Paint()..color = Colors.amber;
      if (code == 'S-4') {
        _drawDoubleArrow(canvas, Offset(w * 0.50, h * 0.24), Offset(w * 0.50, h * 0.46), w * 0.05, green.color);
        canvas.drawLine(Offset(w * 0.38, h * 0.62), Offset(w * 0.62, h * 0.80), Paint()..color = _SignColors.red..strokeWidth = w * 0.06);
        canvas.drawLine(Offset(w * 0.62, h * 0.62), Offset(w * 0.38, h * 0.80), Paint()..color = _SignColors.red..strokeWidth = w * 0.06);
      } else {
        _drawDoubleArrow(canvas, Offset(w * 0.38, h * 0.36), Offset(w * 0.64, h * 0.64), w * 0.06, amber.color);
      }
      return;
    }

    canvas.drawCircle(Offset(w * 0.50, h * 0.25), w * 0.11, Paint()..color = _SignColors.red);
    canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.11, Paint()..color = Colors.amber);
    canvas.drawCircle(Offset(w * 0.50, h * 0.75), w * 0.11, Paint()..color = const Color(0xFF1DB954));

    if (code == 'S-2') {
      final RRect sideBox = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.70, h * 0.62, w * 0.22, h * 0.22),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(sideBox, Paint()..color = _SignColors.dark);
      _drawDoubleArrow(canvas, Offset(w * 0.74, h * 0.73), Offset(w * 0.89, h * 0.73), w * 0.035, const Color(0xFF1DB954));
    }
  }

  void _paintAdditionalSign(Canvas canvas, double w, double h) {
    if (code.startsWith('G-1')) {
      final int bars = (code == 'G-1A' || code == 'G-1D')
          ? 3
          : ((code == 'G-1B' || code == 'G-1E') ? 2 : 1);
      final RRect post = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.34, h * 0.08, w * 0.32, h * 0.84),
        Radius.circular(w * 0.04),
      );
      canvas.drawShadow(Path()..addRRect(post), Colors.black.withValues(alpha: 0.2), 2, false);
      canvas.drawRRect(post, Paint()..color = Colors.white);
      canvas.drawRRect(
        post,
        Paint()
          ..color = _SignColors.dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.025,
      );
      final Paint stripe = Paint()
        ..color = _SignColors.red
        ..strokeWidth = w * 0.085;
      for (int i = 0; i < bars; i++) {
        final double y = h * (0.26 + i * 0.18);
        canvas.drawLine(Offset(w * 0.36, y + h * 0.06), Offset(w * 0.64, y - h * 0.06), stripe);
      }
      return;
    }

    if (code == 'G-3' || code == 'G-4') {
      final Paint white = Paint()
        ..color = Colors.white
        ..strokeWidth = w * 0.14
        ..strokeCap = StrokeCap.butt;
      final Paint red = Paint()
        ..color = _SignColors.red
        ..strokeWidth = w * 0.07
        ..strokeCap = StrokeCap.butt;
      canvas.drawLine(Offset(w * 0.16, h * 0.22), Offset(w * 0.84, h * 0.74), white);
      canvas.drawLine(Offset(w * 0.84, h * 0.22), Offset(w * 0.16, h * 0.74), white);
      canvas.drawLine(Offset(w * 0.16, h * 0.22), Offset(w * 0.84, h * 0.74), red);
      canvas.drawLine(Offset(w * 0.84, h * 0.22), Offset(w * 0.16, h * 0.74), red);
      if (code == 'G-4') {
        canvas.drawLine(Offset(w * 0.24, h * 0.84), Offset(w * 0.50, h * 0.72), red);
        canvas.drawLine(Offset(w * 0.50, h * 0.72), Offset(w * 0.76, h * 0.84), red);
      }
      return;
    }

    // AT-1..AT-5 / G-2
    final RRect sq = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.76, h * 0.76),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(sq, Paint()..color = _SignColors.yellow);
    canvas.drawRRect(
      sq,
      Paint()
        ..color = _SignColors.dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.04,
    );
  }

  void _drawDoubleArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    double strokeWidth,
    Color color,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(from, to, paint);
    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    _drawArrowHead(canvas, to, angle, strokeWidth * 2.2, color);
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset tip,
    double angle,
    double headLen,
    Color color,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = headLen * 0.42
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    const double spread = 0.58;
    final Offset left = Offset(
      tip.dx - headLen * math.cos(angle - spread),
      tip.dy - headLen * math.sin(angle - spread),
    );
    final Offset right = Offset(
      tip.dx - headLen * math.cos(angle + spread),
      tip.dy - headLen * math.sin(angle + spread),
    );
    canvas.drawPath(
      Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(right.dx, right.dy),
      paint,
    );
  }

  void _drawCancellationStripes(
    Canvas canvas,
    double w,
    double h,
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    final Paint p = Paint()
      ..color = Colors.black45
      ..strokeWidth = w * 0.032;
    for (int i = -1; i <= 1; i++) {
      final double off = i * w * 0.065;
      canvas.drawLine(Offset(x1 + off, y1 + off), Offset(x2 + off, y2 + off), p);
    }
  }

  @override
  bool shouldRepaint(covariant _RoadSignCanvasPainter oldDelegate) {
    return oldDelegate.code != code ||
        oldDelegate.category != category ||
        oldDelegate.iconType != iconType;
  }
}
