import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/services/quick_actions_service.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/practical/models/practical_exam_model.dart';
import 'package:nauka_jazdy/features/practical/practical_exam_screen.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/signs/road_signs_home_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _HardwareKind {
  iphone16Pro,
  pixel9Pro,
  ipadPro13,
}

enum _ChassisFinish {
  naturalTitanium,
  blackTitanium,
  silverTitanium,
  desertTitanium,
}

class _DeviceSpec {
  final String dirName;
  final String label;
  final Size appViewportLogicalSize;
  final double appPixelRatio;
  final Size outputCanvasLogicalSize;
  final double outputPixelRatio;
  final FakeViewPadding physicalPadding;
  final TargetPlatform targetPlatform;
  final _HardwareKind hardwareKind;

  const _DeviceSpec({
    required this.dirName,
    required this.label,
    required this.appViewportLogicalSize,
    required this.appPixelRatio,
    required this.outputCanvasLogicalSize,
    required this.outputPixelRatio,
    required this.physicalPadding,
    required this.targetPlatform,
    required this.hardwareKind,
  });

  Size get appPhysicalSize => Size(
        appViewportLogicalSize.width * appPixelRatio,
        appViewportLogicalSize.height * appPixelRatio,
      );

  int get appExpectedWidthPx =>
      (appViewportLogicalSize.width * appPixelRatio).round();
  int get appExpectedHeightPx =>
      (appViewportLogicalSize.height * appPixelRatio).round();

  Size get outputPhysicalSize => Size(
        outputCanvasLogicalSize.width * outputPixelRatio,
        outputCanvasLogicalSize.height * outputPixelRatio,
      );

  int get outputExpectedWidthPx =>
      (outputCanvasLogicalSize.width * outputPixelRatio).round();
  int get outputExpectedHeightPx =>
      (outputCanvasLogicalSize.height * outputPixelRatio).round();
}

const List<_DeviceSpec> _kTargetDevices = <_DeviceSpec>[
  // App Store Connect: iPhone with Dynamic Island (medium display) -> 1179x2556 px (RGB PNG bez alfa)
  _DeviceSpec(
    dirName: 'iphone_6_7',
    label: 'iPhone 16 Pro (393x852 @3x = 1179x2556)',
    appViewportLogicalSize: Size(393, 852),
    appPixelRatio: 3.0,
    outputCanvasLogicalSize: Size(393, 852),
    outputPixelRatio: 3.0,
    physicalPadding: FakeViewPadding(top: 59 * 3.0, bottom: 34 * 3.0),
    targetPlatform: TargetPlatform.iOS,
    hardwareKind: _HardwareKind.iphone16Pro,
  ),
  // Google Play Console: Phone 9:16 -> 1080x1920 px (RGB PNG bez alfa, Google Pixel 9 Pro)
  _DeviceSpec(
    dirName: 'android_phone',
    label: 'Android Pixel 9 Pro (360x640 @3x = 1080x1920)',
    appViewportLogicalSize: Size(412, 919),
    appPixelRatio: 2.5,
    outputCanvasLogicalSize: Size(360, 640),
    outputPixelRatio: 3.0,
    physicalPadding: FakeViewPadding(top: 44 * 2.5, bottom: 24 * 2.5),
    targetPlatform: TargetPlatform.android,
    hardwareKind: _HardwareKind.pixel9Pro,
  ),
  // App Store Connect: iPad 13" Display -> 2064x2752 px (RGB PNG bez alfa, iPad Pro 13" M4)
  _DeviceSpec(
    dirName: 'ipad_pro_13',
    label: 'iPad Pro 13" M4 (1032x1376 @2x = 2064x2752)',
    appViewportLogicalSize: Size(1032, 1376),
    appPixelRatio: 2.0,
    outputCanvasLogicalSize: Size(1032, 1376),
    outputPixelRatio: 2.0,
    physicalPadding: FakeViewPadding(top: 28 * 2.0, bottom: 22 * 2.0),
    targetPlatform: TargetPlatform.iOS,
    hardwareKind: _HardwareKind.ipadPro13,
  ),
];

class _SlidePose {
  final double rotateZ;
  final double rotateY;
  final double rotateX;
  final double scale;
  final double offsetYFraction;
  final double offsetXFraction;
  final _ChassisFinish finish;
  final bool anchorBottomBleed;

  const _SlidePose({
    this.rotateZ = 0.0,
    this.rotateY = 0.0,
    this.rotateX = 0.0,
    this.scale = 1.0,
    this.offsetYFraction = 0.0,
    this.offsetXFraction = 0.0,
    this.finish = _ChassisFinish.naturalTitanium,
    this.anchorBottomBleed = false,
  });
}

class _SlideCopy {
  final String badgePl;
  final String headlinePl;
  final String subtitlePl;
  final String badgeEn;
  final String headlineEn;
  final String subtitleEn;
  final Color accentColor;
  final Color tintTop;
  final Color tintBottom;
  final bool lightStatusBarIcons;
  final _SlidePose pose;

  const _SlideCopy({
    required this.badgePl,
    required this.headlinePl,
    required this.subtitlePl,
    required this.badgeEn,
    required this.headlineEn,
    required this.subtitleEn,
    required this.accentColor,
    required this.tintTop,
    required this.tintBottom,
    required this.pose,
    this.lightStatusBarIcons = false,
  });

  String badge(AppLanguage lang) =>
      lang == AppLanguage.pl ? badgePl : badgeEn;

  String headline(AppLanguage lang) =>
      lang == AppLanguage.pl ? headlinePl : headlineEn;

  String subtitle(AppLanguage lang) =>
      lang == AppLanguage.pl ? subtitlePl : subtitleEn;
}

const Map<String, _SlideCopy> _kSlideMarketingCopy = <String, _SlideCopy>{
  '01_dashboard_bento.png': _SlideCopy(
    badgePl: 'INTELIGENTNA NAUKA SM-2',
    headlinePl: 'Zdaj egzamin teoretyczny\nza pierwszym razem',
    subtitlePl: 'Śledź szansę na zdanie na żywo i buduj codzienną passę',
    badgeEn: 'SMART SM-2 LEARNING',
    headlineEn: 'Pass your Polish theory\nexam on the 1st try',
    subtitleEn: 'Track live exam pass readiness and your daily study streak',
    accentColor: Color(0xFF2563EB),
    tintTop: Color(0xFFEAF2FF),
    tintBottom: Color(0xFFF8FAFC),
    // Poz. 1: Dynamiczne przechylenie w lewo z wyraźną krawędzią 3D Natural Titanium
    pose: _SlidePose(
      rotateZ: -0.055,
      rotateY: 0.16,
      rotateX: -0.025,
      scale: 0.94,
      offsetYFraction: 0.012,
      finish: _ChassisFinish.naturalTitanium,
    ),
  ),
  '02_question_16_9_explanation.png': _SlideCopy(
    badgePl: 'OFICJALNA BAZA 2026',
    headlinePl: 'Wszystkie pytania WORD\nz pełnym wyjaśnieniem',
    subtitlePl: 'Kadry 16:9, lektor głosem oraz tłumaczenie PJM',
    badgeEn: 'OFFICIAL 2026 DATABASE',
    headlineEn: 'Official WORD questions\nwith clear explanations',
    subtitleEn: 'Full 16:9 road scenes, voice-over & 4 exam languages',
    accentColor: Color(0xFF059669),
    tintTop: Color(0xFFE8FBF3),
    tintBottom: Color(0xFFF8FAFC),
    // Poz. 2: Powiększone zbliżenie osadzone na dolnej krawędzi (Black Titanium)
    pose: _SlidePose(
      rotateZ: 0.0,
      rotateY: 0.0,
      scale: 1.09,
      offsetYFraction: 0.055,
      finish: _ChassisFinish.blackTitanium,
      anchorBottomBleed: true,
    ),
  ),
  '03_ai_instructor_intersection.png': _SlideCopy(
    badgePl: 'WIRTUALNY AI INSTRUKTOR',
    headlinePl: 'AI Instruktor wyjaśni\nkażde skrzyżowanie 24/7',
    subtitlePl: 'Proste zasady, artykuły PRD i pułapki — także offline',
    badgeEn: '24/7 VIRTUAL AI INSTRUCTOR',
    headlineEn: 'AI Tutor explains every\ntricky intersection 24/7',
    subtitleEn: 'Plain-language rules & traffic code — even 100% offline',
    accentColor: Color(0xFF7C3AED),
    tintTop: Color(0xFFF3EEFF),
    tintBottom: Color(0xFFF8FAFC),
    lightStatusBarIcons: true,
    // Poz. 3: Dynamiczne pochylenie 3D w prawo eksponujące prawą krawędź z przyciskiem Power/Camera Control
    pose: _SlidePose(
      rotateZ: 0.055,
      rotateY: -0.16,
      rotateX: -0.02,
      scale: 0.94,
      offsetYFraction: 0.012,
      finish: _ChassisFinish.blackTitanium,
    ),
  ),
  '04_exam_word_simulator.png': _SlideCopy(
    badgePl: 'SYMULATOR WORD 1:1',
    headlinePl: 'Prawdziwy egzamin WORD\nidentyczny jak na sali',
    subtitlePl: '32 pytania, 74 punkty i oryginalne zegary 15 s / 50 s',
    badgeEn: '1:1 WORD EXAM SIMULATOR',
    headlineEn: 'Authentic state exam\n1:1 just like at WORD',
    subtitleEn: '32 questions, 74 pts & exact 15s / 50s timers',
    accentColor: Color(0xFF1D4ED8),
    tintTop: Color(0xFFEFF6FF),
    tintBottom: Color(0xFFF1F5F9),
    // Poz. 4: Klasyczna, wycentrowana prezentacja w pionie (Silver Titanium)
    pose: _SlidePose(
      rotateZ: 0.0,
      rotateY: 0.0,
      scale: 0.98,
      offsetYFraction: 0.005,
      finish: _ChassisFinish.silverTitanium,
    ),
  ),
  '05_exam_results_74_74.png': _SlideCopy(
    badgePl: 'RAPORT EGZAMINACYJNY',
    headlinePl: 'Analiza błędów i wynik\ngotowy na 74 / 74 pkt',
    subtitlePl: 'Przejrzyj trudne pytania i powtórz braki jednym kliknięciem',
    badgeEn: 'DETAILED EXAM REPORT',
    headlineEn: 'Review every mistake\nand score 74 / 74 pts',
    subtitleEn: 'Topic breakdown and instant one-tap error practice',
    accentColor: Color(0xFF059669),
    tintTop: Color(0xFFECFDF5),
    tintBottom: Color(0xFFF8FAFC),
    // Poz. 5: Lekki skos w lewo z mocniejszym przybliżeniem wyniku 74/74
    pose: _SlidePose(
      rotateZ: -0.042,
      rotateY: 0.12,
      rotateX: -0.02,
      scale: 1.03,
      offsetYFraction: 0.032,
      offsetXFraction: 0.01,
      finish: _ChassisFinish.naturalTitanium,
      anchorBottomBleed: true,
    ),
  ),
  '06_signs_and_under_hood.png': _SlideCopy(
    badgePl: 'ZNAKI I WIEDZA OFFLINE',
    headlinePl: 'Katalog znaków, taryfikator\ni dziennik 30h jazd',
    subtitlePl: 'Wyszukiwarka po kodzie, limity prędkości i kontrolki',
    badgeEn: 'OFFLINE SIGNS & CODE',
    headlineEn: 'Road signs catalog, fines\nand 30h practice log',
    subtitleEn: 'Code search, speed limits cheatsheet & warning lights',
    accentColor: Color(0xFF0284C7),
    tintTop: Color(0xFFEEF9FF),
    tintBottom: Color(0xFFF8FAFC),
    // Poz. 6: Lekki pochylony kadr w prawo (pełna sylwetka Silver Titanium)
    pose: _SlidePose(
      rotateZ: 0.044,
      rotateY: -0.13,
      rotateX: -0.02,
      scale: 0.945,
      offsetYFraction: 0.01,
      finish: _ChassisFinish.silverTitanium,
    ),
  ),
  '06b_under_hood_word_car.png': _SlideCopy(
    badgePl: 'EGZAMIN PRAKTYCZNY WORD',
    headlinePl: 'Pod maską 5 najczęstszych\nsamochodów na placu',
    subtitlePl: 'Hyundai i20, Toyota Yaris, Skoda Fabia — losowanie 1:1',
    badgeEn: 'PRACTICAL EXAM PREP',
    headlineEn: 'Under the hood of 5\npopular WORD exam cars',
    subtitleEn: 'Hyundai i20, Toyota Yaris, Skoda Fabia & task draw',
    accentColor: Color(0xFFD97706),
    tintTop: Color(0xFFFFF8E6),
    tintBottom: Color(0xFFF8FAFC),
    // Poz. 7: Zbliżenie pod delikatnym kątem w lewo (Desert Titanium)
    pose: _SlidePose(
      rotateZ: -0.028,
      rotateY: 0.08,
      scale: 1.06,
      offsetYFraction: 0.045,
      finish: _ChassisFinish.desertTitanium,
      anchorBottomBleed: true,
    ),
  ),
};

const _SlideCopy _kPaywallMarketingCopy = _SlideCopy(
  badgePl: 'NAUKA JAZDY PRO',
  headlinePl: 'Pełny dostęp do bazy\nWORD i AI Instruktora',
  subtitlePl: 'Od 7,99 PLN/mies. lub jednorazowo 29,99 PLN bez limitu',
  badgeEn: 'NAUKA JAZDY PRO',
  headlineEn: 'Full access to 2026\nWORD & AI Instructor',
  subtitleEn: 'From 7.99 PLN/mo or one-time 29.99 PLN — no limits',
  accentColor: Color(0xFF4F46E5),
  tintTop: Color(0xFFEEF2FF),
  tintBottom: Color(0xFFF8FAFC),
  pose: _SlidePose(
    rotateZ: 0.0,
    rotateY: 0.0,
    scale: 0.98,
    offsetYFraction: 0.005,
    finish: _ChassisFinish.naturalTitanium,
  ),
);

final List<int> _crc32Table = () {
  final List<int> table = List<int>.filled(256, 0);
  for (int n = 0; n < 256; n++) {
    int c = n;
    for (int k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
    table[n] = c;
  }
  return table;
}();

int _crc32(List<int> bytes) {
  int c = 0xFFFFFFFF;
  for (int i = 0; i < bytes.length; i++) {
    c = _crc32Table[(c ^ bytes[i]) & 0xFF] ^ (c >>> 8);
  }
  return c ^ 0xFFFFFFFF;
}

void _writeUint32BE(BytesBuilder out, int value) {
  out.addByte((value >> 24) & 0xFF);
  out.addByte((value >> 16) & 0xFF);
  out.addByte((value >> 8) & 0xFF);
  out.addByte(value & 0xFF);
}

void _writePngChunk(BytesBuilder out, String type, List<int> data) {
  _writeUint32BE(out, data.length);
  final List<int> typeAndData = <int>[
    ...type.codeUnits,
    ...data,
  ];
  out.add(typeAndData);
  _writeUint32BE(out, _crc32(typeAndData));
}

/// Koduje obraz jako 24-bitowy RGB PNG (`colorType = 2`, ZERO kanału alfa / przezroczystości),
/// co jest bezwzględnie wymagane przy wgrywaniu zrzutów do App Store Connect.
Uint8List _encodeRgbPngFromPremultipliedRgba({
  required Uint8List rgbaBytes,
  required int width,
  required int height,
}) {
  final int rowStride = 1 + width * 3;
  final Uint8List scanlines = Uint8List(height * rowStride);
  int src = 0;
  for (int y = 0; y < height; y++) {
    int dst = y * rowStride;
    scanlines[dst++] = 0; // Filter None
    for (int x = 0; x < width; x++) {
      final int r = rgbaBytes[src];
      final int g = rgbaBytes[src + 1];
      final int b = rgbaBytes[src + 2];
      final int a = rgbaBytes[src + 3];
      src += 4;
      if (a == 255) {
        scanlines[dst++] = r;
        scanlines[dst++] = g;
        scanlines[dst++] = b;
      } else {
        // Premultiplied RGBA -> kompozycja na nieprzezroczystej bieli
        final int invA = 255 - a;
        scanlines[dst++] = (r + invA).clamp(0, 255);
        scanlines[dst++] = (g + invA).clamp(0, 255);
        scanlines[dst++] = (b + invA).clamp(0, 255);
      }
    }
  }

  final List<int> compressed = zlib.encode(scanlines);
  final BytesBuilder ihdr = BytesBuilder();
  _writeUint32BE(ihdr, width);
  _writeUint32BE(ihdr, height);
  ihdr.addByte(8); // bit depth
  ihdr.addByte(2); // color type 2 = RGB (no alpha channel)
  ihdr.addByte(0); // compression
  ihdr.addByte(0); // filter
  ihdr.addByte(0); // interlace

  final BytesBuilder png = BytesBuilder();
  png.add(const <int>[137, 80, 78, 71, 13, 10, 26, 10]);
  _writePngChunk(png, 'IHDR', ihdr.toBytes());
  _writePngChunk(png, 'IDAT', compressed);
  _writePngChunk(png, 'IEND', const <int>[]);
  return png.toBytes();
}

class _IosStatusBarIconsPainter extends CustomPainter {
  final Color color;

  const _IosStatusBarIconsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;

    // 4 słupki zasięgu komórkowego iOS
    final double s = size.height / 12.0;
    final double barW = 2.2 * s;
    final double gap = 1.4 * s;
    final List<double> heights = <double>[
      3.8 * s,
      5.6 * s,
      7.4 * s,
      9.4 * s,
    ];
    for (int i = 0; i < heights.length; i++) {
      final double h = heights[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (barW + gap), size.height - h - 1.2 * s, barW, h),
          Radius.circular(0.9 * s),
        ),
        paint,
      );
    }

    // Ikona Wi-Fi (łuki Apple)
    final double wifiCx = 21.5 * s;
    final double wifiCy = size.height - 1.8 * s;
    canvas.drawCircle(Offset(wifiCx, wifiCy - 0.5 * s), 1.2 * s, paint);
    final Paint arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(wifiCx, wifiCy), radius: 3.8 * s),
      -2.32,
      1.50,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(wifiCx, wifiCy), radius: 6.5 * s),
      -2.32,
      1.50,
      false,
      arcPaint,
    );

    // Bateria iOS 100%
    final double batLeft = 31.5 * s;
    final double batTop = size.height - 10.6 * s;
    final double batW = 19.5 * s;
    final double batH = 9.4 * s;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(batLeft, batTop, batW, batH),
        Radius.circular(2.8 * s),
      ),
      Paint()
        ..color = color.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          batLeft + 1.5 * s,
          batTop + 1.5 * s,
          batW - 3.0 * s,
          batH - 3.0 * s,
        ),
        Radius.circular(1.5 * s),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          batLeft + batW + 0.9 * s,
          batTop + 2.9 * s,
          1.5 * s,
          3.6 * s,
        ),
        Radius.circular(0.8 * s),
      ),
      Paint()..color = color.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant _IosStatusBarIconsPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AndroidStatusBarIconsPainter extends CustomPainter {
  final Color color;

  const _AndroidStatusBarIconsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final double s = size.height / 12.0;

    // Ikona Wi-Fi Android
    final double wifiCx = 7.0 * s;
    final double wifiCy = size.height - 1.6 * s;
    final Path wifiFan = Path()
      ..moveTo(wifiCx, wifiCy)
      ..arcTo(
        Rect.fromCircle(center: Offset(wifiCx, wifiCy), radius: 8.6 * s),
        -2.32,
        1.50,
        false,
      )
      ..close();
    canvas.drawPath(wifiFan, paint);

    // Trójkąt zasięgu sieci komórkowej (Pixel / Material 3)
    final Path sig = Path()
      ..moveTo(18.0 * s, size.height - 1.6 * s)
      ..lineTo(26.5 * s, size.height - 1.6 * s)
      ..lineTo(26.5 * s, size.height - 10.1 * s)
      ..close();
    canvas.drawPath(sig, paint);

    // Pionowa bateria Pixel (Material 3)
    final double bx = 30.8 * s;
    final double by = size.height - 10.2 * s;
    canvas.drawRect(
      Rect.fromLTWH(bx + 1.6 * s, by - 1.3 * s, 3.0 * s, 1.3 * s),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, by, 6.2 * s, 9.2 * s),
        Radius.circular(1.3 * s),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _AndroidStatusBarIconsPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _TitaniumPalette {
  final List<Color> railColors;
  final List<Color> depthColors;
  final Color buttonColor;
  final Color buttonHighlight;
  final Color antennaColor;

  const _TitaniumPalette({
    required this.railColors,
    required this.depthColors,
    required this.buttonColor,
    required this.buttonHighlight,
    required this.antennaColor,
  });

  factory _TitaniumPalette.of(_ChassisFinish finish) {
    return switch (finish) {
      _ChassisFinish.naturalTitanium => const _TitaniumPalette(
          railColors: <Color>[
            Color(0xFFE4E0D8),
            Color(0xFF9C978E),
            Color(0xFFEFEDE7),
            Color(0xFF777269),
            Color(0xFFD6D2C9),
          ],
          depthColors: <Color>[
            Color(0xFFA7A298),
            Color(0xFF6B665D),
            Color(0xFF8B867D),
          ],
          buttonColor: Color(0xFFA39E94),
          buttonHighlight: Color(0xFFF3F0EA),
          antennaColor: Color(0xFF6F6B64),
        ),
      _ChassisFinish.blackTitanium => const _TitaniumPalette(
          railColors: <Color>[
            Color(0xFF52565E),
            Color(0xFF1E2025),
            Color(0xFF42464E),
            Color(0xFF141519),
            Color(0xFF343840),
          ],
          depthColors: <Color>[
            Color(0xFF282B31),
            Color(0xFF111317),
            Color(0xFF1E2026),
          ],
          buttonColor: Color(0xFF30343B),
          buttonHighlight: Color(0xFF696E78),
          antennaColor: Color(0xFF16181C),
        ),
      _ChassisFinish.silverTitanium => const _TitaniumPalette(
          railColors: <Color>[
            Color(0xFFFFFFFF),
            Color(0xFFC5CCD6),
            Color(0xFFF8FAFC),
            Color(0xFF9AA3B0),
            Color(0xFFE6EAF0),
          ],
          depthColors: <Color>[
            Color(0xFFB5BCC7),
            Color(0xFF7D8591),
            Color(0xFF9AA3AF),
          ],
          buttonColor: Color(0xFFBCC4CF),
          buttonHighlight: Color(0xFFFFFFFF),
          antennaColor: Color(0xFF9098A4),
        ),
      _ChassisFinish.desertTitanium => const _TitaniumPalette(
          railColors: <Color>[
            Color(0xFFEBDDD0),
            Color(0xFFA89381),
            Color(0xFFF4E9DF),
            Color(0xFF836F5E),
            Color(0xFFDFCEBE),
          ],
          depthColors: <Color>[
            Color(0xFFB39D8A),
            Color(0xFF756251),
            Color(0xFF947F6D),
          ],
          buttonColor: Color(0xFFAE9986),
          buttonHighlight: Color(0xFFF8EFE7),
          antennaColor: Color(0xFF7D6B5B),
        ),
    };
  }
}

Matrix4 _build3DPerspectiveTransform(_SlidePose pose) {
  final Matrix4 m = Matrix4.identity();
  if (pose.rotateY != 0.0 || pose.rotateX != 0.0) {
    m.setEntry(3, 2, 0.0011);
  }
  if (pose.rotateX != 0.0) m.rotateX(pose.rotateX);
  if (pose.rotateY != 0.0) m.rotateY(pose.rotateY);
  if (pose.rotateZ != 0.0) m.rotateZ(pose.rotateZ);
  return m;
}

/// Rysuje miękki dwuwarstwowy cień studyjny bez artefaktów prostokątnej bryły
/// w rendererze bezgłowym (używa jawnego MaskFilter.blur zamiast twardych obrysów).
class _StudioDeviceShadowPainter extends CustomPainter {
  final double cornerRadius;
  final double blurScaleWidth;
  final Color accentColor;
  final double extrudeSign;
  final EdgeInsets inset;

  const _StudioDeviceShadowPainter({
    required this.cornerRadius,
    required this.blurScaleWidth,
    required this.accentColor,
    required this.extrudeSign,
    this.inset = EdgeInsets.zero,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect baseRect = inset.deflateRect(Offset.zero & size);
    final double w = blurScaleWidth;

    final RRect ambientRRect = RRect.fromRectAndRadius(
      baseRect
          .deflate(w * 0.015)
          .shift(Offset(extrudeSign * w * 0.022, w * 0.036)),
      Radius.circular(cornerRadius),
    );
    final Paint ambientPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.13)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.068);
    canvas.drawRRect(ambientRRect, ambientPaint);

    final RRect keyRRect = RRect.fromRectAndRadius(
      baseRect
          .deflate(w * 0.022)
          .shift(Offset(extrudeSign * w * 0.016, w * 0.028)),
      Radius.circular(cornerRadius),
    );
    final Paint keyPaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.19)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.036);
    canvas.drawRRect(keyRRect, keyPaint);
  }

  @override
  bool shouldRepaint(covariant _StudioDeviceShadowPainter oldDelegate) {
    return cornerRadius != oldDelegate.cornerRadius ||
        blurScaleWidth != oldDelegate.blurScaleWidth ||
        accentColor != oldDelegate.accentColor ||
        extrudeSign != oldDelegate.extrudeSign ||
        inset != oldDelegate.inset;
  }
}

class _Iphone16ProHardwareFrame extends StatelessWidget {
  final Uint8List rawAppScreenPngBytes;
  final double outerWidth;
  final double outerHeight;
  final _SlideCopy copy;

  const _Iphone16ProHardwareFrame({
    required this.rawAppScreenPngBytes,
    required this.outerWidth,
    required this.outerHeight,
    required this.copy,
  });

  @override
  Widget build(BuildContext context) {
    final _SlidePose pose = copy.pose;
    final _TitaniumPalette palette = _TitaniumPalette.of(pose.finish);
    final double rimW = outerWidth * 0.0115;
    final double glassBezel = outerWidth * 0.0295;
    final double totalPad = rimW + glassBezel;
    final double screenW = outerWidth - totalPad * 2;
    final double screenH = outerHeight - totalPad * 2;
    final double outerRadius = outerWidth * 0.165;
    final double innerBezelRadius = (outerWidth - rimW * 2) * 0.156;
    final double screenRadius = screenW * 0.138;

    // Wymiary Dynamic Island wg CAD Apple iPhone 16 Pro
    final double islandW = screenW * 0.318;
    final double islandH = screenW * 0.092;
    final double islandTop = screenW * 0.031;
    final double statusBandTop = islandTop;
    final double statusScale = screenW / 393.0;
    final Color statusFg =
        copy.lightStatusBarIcons ? Colors.white : const Color(0xFF0F172A);

    // Wytłoczenie 3D bocznej ścianki obudowy widocznej przy nachyleniu Y (~8.25 mm grubości)
    final double extrudeSign = pose.rotateY == 0
        ? (pose.rotateZ >= 0 ? -1.0 : 1.0)
        : (pose.rotateY > 0 ? -1.0 : 1.0);
    final double extrudeMagnitude = (pose.rotateY.abs() * 34.0).clamp(0.0, 5.5);
    const int depthLayers = 5;
    final double btnProtrude = outerWidth * 0.0085;

    Widget buildButton({
      required double height,
      required double top,
      required bool isLeft,
      bool isCameraControl = false,
    }) {
      final bool isVisibleSide =
          extrudeMagnitude > 0.3 && ((isLeft && extrudeSign < 0) || (!isLeft && extrudeSign > 0));
      final double visibleSideOffset =
          isVisibleSide ? extrudeMagnitude * 0.72 : 0.0;
      final double protrude =
          isCameraControl ? btnProtrude * 0.45 : btnProtrude;
      final double btnW = protrude + (isVisibleSide ? extrudeMagnitude : 1.5);
      final double edgeOffset = -(protrude + visibleSideOffset);

      return Positioned(
        left: isLeft ? edgeOffset : null,
        right: isLeft ? null : edgeOffset,
        top: top,
        child: Container(
          width: btnW,
          height: height,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(btnProtrude),
            ),
            gradient: isCameraControl
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      palette.antennaColor,
                      palette.depthColors.last,
                      palette.antennaColor,
                    ],
                  )
                : LinearGradient(
                    begin: isLeft ? Alignment.centerLeft : Alignment.centerRight,
                    end: isLeft ? Alignment.centerRight : Alignment.centerLeft,
                    colors: <Color>[
                      palette.buttonHighlight,
                      palette.buttonColor,
                    ],
                  ),
          ),
        ),
      );
    }

    return SizedBox(
      width: outerWidth,
      height: outerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          // Miękki dwuwarstwowy cień studyjny bez artefaktów bryły
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StudioDeviceShadowPainter(
                  cornerRadius: outerRadius,
                  blurScaleWidth: outerWidth,
                  accentColor: copy.accentColor,
                  extrudeSign: extrudeSign,
                ),
              ),
            ),
          ),

          // 3D wytłoczona tylna ścianka tytanowa (widoczna przy pochyleniu Y)
          if (extrudeMagnitude > 0.3)
            for (int layer = depthLayers; layer >= 1; layer--)
              Transform.translate(
                offset: Offset(
                  extrudeSign * (extrudeMagnitude * (layer / depthLayers)),
                  layer * 0.35,
                ),
                child: Container(
                  width: outerWidth,
                  height: outerHeight,
                  decoration: ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(outerRadius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: palette.depthColors,
                    ),
                  ),
                ),
              ),

          // Fizyczne przyciski iPhone 16 Pro osadzone bezpośrednio na tytanowej krawędzi
          buildButton(
            isLeft: true,
            top: outerHeight * 0.175,
            height: outerHeight * 0.036,
          ), // Action Button
          buildButton(
            isLeft: true,
            top: outerHeight * 0.235,
            height: outerHeight * 0.068,
          ), // Volume +
          buildButton(
            isLeft: true,
            top: outerHeight * 0.320,
            height: outerHeight * 0.068,
          ), // Volume -
          buildButton(
            isLeft: false,
            top: outerHeight * 0.258,
            height: outerHeight * 0.098,
          ), // Power / Side Button
          buildButton(
            isLeft: false,
            top: outerHeight * 0.555,
            height: outerHeight * 0.064,
            isCameraControl: true,
          ), // iPhone 16 Pro Camera Control

          // Przednia obudowa z anodyzowanego tytanu + cienka czarna ramka OLED
          Container(
            width: outerWidth,
            height: outerHeight,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(outerRadius),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const <double>[0.0, 0.28, 0.52, 0.78, 1.0],
                colors: palette.railColors,
              ),
            ),
            child: Stack(
              children: <Widget>[
                // Paski anten na tytanowej ramce (charakterystyczny detal Apple)
                Positioned(
                  left: 0,
                  top: outerHeight * 0.115,
                  child: Container(
                    width: rimW,
                    height: 3.0,
                    color: palette.antennaColor,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: outerHeight * 0.115,
                  child: Container(
                    width: rimW,
                    height: 3.0,
                    color: palette.antennaColor,
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: outerHeight * 0.115,
                  child: Container(
                    width: rimW,
                    height: 3.0,
                    color: palette.antennaColor,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: outerHeight * 0.115,
                  child: Container(
                    width: rimW,
                    height: 3.0,
                    color: palette.antennaColor,
                  ),
                ),

                Padding(
                  padding: EdgeInsets.all(rimW),
                  child: Container(
                    decoration: ShapeDecoration(
                      color: const Color(0xFF060709),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(innerBezelRadius),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 0.6,
                        ),
                      ),
                    ),
                    padding: EdgeInsets.all(glassBezel),
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(screenRadius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Image.memory(
                            rawAppScreenPngBytes,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.high,
                          ),

                          // Precyzyjny pasek statusu iOS + oryginalna Dynamic Island (31.8% x 9.2%)
                          Positioned(
                            top: statusBandTop,
                            left: 0,
                            right: 0,
                            height: islandH,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: screenW * 0.068,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: <Widget>[
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        '9:41',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 15.0 * statusScale,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.35 * statusScale,
                                          color: statusFg,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: islandW,
                                    height: islandH,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF040406),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(0xFF1F232C)
                                            .withValues(alpha: 0.75),
                                        width: 0.75,
                                      ),
                                    ),
                                    padding: EdgeInsets.only(
                                      right: islandH * 0.24,
                                    ),
                                    alignment: Alignment.centerRight,
                                    child: Container(
                                      width: islandH * 0.44,
                                      height: islandH * 0.44,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const RadialGradient(
                                          colors: <Color>[
                                            Color(0xFF1D4ED8),
                                            Color(0xFF0F172A),
                                            Color(0xFF030508),
                                          ],
                                          stops: <double>[0.0, 0.42, 1.0],
                                        ),
                                        border: Border.all(
                                          color: const Color(0xFF1E293B),
                                          width: 0.9,
                                        ),
                                      ),
                                      alignment: const Alignment(-0.35, -0.35),
                                      child: Container(
                                        width: islandH * 0.13,
                                        height: islandH * 0.13,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white
                                              .withValues(alpha: 0.55),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Center(
                                      child: SizedBox(
                                        width: 53.0 * statusScale,
                                        height: 12.0 * statusScale,
                                        child: CustomPaint(
                                          painter: _IosStatusBarIconsPainter(
                                            color: statusFg,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Pasek Home Indicator iOS
                          Positioned(
                            bottom: screenH * 0.0085,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                width: screenW * 0.35,
                                height: (4.6 * statusScale).clamp(2.8, 5.0),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.30),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),

                          // Subtelny refleks szkła Ceramic Shield na krawędzi
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  stops: const <double>[0.0, 0.18, 0.36, 1.0],
                                  colors: <Color>[
                                    Colors.white.withValues(alpha: 0.08),
                                    Colors.white.withValues(alpha: 0.02),
                                    Colors.transparent,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Mikro-szczelina głośnika u góry ramki nad Dynamic Island
                Positioned(
                  top: rimW + glassBezel * 0.24,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: screenW * 0.145,
                      height: (glassBezel * 0.24).clamp(1.6, 3.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E222A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pixel9ProHardwareFrame extends StatelessWidget {
  final Uint8List rawAppScreenPngBytes;
  final Uint8List pixelBackPngBytes;
  final Uint8List pixelMaskPngBytes;
  final double outerWidth;
  final double outerHeight;
  final _SlideCopy copy;

  const _Pixel9ProHardwareFrame({
    required this.rawAppScreenPngBytes,
    required this.pixelBackPngBytes,
    required this.pixelMaskPngBytes,
    required this.outerWidth,
    required this.outerHeight,
    required this.copy,
  });

  @override
  Widget build(BuildContext context) {
    // Dokładna geometria z ~/Library/Android/sdk/skins/pixel_9_pro/layout (1408 x 2974)
    const double skinW = 1408.0;
    const double skinH = 2974.0;
    final double dispLeft = (60.0 / skinW) * outerWidth;
    final double dispTop = (61.0 / skinH) * outerHeight;
    final double dispW = (1280.0 / skinW) * outerWidth;
    final double dispH = (2856.0 / skinH) * outerHeight;
    final double cornerR = (109.0 / skinW) * outerWidth;
    final double statusBandH = dispH * (44.0 / 919.0);
    final double statusScale = dispW / 412.0;
    final Color statusFg =
        copy.lightStatusBarIcons ? Colors.white : const Color(0xFF0F172A);
    final _SlidePose pose = copy.pose;
    final double extrudeSign = pose.rotateY >= 0 ? -1.0 : 1.0;
    final double extrudeMag = (pose.rotateY.abs() * 34.0).clamp(0.0, 5.5);
    const int depthLayers = 4;

    return SizedBox(
      width: outerWidth,
      height: outerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          // Miękki dwuwarstwowy cień studyjny dopasowany do sylwetki Pixel 9 Pro
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StudioDeviceShadowPainter(
                  cornerRadius: outerWidth * 0.162,
                  blurScaleWidth: outerWidth,
                  accentColor: copy.accentColor,
                  extrudeSign: extrudeSign,
                  inset: EdgeInsets.fromLTRB(
                    outerWidth * 0.002,
                    outerWidth * 0.002,
                    outerWidth * 0.009,
                    outerWidth * 0.002,
                  ),
                ),
              ),
            ),
          ),

          // Subtelna aluminiowa krawędź boczna 3D widoczna przy pochyleniu Y
          if (extrudeMag > 0.3)
            for (int layer = depthLayers; layer >= 1; layer--)
              Positioned(
                left: outerWidth * 0.003 +
                    extrudeSign * (extrudeMag * (layer / depthLayers)),
                top: outerHeight * 0.002 + layer * 0.3,
                width: outerWidth * 0.988,
                height: outerHeight * 0.996,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(outerWidth * 0.160),
                    ),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color(0xFF474C54),
                        Color(0xFF1F2227),
                        Color(0xFF33373E),
                      ],
                    ),
                  ),
                ),
              ),

          // Oryginalna ramka Google Pixel 9 Pro (back.webp)
          Positioned.fill(
            child: Image.memory(
              pixelBackPngBytes,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.high,
            ),
          ),

          // Ekran aplikacji dopasowany dokładnie w wycięcie wyświetlacza Pixel 9 Pro
          Positioned(
            left: dispLeft,
            top: dispTop,
            width: dispW,
            height: dispH,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(cornerR),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.memory(
                    rawAppScreenPngBytes,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                  ),
                  // Pasek statusu Android Material 3 po bokach oczka aparatu
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: statusBandH,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.0 * statusScale,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            '9:41',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.5 * statusScale,
                              fontWeight: FontWeight.w600,
                              color: statusFg,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          SizedBox(
                            width: 39.0 * statusScale,
                            height: 12.0 * statusScale,
                            child: CustomPaint(
                              painter: _AndroidStatusBarIconsPainter(
                                color: statusFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Pasek gestów Android na dole ekranu
                  Positioned(
                    bottom: dispH * 0.0085,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: dispW * 0.30,
                        height: (4.0 * statusScale).clamp(2.4, 4.5),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0F172A).withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Przednia maska Google Pixel 9 Pro z rzeczywistym aparatem punch-hole (mask.webp)
          Positioned(
            left: dispLeft,
            top: dispTop,
            width: dispW,
            height: dispH,
            child: IgnorePointer(
              child: Image.memory(
                pixelMaskPngBytes,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IpadPro13HardwareFrame extends StatelessWidget {
  final Uint8List rawAppScreenPngBytes;
  final double outerWidth;
  final double outerHeight;
  final _SlideCopy copy;

  const _IpadPro13HardwareFrame({
    required this.rawAppScreenPngBytes,
    required this.outerWidth,
    required this.outerHeight,
    required this.copy,
  });

  @override
  Widget build(BuildContext context) {
    final _SlidePose pose = copy.pose;
    final _TitaniumPalette palette = _TitaniumPalette.of(pose.finish);
    final double rimW = outerWidth * 0.0065;
    final double glassBezel = outerWidth * 0.032;
    final double totalPad = rimW + glassBezel;
    final double outerRadius = outerWidth * 0.056;
    final double innerBezelRadius = (outerWidth - rimW * 2) * 0.050;
    final double screenW = outerWidth - totalPad * 2;
    final double screenH = outerHeight - totalPad * 2;
    final double screenRadius = screenW * 0.034;
    final double statusBandH = screenH * (28.0 / 1376.0);
    final double statusScale = screenW / 1032.0;
    final Color statusFg =
        copy.lightStatusBarIcons ? Colors.white : const Color(0xFF0F172A);
    final double extrudeSign = pose.rotateY >= 0 ? -1.0 : 1.0;
    final double extrudeMag = (pose.rotateY.abs() * 34.0).clamp(0.0, 5.2);
    const int depthLayers = 5;
    final double ipadBtnProtrude = outerWidth * 0.0045;
    final double rightBtnShift = extrudeSign > 0 ? extrudeMag * 0.65 : 0.0;

    return SizedBox(
      width: outerWidth,
      height: outerHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          // Miękki dwuwarstwowy cień studyjny iPada Pro 13"
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StudioDeviceShadowPainter(
                  cornerRadius: outerRadius,
                  blurScaleWidth: outerWidth,
                  accentColor: copy.accentColor,
                  extrudeSign: extrudeSign,
                ),
              ),
            ),
          ),

          // 3D aluminiowa krawędź boczna iPad Pro M4
          if (extrudeMag > 0.3)
            for (int layer = depthLayers; layer >= 1; layer--)
              Transform.translate(
                offset: Offset(
                  extrudeSign * (extrudeMag * (layer / depthLayers)),
                  layer * 0.4,
                ),
                child: Container(
                  width: outerWidth,
                  height: outerHeight,
                  decoration: ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(outerRadius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: palette.depthColors,
                    ),
                  ),
                ),
              ),

          // Przycisk Power na górnej krawędzi (po prawej) + przyciski głośności na prawym boku — ściśle zespolone z ramą
          Positioned(
            top: -ipadBtnProtrude,
            right: outerWidth * 0.09,
            child: Container(
              width: outerWidth * 0.055,
              height: ipadBtnProtrude + 3.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    palette.buttonHighlight,
                    palette.buttonColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(ipadBtnProtrude),
              ),
            ),
          ),
          Positioned(
            right: -(ipadBtnProtrude + rightBtnShift),
            top: outerHeight * 0.08,
            child: Container(
              width: ipadBtnProtrude + (extrudeSign > 0 ? extrudeMag : 2.5),
              height: outerHeight * 0.036,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: <Color>[
                    palette.buttonHighlight,
                    palette.buttonColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(ipadBtnProtrude),
              ),
            ),
          ),
          Positioned(
            right: -(ipadBtnProtrude + rightBtnShift),
            top: outerHeight * 0.128,
            child: Container(
              width: ipadBtnProtrude + (extrudeSign > 0 ? extrudeMag : 2.5),
              height: outerHeight * 0.036,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: <Color>[
                    palette.buttonHighlight,
                    palette.buttonColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(ipadBtnProtrude),
              ),
            ),
          ),

          // Główna aluminiowa rama iPada Pro 13" M4
          Container(
            width: outerWidth,
            height: outerHeight,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(outerRadius),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette.railColors,
              ),
            ),
            padding: EdgeInsets.all(rimW),
            child: Container(
              decoration: ShapeDecoration(
                color: const Color(0xFF07080B),
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(innerBezelRadius),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 0.8,
                  ),
                ),
              ),
              child: Stack(
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.all(glassBezel),
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(screenRadius),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Image.memory(
                            rawAppScreenPngBytes,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.high,
                          ),
                          // Pasek statusu iPadOS
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: statusBandH,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 24 * statusScale,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: <Widget>[
                                  Text(
                                    '9:41',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13.5 * statusScale,
                                      fontWeight: FontWeight.w600,
                                      color: statusFg,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 56 * statusScale,
                                    height: 12 * statusScale,
                                    child: CustomPaint(
                                      painter: _IosStatusBarIconsPainter(
                                        color: statusFg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Home Indicator iPadOS
                          Positioned(
                            bottom: 7.0,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                width: screenW * 0.25,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Zespół kamer TrueDepth dyskretnie wtopiony w górną czarną ramkę iPada
                  Positioned(
                    top: glassBezel * 0.36,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF14171F),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF0F172A),
                              border: Border.all(
                                color: const Color(0xFF1E3A8A)
                                    .withValues(alpha: 0.7),
                                width: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF14171F),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketingDeviceMockupCard extends StatelessWidget {
  final Uint8List rawAppScreenPngBytes;
  final Uint8List pixelBackPngBytes;
  final Uint8List pixelMaskPngBytes;
  final _DeviceSpec device;
  final _SlideCopy copy;
  final AppLanguage language;

  const _MarketingDeviceMockupCard({
    required this.rawAppScreenPngBytes,
    required this.pixelBackPngBytes,
    required this.pixelMaskPngBytes,
    required this.device,
    required this.copy,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final bool isIpad = device.hardwareKind == _HardwareKind.ipadPro13;
    final bool isAndroid = device.hardwareKind == _HardwareKind.pixel9Pro;
    final double canvasW = device.outputCanvasLogicalSize.width;
    final double s = isIpad ? (canvasW / 1032.0) : (canvasW / 393.0);
    final _SlidePose pose = copy.pose;

    final double headerTop = isIpad ? 44.0 * s : (isAndroid ? 20.0 * s : 24.0 * s);
    final double badgeFontSize = isIpad ? 20.0 : (isAndroid ? 9.5 : 10.0);
    final double headlineFontSize = isIpad ? 52.0 : (isAndroid ? 22.0 : 23.5);
    final double subtitleFontSize = isIpad ? 25.0 : (isAndroid ? 11.4 : 12.2);
    final double headerHorizontalPad = isIpad ? 56.0 : (isAndroid ? 18.0 : 20.0);
    final double bottomMargin =
        pose.anchorBottomBleed ? 0.0 : (isIpad ? 32.0 : (isAndroid ? 12.0 : 14.0));

    return ClipRect(
      child: ColoredBox(
        color: const Color(0xFFF8FAFC),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    copy.tintTop,
                    const Color(0xFFFFFFFF),
                    copy.tintBottom,
                  ],
                  stops: const <double>[0.0, 0.44, 1.0],
                ),
              ),
            ),
            Positioned(
              top: isIpad ? -140 : -70,
              right: isIpad ? -120 : -60,
              child: Container(
                width: isIpad ? 520 : 240,
                height: isIpad ? 520 : 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      copy.accentColor.withValues(alpha: 0.14),
                      copy.accentColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: isIpad ? 140 : 70,
              left: isIpad ? -140 : -80,
              child: Container(
                width: isIpad ? 560 : 260,
                height: isIpad ? 560 : 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      copy.accentColor.withValues(alpha: 0.10),
                      copy.accentColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                headerHorizontalPad,
                headerTop,
                headerHorizontalPad,
                bottomMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isIpad ? 22 : 11,
                      vertical: isIpad ? 9 : 5,
                    ),
                    decoration: BoxDecoration(
                      color: copy.accentColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: copy.accentColor.withValues(alpha: 0.25),
                        width: isIpad ? 1.5 : 1.0,
                      ),
                    ),
                    child: Text(
                      copy.badge(language),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: badgeFontSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.75,
                        color: copy.accentColor,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  SizedBox(height: isIpad ? 20 : (isAndroid ? 8 : 11)),
                  Text(
                    copy.headline(language),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: headlineFontSize,
                      fontWeight: FontWeight.w800,
                      height: 1.13,
                      letterSpacing: isIpad ? -0.8 : -0.35,
                      color: const Color(0xFF0F172A),
                      decoration: TextDecoration.none,
                    ),
                  ),
                  SizedBox(height: isIpad ? 12 : (isAndroid ? 5 : 7)),
                  Text(
                    copy.subtitle(language),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: subtitleFontSize,
                      fontWeight: FontWeight.w500,
                      height: 1.30,
                      color: const Color(0xFF475569),
                      decoration: TextDecoration.none,
                    ),
                  ),
                  SizedBox(height: isIpad ? 28 : (isAndroid ? 12 : 16)),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final double deviceAspect = switch (device.hardwareKind) {
                          _HardwareKind.iphone16Pro => 424.0 / 880.0,
                          _HardwareKind.pixel9Pro => 1408.0 / 2974.0,
                          _HardwareKind.ipadPro13 => 1110.0 / 1456.0,
                        };

                        double baseH = box.maxHeight;
                        double baseW = baseH * deviceAspect;
                        final double maxAllowedW = box.maxWidth * 0.94;
                        if (baseW > maxAllowedW) {
                          baseW = maxAllowedW;
                          baseH = baseW / deviceAspect;
                        }

                        // Skala kadru zależna od pozycji (nachylenie 3D potrzebuje zapasu po bokach)
                        final double effScale = pose.anchorBottomBleed
                            ? pose.scale
                            : pose.scale.clamp(0.88, 1.0);
                        final double frameW = baseW * effScale;
                        final double frameH = baseH * effScale;

                        final Widget hardwareWidget =
                            switch (device.hardwareKind) {
                          _HardwareKind.iphone16Pro => _Iphone16ProHardwareFrame(
                              rawAppScreenPngBytes: rawAppScreenPngBytes,
                              outerWidth: frameW,
                              outerHeight: frameH,
                              copy: copy,
                            ),
                          _HardwareKind.pixel9Pro => _Pixel9ProHardwareFrame(
                              rawAppScreenPngBytes: rawAppScreenPngBytes,
                              pixelBackPngBytes: pixelBackPngBytes,
                              pixelMaskPngBytes: pixelMaskPngBytes,
                              outerWidth: frameW,
                              outerHeight: frameH,
                              copy: copy,
                            ),
                          _HardwareKind.ipadPro13 => _IpadPro13HardwareFrame(
                              rawAppScreenPngBytes: rawAppScreenPngBytes,
                              outerWidth: frameW,
                              outerHeight: frameH,
                              copy: copy,
                            ),
                        };

                        return OverflowBox(
                          minWidth: 0.0,
                          minHeight: 0.0,
                          maxWidth: box.maxWidth * 1.35,
                          maxHeight: box.maxHeight * 1.35,
                          alignment: pose.anchorBottomBleed
                              ? Alignment.topCenter
                              : Alignment.center,
                          child: Transform.translate(
                            offset: Offset(
                              box.maxWidth * pose.offsetXFraction,
                              pose.anchorBottomBleed
                                  ? box.maxHeight * pose.offsetYFraction * 0.35
                                  : box.maxHeight * pose.offsetYFraction,
                            ),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: _build3DPerspectiveTransform(pose),
                              child: hardwareWidget,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const List<AppLanguage> _kTargetLanguages = <AppLanguage>[
  AppLanguage.pl,
  AppLanguage.en,
];

class _ScreenshotHttpOverrides extends HttpOverrides {
  final Uint8List scenePngBytes;

  _ScreenshotHttpOverrides(this.scenePngBytes);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeScreenshotHttpClient(scenePngBytes);
  }
}

class _FakeScreenshotHttpClient implements HttpClient {
  final Uint8List scenePngBytes;

  _FakeScreenshotHttpClient(this.scenePngBytes);

  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeScreenshotRequest(url, scenePngBytes);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeScreenshotRequest(url, scenePngBytes);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeScreenshotRequest implements HttpClientRequest {
  @override
  final Uri uri;
  final Uint8List scenePngBytes;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  _FakeScreenshotRequest(this.uri, this.scenePngBytes);

  @override
  Future<HttpClientResponse> close() async {
    final bool isQuestionMedia = uri.host.contains('raw.githubusercontent.com');
    return _FakeScreenshotResponse(
      statusCode: isQuestionMedia ? HttpStatus.ok : HttpStatus.notFound,
      bytes: isQuestionMedia ? scenePngBytes : const <int>[],
    );
  }

  @override
  void add(List<int> data) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeScreenshotResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> bytes;

  _FakeScreenshotResponse({
    required this.statusCode,
    required this.bytes,
  });

  @override
  int get contentLength => bytes.length;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => statusCode == 200 ? 'OK' : 'Not Found';

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  List<String>? operator [](String name) => null;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  String? value(String name) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Rysuje wysokiej rozdzielczości ilustrację skrzyżowania drogowego (16:9, 960x540 px),
/// aby kadr pytań i czatu AI w zrzutach App Store wyglądał ostro bez połączenia sieciowego.
Future<Uint8List> _generateRoadIntersectionScenePng() async {
  const double w = 960;
  const double h = 540;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));

  // Niebo
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, w, 240),
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        const Offset(0, 240),
        const <Color>[Color(0xFF0284C7), Color(0xFFBAE6FD)],
      ),
  );

  // Pobocze / zieleń
  canvas.drawRect(
    const Rect.fromLTWH(0, 240, w, 300),
    Paint()..color = const Color(0xFF22C55E),
  );

  // Główna jezdnia pozioma (perspektywa z lekkim zwężeniem ku górze)
  final Path crossRoad = Path()
    ..moveTo(0, 310)
    ..lineTo(w, 310)
    ..lineTo(w, 425)
    ..lineTo(0, 425)
    ..close();
  canvas.drawPath(crossRoad, Paint()..color = const Color(0xFF334155));

  // Droga pionowa (skrzyżowanie)
  final Path mainRoad = Path()
    ..moveTo(350, 240)
    ..lineTo(610, 240)
    ..lineTo(740, 540)
    ..lineTo(220, 540)
    ..close();
  canvas.drawPath(mainRoad, Paint()..color = const Color(0xFF334155));

  // Krawężniki / pasy białe na jezdni
  final whiteLine = Paint()
    ..color = Colors.white.withValues(alpha: 0.92)
    ..strokeWidth = 6;
  for (double y = 445; y < 530; y += 34) {
    canvas.drawLine(Offset(480, y), Offset(480, y + 18), whiteLine);
  }
  for (double x = 40; x < 310; x += 48) {
    canvas.drawLine(Offset(x, 368), Offset(x + 26, 368), whiteLine);
  }
  for (double x = 650; x < 920; x += 48) {
    canvas.drawLine(Offset(x, 368), Offset(x + 26, 368), whiteLine);
  }

  // Przejście dla pieszych (zebra P-10)
  final stripePaint = Paint()..color = Colors.white;
  for (int i = 0; i < 6; i++) {
    canvas.drawRect(
      Rect.fromLTWH(345.0 + i * 48, 435, 26, 44),
      stripePaint,
    );
  }

  // Znak D-1 (Droga z pierwszeństwem) po prawej
  canvas.drawRect(
    const Rect.fromLTWH(760, 155, 10, 155),
    Paint()..color = const Color(0xFF64748B),
  );
  canvas.save();
  canvas.translate(765, 130);
  canvas.rotate(math.pi / 4);
  canvas.drawRect(
    const Rect.fromLTWH(-34, -34, 68, 68),
    Paint()..color = Colors.white,
  );
  canvas.drawRect(
    const Rect.fromLTWH(-28, -28, 56, 56),
    Paint()..color = const Color(0xFF1E293B),
  );
  canvas.drawRect(
    const Rect.fromLTWH(-22, -22, 44, 44),
    Paint()..color = const Color(0xFFFACC15),
  );
  canvas.restore();

  // Znak A-7 (Ustąp pierwszeństwa) po lewej dla kontrastu sceny
  canvas.drawRect(
    const Rect.fromLTWH(185, 165, 10, 145),
    Paint()..color = const Color(0xFF64748B),
  );
  final Path yieldTriangle = Path()
    ..moveTo(150, 110)
    ..lineTo(230, 110)
    ..lineTo(190, 178)
    ..close();
  canvas.drawPath(yieldTriangle, Paint()..color = const Color(0xFFEF4444));
  final Path yieldInner = Path()
    ..moveTo(162, 118)
    ..lineTo(218, 118)
    ..lineTo(190, 165)
    ..close();
  canvas.drawPath(yieldInner, Paint()..color = const Color(0xFFFEF08A));

  // Samochód niebieski (kursant zbliżający się z dołu)
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(498, 452, 86, 68),
      const Radius.circular(18),
    ),
    Paint()..color = const Color(0xFF2563EB),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(510, 464, 62, 22),
      const Radius.circular(8),
    ),
    Paint()..color = const Color(0xFF93C5FD),
  );

  // Samochód czerwony z prawej (sytuacja pierwszeństwa)
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(645, 336, 98, 52),
      const Radius.circular(14),
    ),
    Paint()..color = const Color(0xFFDC2626),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(662, 344, 24, 36),
      const Radius.circular(6),
    ),
    Paint()..color = const Color(0xFFFCA5A5),
  );

  final ui.Picture picture = recorder.endRecording();
  final ui.Image img = await picture.toImage(w.toInt(), h.toInt());
  final ByteData? byteData = await img.toByteData(
    format: ui.ImageByteFormat.png,
  );
  img.dispose();
  return byteData!.buffer.asUint8List();
}

Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 4,
  Duration step = const Duration(milliseconds: 100),
}) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  HttpOverrides? previousHttpOverrides;
  late Uint8List scenePngBytes;
  late Uint8List pixelBackPngBytes;
  late Uint8List pixelMaskPngBytes;
  late Directory pathProviderTempDir;
  final List<File> cachedPhotoFilesToClean = <File>[];

  setUpAll(() async {
    scenePngBytes = await _generateRoadIntersectionScenePng();
    pixelBackPngBytes = File(
      '${Directory.current.path}${Platform.pathSeparator}test${Platform.pathSeparator}screenshots${Platform.pathSeparator}assets${Platform.pathSeparator}pixel_9_pro_back.png',
    ).readAsBytesSync();
    pixelMaskPngBytes = File(
      '${Directory.current.path}${Platform.pathSeparator}test${Platform.pathSeparator}screenshots${Platform.pathSeparator}assets${Platform.pathSeparator}pixel_9_pro_mask.png',
    ).readAsBytesSync();
    previousHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = _ScreenshotHttpOverrides(scenePngBytes);

    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    await (FontLoader('packages/cupertino_icons/CupertinoIcons')
          ..addFont(
            rootBundle.load(
              'packages/cupertino_icons/assets/CupertinoIcons.ttf',
            ),
          ))
        .load();
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/Inter.ttf'))
          ..addFont(rootBundle.load('assets/Inter-Italic.ttf')))
        .load();

    // Usuwa surowe znaki emoji nieposiadające glifów w headless Skia, zachowując czyste napisy.
    T.testDisplayTransform = (String value) => value
        .replaceAll('✨ ', '')
        .replaceAll('🎉', '')
        .replaceAll('🚩 ', '')
        .replaceAll('🔥 ', '')
        .trimRight();

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await QuestionRepository.instance.ensureInitialized();
    await RoadSignRepository.instance.ensureInitialized();
    await OfflineMediaManager.instance.initialize();
  });

  tearDownAll(() {
    T.testDisplayTransform = null;
    HttpOverrides.global = previousHttpOverrides;
    for (final f in cachedPhotoFilesToClean) {
      if (f.existsSync()) {
        try {
          f.deleteSync();
        } catch (_) {}
      }
    }
  });

  setUp(() async {
    T.aktualnyJezyk = 0;
    AppLogger.instance.clear();
    QuickActionsService.resetForTest();
    ExamHistoryRepository.instance.resetCache();
    GamificationService.instance.resetCache();

    pathProviderTempDir =
        Directory.systemTemp.createTempSync('screenshots_path_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async => pathProviderTempDir.path,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (pathProviderTempDir.existsSync()) {
      pathProviderTempDir.deleteSync(recursive: true);
    }
    QuickActionsService.resetForTest();
  });

  File ensureLocalScenePhotoFor(QuestionModel q) {
    final String fileName = OfflineMediaManager.cacheFileNameFor(
      q.mediaFileName,
      MediaType.image,
    );
    final Directory photosDir = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}nauka_jazdy_offline_media_test${Platform.pathSeparator}photos',
    );
    if (!photosDir.existsSync()) {
      photosDir.createSync(recursive: true);
    }
    final File outFile = File(
      '${photosDir.path}${Platform.pathSeparator}$fileName',
    );
    if (!outFile.existsSync()) {
      outFile.writeAsBytesSync(scenePngBytes, flush: true);
      cachedPhotoFilesToClean.add(outFile);
    }
    return outFile;
  }

  /// Wylicza dokładną liczbę pytań w bazie Kat. B potrzebną do osiągnięcia dokładnie `92%`
  /// szansy na zdanie egzaminu według identycznego wzoru jak `_DashboardState._computeSnapshot`.
  Map<String, dynamic> buildSeededProgressForExact92Percent() {
    final repo = QuestionRepository.instance;
    const String licenseCode = 'B';

    int totalCatSum = 0;
    final List<List<QuestionModel>> cats = <List<QuestionModel>>[];
    final Map<int, int> categoryFrequency = <int, int>{};

    for (int i = 0; i < dashboardThematicCategories.length; i++) {
      final qs = repo.getQuestionsForThematicCategory(i, licenseCode);
      cats.add(qs);
      totalCatSum += qs.length;
      for (final q in qs) {
        categoryFrequency[q.id] = (categoryFrequency[q.id] ?? 0) + 1;
      }
    }

    // Zbieramy pytania przypisane do 1 działu (aby licznik unique vs per-category nie dublował),
    // z fallbackiem na pozostałe jeśli potrzeba.
    final List<QuestionModel> orderedUnique = <QuestionModel>[];
    final Set<int> seenIds = <int>{};
    for (final list in cats) {
      for (final q in list) {
        if ((categoryFrequency[q.id] ?? 0) == 1 && seenIds.add(q.id)) {
          orderedUnique.add(q);
        }
      }
    }
    for (final list in cats) {
      for (final q in list) {
        if (seenIds.add(q.id)) {
          orderedUnique.add(q);
        }
      }
    }

    int simulatePassChance(int takeCount) {
      final Set<int> answeredIds = <int>{
        for (int i = 0; i < takeCount; i++) orderedUnique[i].id,
      };
      int answeredSum = 0;
      for (final list in cats) {
        for (final q in list) {
          if (answeredIds.contains(q.id)) {
            answeredSum++;
          }
        }
      }
      final int correctUnique = answeredIds.length;
      return calculateExamPassChance(
        answeredQuestions: answeredSum,
        correctQuestions: correctUnique,
        totalQuestions: totalCatSum,
        completedTestsCount: 1,
        averageTestRatio: 1.0,
      );
    }

    int low = 1;
    int high = orderedUnique.length;
    int chosen = orderedUnique.length;
    while (low <= high) {
      final int mid = (low + high) >> 1;
      final int chance = simulatePassChance(mid);
      if (chance == 92) {
        chosen = mid;
        break;
      } else if (chance < 92) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    if (simulatePassChance(chosen) != 92) {
      for (int c = math.max(1, chosen - 40);
          c <= math.min(orderedUnique.length, chosen + 40);
          c++) {
        if (simulatePassChance(c) == 92) {
          chosen = c;
          break;
        }
      }
    }
    expect(simulatePassChance(chosen), 92);

    final DateTime now = DateTime.now();
    final Map<String, dynamic> progressMap = <String, dynamic>{};
    for (int i = 0; i < chosen; i++) {
      final q = orderedUnique[i];
      // Tylko pierwsze 42 pytania oznaczamy jako rozwiązane dzisiaj (cel 42/50),
      // a pozostałe w ciągu ostatnich 6 dni (dni 1..6), aby passa wynosiła dokładnie 7 dni.
      final DateTime answeredDay =
          i < 42 ? now : now.subtract(Duration(days: 1 + (i % 6)));
      progressMap[q.id.toString()] = QuestionProgress(
        questionId: q.id,
        status: QuestionStatus.correct,
        lastAnsweredAt: answeredDay,
        repetitions: 2,
        intervalDays: 3,
        nextReviewDate: answeredDay.add(const Duration(days: 3)),
        masteryLevel: MasteryLevel.learning,
      ).toJson();
    }
    return progressMap;
  }

  Map<String, Object> buildBasePrefs({
    required AppLanguage language,
    Map<String, dynamic>? bProgressJson,
  }) {
    final DateTime now = DateTime.now();
    final Map<String, dynamic> dailyActivity = <String, dynamic>{};
    for (int offset = 0; offset < 7; offset++) {
      final day = now.subtract(Duration(days: offset));
      dailyActivity[GamificationService.dateKeyFor(day)] = <String, dynamic>{
        'questions': offset == 0 ? 45 : 35,
        'exams': 1,
      };
    }

    final Map<String, Object> initialPrefs = <String, Object>{
      'onboarding_completed': true,
      'kategoriaIndex': LicenseCategory.b.legacyIndex,
      'jezykIndex': language.legacyIndex,
      SubscriptionService.keyIsProUser: true,
      SubscriptionService.keyActivePlan: PaywallPlan.quarterly.name,
      GamificationService.storageKey: jsonEncode(<String, dynamic>{
        'dailyActivity': dailyActivity,
        'unlockedAchievements': <String, String>{},
        'current3PtStreak': 7,
        'best3PtStreak': 12,
        'bestStreakDays': 7,
        'totalQuestionsAnswered': 520,
      }),
      'test_result_kat_${LicenseCategory.b.legacyIndex}_index_0': jsonEncode(
        <String, dynamic>{
          'score': 74,
          'maxPoints': 74,
          'passed': true,
          'timestamp': now.toIso8601String(),
        },
      ),
      'last_test_score_kat_${LicenseCategory.b.legacyIndex}': 74,
    };

    if (bProgressJson != null) {
      initialPrefs['user_progress_v2_B'] = jsonEncode(bProgressJson);
    }

    return initialPrefs;
  }

  Future<SharedPreferences> setupEnvironment(
    WidgetTester tester, {
    required _DeviceSpec device,
    required AppLanguage language,
    bool seedReadiness92 = false,
  }) async {
    tester.view.physicalSize = device.appPhysicalSize;
    tester.view.devicePixelRatio = device.appPixelRatio;
    tester.view.padding = device.physicalPadding;
    tester.view.viewPadding = device.physicalPadding;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
    });

    T.syncFromLanguage(language);
    final prefsMap = buildBasePrefs(
      language: language,
      bProgressJson:
          seedReadiness92 ? buildSeededProgressForExact92Percent() : null,
    );
    SharedPreferences.setMockInitialValues(prefsMap);

    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await ProgressRepository.instance.syncFromPrefs(prefs);
      ExamHistoryRepository.instance.syncFromPrefs(prefs);
      GamificationService.instance.syncFromPrefs(prefs);
      SubscriptionService.instance.configure(
        prefs: prefs,
        gateway: SimulatedSubscriptionBillingGateway(prefs: prefs),
      );
      await ConnectivityService.instance.initialize();
    });
    return prefs;
  }

  void writeValidatedRgbPng({
    required Uint8List finalPngBytes,
    required String relativeFolder,
    required String fileName,
  }) {
    expect(
      finalPngBytes.length,
      greaterThan(10 * 1024),
      reason: '$fileName looks unexpectedly empty',
    );
    expect(
      finalPngBytes.sublist(0, 4),
      <int>[0x89, 0x50, 0x4E, 0x47],
      reason: '$fileName must have a valid PNG header',
    );
    // Bajt 25 nagłówka IHDR to ColorType: 2 oznacza 24-bitowy RGB (ZERO kanału alfa).
    expect(
      finalPngBytes[25],
      2,
      reason: '$fileName must be alpha-free RGB PNG for App Store Connect',
    );

    final Directory outDir = Directory(
      '${Directory.current.path}${Platform.pathSeparator}build${Platform.pathSeparator}screenshots${Platform.pathSeparator}$relativeFolder',
    );
    if (!outDir.existsSync()) {
      outDir.createSync(recursive: true);
    }
    final File outFile = File(
      '${outDir.path}${Platform.pathSeparator}$fileName',
    );
    outFile.writeAsBytesSync(finalPngBytes, flush: true);
  }

  Future<Uint8List> rasterizeBoundaryToRgbPng({
    required WidgetTester tester,
    required GlobalKey boundaryKey,
    required double pixelRatio,
    required int expectedWidthPx,
    required int expectedHeightPx,
    required String label,
  }) async {
    late Uint8List rgbBytes;
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ui.Image image = await boundary
          .toImage(pixelRatio: pixelRatio)
          .timeout(const Duration(seconds: 5));
      expect(
        image.width,
        expectedWidthPx,
        reason: '$label width mismatch',
      );
      expect(
        image.height,
        expectedHeightPx,
        reason: '$label height mismatch',
      );
      final ByteData? rgbaData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final int w = image.width;
      final int h = image.height;
      image.dispose();
      expect(rgbaData, isNotNull);
      rgbBytes = _encodeRgbPngFromPremultipliedRgba(
        rgbaBytes: rgbaData!.buffer.asUint8List(),
        width: w,
        height: h,
      );
    });
    return rgbBytes;
  }

  Future<void> captureBoundaryToFile({
    required WidgetTester tester,
    required GlobalKey boundaryKey,
    required _DeviceSpec device,
    required AppLanguage language,
    required String fileName,
    _SlideCopy? copyOverride,
    String? outputFolderOverride,
    String? rawDeviceScreenOutputFileName,
  }) async {
    final bool prevDisableShadows = debugDisableShadows;
    debugDisableShadows = false;
    late Uint8List rawAppScreenPngBytes;
    late Uint8List finalPngBytes;

    void markSubtreeNeedsPaint(RenderObject node) {
      node.markNeedsPaint();
      node.visitChildren(markSubtreeNeedsPaint);
    }

    try {
      final RenderObject? appRoot = boundaryKey.currentContext?.findRenderObject();
      if (appRoot != null) {
        markSubtreeNeedsPaint(appRoot);
      }
      await tester.runAsync(() async {
        final elements = find.byType(Image).evaluate().toList(growable: false);
        for (final element in elements) {
          final Image widget = element.widget as Image;
          try {
            await precacheImage(widget.image, element)
                .timeout(const Duration(seconds: 2));
          } catch (_) {}
        }
        // Krótka pauza dla wątków dekodowania FileImage/AssetImage przed kolejną klatką.
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.runAsync(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final ui.Image image = await boundary
            .toImage(pixelRatio: device.appPixelRatio)
            .timeout(const Duration(seconds: 5));
        expect(
          image.width,
          device.appExpectedWidthPx,
          reason: '$fileName app width mismatch for ${device.label}',
        );
        expect(
          image.height,
          device.appExpectedHeightPx,
          reason: '$fileName app height mismatch for ${device.label}',
        );

        final ByteData? innerPngData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        image.dispose();
        expect(innerPngData, isNotNull);
        rawAppScreenPngBytes = innerPngData!.buffer.asUint8List();
      });

      final String targetFolder = outputFolderOverride ??
          '${device.dirName}${Platform.pathSeparator}${language.code}';

      if (rawDeviceScreenOutputFileName != null) {
        final GlobalKey rawKey = GlobalKey();
        final double w = device.appViewportLogicalSize.width;
        final double h = device.appViewportLogicalSize.height;
        final double scale = w / 393.0;
        const Color fg = Color(0xFF0F172A);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: MediaQueryData(
                size: device.appViewportLogicalSize,
                devicePixelRatio: device.appPixelRatio,
              ),
              child: RepaintBoundary(
                key: rawKey,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.memory(
                        rawAppScreenPngBytes,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.high,
                      ),
                      Positioned(
                        top: 12.2 * scale,
                        left: 0,
                        right: 0,
                        height: 36.0 * scale,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 26.0 * scale),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              SizedBox(
                                width: 54.0 * scale,
                                child: Text(
                                  '9:41',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15.0 * scale,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.35 * scale,
                                    color: fg,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 53.0 * scale,
                                height: 12.0 * scale,
                                child: const CustomPaint(
                                  painter: _IosStatusBarIconsPainter(color: fg),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8.5 * scale,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 136.0 * scale,
                            height: 4.8 * scale,
                            decoration: BoxDecoration(
                              color: fg.withValues(alpha: 0.32),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          final elements = find
              .descendant(of: find.byKey(rawKey), matching: find.byType(Image))
              .evaluate()
              .toList(growable: false);
          for (final element in elements) {
            final Image widget = element.widget as Image;
            try {
              await precacheImage(widget.image, element)
                  .timeout(const Duration(seconds: 3));
            } catch (_) {}
          }
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final Uint8List rawRgbBytes = await rasterizeBoundaryToRgbPng(
          tester: tester,
          boundaryKey: rawKey,
          pixelRatio: device.appPixelRatio,
          expectedWidthPx: device.appExpectedWidthPx,
          expectedHeightPx: device.appExpectedHeightPx,
          label: rawDeviceScreenOutputFileName,
        );
        writeValidatedRgbPng(
          finalPngBytes: rawRgbBytes,
          relativeFolder: targetFolder,
          fileName: rawDeviceScreenOutputFileName,
        );
      }

      final _SlideCopy copy = copyOverride ?? _kSlideMarketingCopy[fileName]!;
      final GlobalKey framedKey = GlobalKey();

      tester.view.physicalSize = device.outputPhysicalSize;
      tester.view.devicePixelRatio = device.outputPixelRatio;
      tester.view.padding = FakeViewPadding.zero;
      tester.view.viewPadding = FakeViewPadding.zero;

      try {
        // Drugi przebieg: kompozycja zrzutu aplikacji w realistycznej ramce urządzenia
        // (iPhone 16 Pro / Google Pixel 9 Pro / iPad Pro 13" M4) w zróżnicowanych pozycjach 3D.
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: MediaQueryData(
                size: device.outputCanvasLogicalSize,
                devicePixelRatio: device.outputPixelRatio,
              ),
              child: RepaintBoundary(
                key: framedKey,
                child: _MarketingDeviceMockupCard(
                  rawAppScreenPngBytes: rawAppScreenPngBytes,
                  pixelBackPngBytes: pixelBackPngBytes,
                  pixelMaskPngBytes: pixelMaskPngBytes,
                  device: device,
                  copy: copy,
                  language: language,
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          final elements = find
              .descendant(
                of: find.byKey(framedKey),
                matching: find.byType(Image),
              )
              .evaluate()
              .toList(growable: false);
          for (final element in elements) {
            final Image widget = element.widget as Image;
            try {
              await precacheImage(widget.image, element)
                  .timeout(const Duration(seconds: 3));
            } catch (_) {}
          }
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        finalPngBytes = await rasterizeBoundaryToRgbPng(
          tester: tester,
          boundaryKey: framedKey,
          pixelRatio: device.outputPixelRatio,
          expectedWidthPx: device.outputExpectedWidthPx,
          expectedHeightPx: device.outputExpectedHeightPx,
          label: fileName,
        );
      } finally {
        tester.view.physicalSize = device.appPhysicalSize;
        tester.view.devicePixelRatio = device.appPixelRatio;
        tester.view.padding = device.physicalPadding;
        tester.view.viewPadding = device.physicalPadding;
      }

      writeValidatedRgbPng(
        finalPngBytes: finalPngBytes,
        relativeFolder: targetFolder,
        fileName: fileName,
      );
    } finally {
      debugDisableShadows = prevDisableShadows;
    }
  }

  /// Wybiera fotoprzykład 16:9 z Kat. B z niepustym polskim wyjaśnieniem (preferuje pytania dot. skrzyżowań).
  QuestionModel pickRichPhotoQuestion({
    bool preferIntersection = false,
    bool preferCompactYesNo = false,
  }) {
    final allB = QuestionRepository.instance.getAllQuestionsForLicense('B');
    if (preferIntersection) {
      final match = allB.where(
        (q) =>
            q.mediaType == MediaType.image &&
            q.mediaFileName.isNotEmpty &&
            q.points == 3 &&
            q.explanationPl.trim().length >= 30 &&
            (q.questionText['pl'] ?? '').toLowerCase().contains('skrzyżow'),
      );
      if (match.isNotEmpty) return match.first;
    }
    if (preferCompactYesNo) {
      final compactMatches = allB.where(
        (q) =>
            q.isYesNo &&
            q.mediaType == MediaType.image &&
            q.mediaFileName.isNotEmpty &&
            q.questionText['pl']!.trim().length <= 85 &&
            q.explanationPl.trim().length >= 40 &&
            q.explanationPl.trim().length <= 155,
      );
      if (compactMatches.isNotEmpty) return compactMatches.first;
    }
    return allB.firstWhere(
      (q) =>
          q.mediaType == MediaType.image &&
          q.mediaFileName.isNotEmpty &&
          !q.isYesNo &&
          q.explanationPl.trim().length >= 30,
      orElse: () => allB.firstWhere(
        (q) => q.mediaType == MediaType.image && q.mediaFileName.isNotEmpty,
      ),
    );
  }

  /// Tworzy pełny ustawowy arkusz WORD (20 podstawowych + 12 specjalistycznych = 74 pkt),
  /// ustawiając na 1. pozycji zdjęcie drogowe z tej samej puli podstawowej, aby
  /// symulator WORD wyświetlał pełny kadr 16:9 bez wymagania natywnego pluginu wideo.
  WordExamSheet buildDeterministicWordSheet() {
    final rawSheet = WordExamGenerator(
      questionRepository: QuestionRepository.instance,
    ).generateExamSync(
      category: LicenseCategory.b,
      random: math.Random(20261110),
    );
    final List<QuestionModel> reorderedBasic =
        List<QuestionModel>.from(rawSheet.basicQuestions);
    final int photoIdx = reorderedBasic.indexWhere(
      (q) => q.mediaType == MediaType.image && q.mediaFileName.isNotEmpty,
    );
    if (photoIdx > 0) {
      final picked = reorderedBasic.removeAt(photoIdx);
      reorderedBasic.insert(0, picked);
    }
    return WordExamSheet(
      category: rawSheet.category,
      format: ExamFormat.fullWord,
      basicQuestions: List<QuestionModel>.unmodifiable(reorderedBasic),
      specializedQuestions: rawSheet.specializedQuestions,
      generatedAt: rawSheet.generatedAt,
    );
  }

  for (final _DeviceSpec device in _kTargetDevices) {
    for (final AppLanguage language in _kTargetLanguages) {
      group('App Store Screenshots • ${device.label} • ${language.code.toUpperCase()}',
          () {
        testWidgets(
          '01 Dashboard Bento Grid (92% Readiness + 7-day Streak)',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
              seedReadiness92: true,
            );

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: const MyApp(),
                ),
              ),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 700));

            expect(find.byType(DashboardScreen), findsOneWidget);
            expect(find.text('92%'), findsOneWidget);
            expect(find.textContaining('7 '), findsWidgets);

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '01_dashboard_bento.png',
            );
          },
        );

        testWidgets(
          '02 Question 16:9 Media + Expanded Explanation Card',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
            );

            final QuestionModel q = pickRichPhotoQuestion(
              preferIntersection: false,
              preferCompactYesNo: true,
            );
            ensureLocalScenePhotoFor(q);

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: QuestionScreen(
                      kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                      index: <int>[q.lp],
                      akutlanyIndexPyt: 0,
                      indexKategorii: 7,
                      questionIds: <int>[q.id],
                      photoProviderBuilder: (_) => MemoryImage(scenePngBytes),
                    ),
                  ),
                ),
              ),
            );
            await _pumpFrames(tester, count: 5);

            // Zaznaczamy poprawną odpowiedź, aby rozwinęła się karta wyjaśnienia
            // bez przewijania pełnego kadru 16:9 poza górną krawędź ekranu.
            final int correctIdx = q.isYesNo
                ? (q.correctAnswer == 'Tak' ? 2 : 1)
                : switch (q.correctAnswer.trim().toUpperCase()) {
                    'A' => 1,
                    'B' => 2,
                    _ => 3,
                  };
            final Finder answerFinder = find.byKey(
              ValueKey(
                q.isYesNo
                    ? 'yes_no_option_$correctIdx'
                    : 'abc_option_$correctIdx',
              ),
            );
            await tester.ensureVisible(answerFinder);
            await tester.tap(answerFinder);
            await _pumpFrames(tester, count: 6);

            final Finder explanationFinder =
                find.byKey(const Key('exam_explanation_card'));
            expect(explanationFinder, findsOneWidget);
            await _pumpFrames(tester, count: 4);

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '02_question_16_9_explanation.png',
            );
          },
        );

        testWidgets(
          '03 AI Instructor Chat over Difficult Intersection Question',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
            );

            final QuestionModel q = pickRichPhotoQuestion(
              preferIntersection: true,
            );
            ensureLocalScenePhotoFor(q);
            final aiService = OfflineRuleBasedAiInstructorService(
              signRepository: RoadSignRepository.instance,
            );

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                    aiInstructorServiceProvider.overrideWithValue(aiService),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: QuestionScreen(
                      kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                      index: <int>[q.lp],
                      akutlanyIndexPyt: 0,
                      indexKategorii: 7,
                      questionIds: <int>[q.id],
                      photoProviderBuilder: (_) => MemoryImage(scenePngBytes),
                      aiInstructorService: aiService,
                    ),
                  ),
                ),
              ),
            );
            await _pumpFrames(tester, count: 5);

            await tester.tap(find.byKey(const Key('question_ask_ai_button')));
            await _pumpFrames(tester, count: 6);
            expect(find.byType(AiInstructorSheet), findsOneWidget);

            await tester.tap(
              find.byKey(
                Key('ai_quick_prompt_${AiQuickPrompt.simpleExplanation.name}'),
              ),
            );
            await _pumpFrames(tester, count: 6);

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '03_ai_instructor_intersection.png',
            );
          },
        );

        testWidgets(
          '04 WORD Exam Simulator 1:1 (20+12 Questions, 74 pts)',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
            );

            final sheet = buildDeterministicWordSheet();
            final q1 = sheet.questions.first;
            ensureLocalScenePhotoFor(q1);

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: ExamQuestionScreen(
                      kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                      index: sheet.rowIndices,
                      akutlanyIndexPyt: 0,
                      indexTestu: -1,
                      currentScore: 0,
                      examFormat: ExamFormat.fullWord,
                      photoProviderBuilder: (_) => MemoryImage(scenePngBytes),
                    ),
                  ),
                ),
              ),
            );
            await _pumpFrames(tester, count: 4);
            await tester.pump(const Duration(seconds: 2));

            // Zaznaczamy odpowiedź Tak/Nie, aby UI symulatora wyglądał jak w trakcie egzaminu
            final int optionVal = q1.correctAnswer == 'Tak' ? 2 : 1;
            await tester.tap(find.byKey(ValueKey('yes_no_option_$optionVal')));
            await _pumpFrames(tester, count: 3);

            if (device.appViewportLogicalSize.width >= 1024) {
              expect(
                find.byKey(const Key('desktop_word_exam_station_layout')),
                findsOneWidget,
              );
            } else {
              expect(
                find.textContaining(' / 32'),
                findsOneWidget,
              );
            }

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '04_exam_word_simulator.png',
            );
          },
        );

        testWidgets(
          '05 Exam Results Screen (EGZAMIN ZDANY 74/74 + Progress Ring)',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
            );

            final sheet = buildDeterministicWordSheet();
            expect(sheet.maxPoints, 74);

            final List<Map<String, dynamic>> perfectResults =
                sheet.questions.map((q) {
              return <String, dynamic>{
                'questionId': q.id,
                'rowIndex': q.lp,
                'question': q.getQuestion(language.code),
                'userAnswer': q.correctAnswer,
                'correctAnswer': q.correctAnswer,
                'isCorrect': true,
                'points': q.points,
                'pointsPossible': q.points,
                'thematicCategory': q.thematicCategory,
                'explanation': q.explanationPl,
              };
            }).toList(growable: false);

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: ExamResultsScreen(
                      score: 74,
                      totalQuestions: 32,
                      results: perfectResults,
                      elapsedDuration: const Duration(minutes: 14, seconds: 28),
                      kategoriaPrawaJazdy: LicenseCategory.b.legacyIndex,
                      examFormat: ExamFormat.fullWord,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle(const Duration(milliseconds: 800));

            expect(find.text('74 / 74'), findsOneWidget);
            expect(
              find.byKey(const Key('exam_result_status_title')),
              findsOneWidget,
            );

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '05_exam_results_74_74.png',
            );
          },
        );

        testWidgets(
          '06 Offline Road Signs Catalog + Practical Under Hood View',
          variant: TargetPlatformVariant(<TargetPlatform>{device.targetPlatform}),
          (tester) async {
            final GlobalKey boundaryKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: device,
              language: language,
            );

            // 6a: RoadSignsHomeScreen pokazujący moduł „Egzamin Praktyczny WORD”
            // (komora silnika 5 aut) oraz siatkę kategorii Znaków Drogowych Offline.
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                    appRouterProvider.overrideWith(
                      (ref) => createAppRouter(
                        ref,
                        initialLocation: '/knowledge',
                      ),
                    ),
                  ],
                  child: const MyApp(),
                ),
              ),
            );
            await _pumpFrames(tester, count: 6);
            expect(find.byType(RoadSignsHomeScreen), findsOneWidget);

            // Na ekranie telefonu przewijamy delikatnie tak, aby w jednym kadrze
            // mieściły się karta „Egzamin Praktyczny WORD (Komora silnika)”
            // oraz pierwszy rząd kafelków Znaków Drogowych Offline.
            if (device.appViewportLogicalSize.height < 1100) {
              await tester.drag(
                find.byType(SingleChildScrollView).first,
                const Offset(0, -250),
              );
              await _pumpFrames(tester, count: 4);
            }

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: boundaryKey,
              device: device,
              language: language,
              fileName: '06_signs_and_under_hood.png',
            );

            // 6b: Dedykowany widok „Pod Maską Aut WORD” z interaktywną komorą silnika.
            final GlobalKey hoodKey = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: hoodKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: const PracticalExamScreen(
                      initialSection: PracticalExamSection.yardTask1,
                      initialCar: ExamCarModel.hyundaiI20,
                      drawSeed: 7,
                    ),
                  ),
                ),
              ),
            );
            await _pumpFrames(tester, count: 6);
            expect(find.byType(PracticalExamScreen), findsOneWidget);

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: hoodKey,
              device: device,
              language: language,
              fileName: '06b_under_hood_word_car.png',
            );
          },
        );
      });
    }
  }

  // Dedykowane zrzuty Paywall PRO na App Store Connect (Review Information + wersja w ramce)
  final _DeviceSpec iphoneDevice = _kTargetDevices.first;
  for (final AppLanguage language in _kTargetLanguages) {
    group(
      'App Store IAP Review Paywall • ${iphoneDevice.label} • ${language.code.toUpperCase()}',
      () {
        testWidgets(
          '07 Paywall PRO Screen (3 plans, 7.99 / 19.99 / 29.99 PLN + Apple Review Footer)',
          variant: TargetPlatformVariant(
            <TargetPlatform>{iphoneDevice.targetPlatform},
          ),
          (tester) async {
            final GlobalKey paywallKey = GlobalKey();
            final prefs = await setupEnvironment(
              tester,
              device: iphoneDevice,
              language: language,
            );
            await tester.runAsync(() async {
              await prefs.setBool(SubscriptionService.keyDevSimEnabled, false);
              await prefs.setBool(SubscriptionService.keyIsProUser, false);
              await prefs.remove(SubscriptionService.keyActivePlan);
            });
            SubscriptionService.instance.loadFromPrefs(prefs);

            await tester.pumpWidget(
              RepaintBoundary(
                key: paywallKey,
                child: ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                    subscriptionBillingGatewayProvider.overrideWithValue(
                      SimulatedSubscriptionBillingGateway(prefs: prefs),
                    ),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    home: const PaywallScreen(
                      initialPlan: PaywallPlan.quarterly,
                    ),
                  ),
                ),
              ),
            );
            await _pumpFrames(tester, count: 6);
            expect(find.byType(PaywallScreen), findsOneWidget);
            expect(
              find.byKey(const Key('paywall_dev_sim_card')),
              findsNothing,
            );

            // Przewijamy dokładnie pod kartę Hero tak, by od góry kadru widniały:
            // „Wybierz swój plan”, wszystkie 3 plany (7,99 / 19,99 / 29,99 PLN),
            // przycisk CTA, Regulamin, Polityka Prywatności, „Przywróć zakupy” i stopka Apple 3.1.2.
            final Finder scrollFinder = find.byType(SingleChildScrollView).first;
            final Finder plansHeaderFinder = find.text(T.t('Wybierz swój plan'));
            final double deltaY = tester.getTopLeft(plansHeaderFinder).dy -
                tester.getTopLeft(scrollFinder).dy -
                2.0;
            final ScrollableState scrollableState =
                Scrollable.of(plansHeaderFinder.evaluate().first);
            scrollableState.position.jumpTo(
              deltaY.clamp(0.0, scrollableState.position.maxScrollExtent),
            );
            await _pumpFrames(tester, count: 4);

            await captureBoundaryToFile(
              tester: tester,
              boundaryKey: paywallKey,
              device: iphoneDevice,
              language: language,
              fileName: 'paywall_iphone_mockup.png',
              copyOverride: _kPaywallMarketingCopy,
              outputFolderOverride:
                  'iap_review${Platform.pathSeparator}${language.code}',
              rawDeviceScreenOutputFileName: 'paywall_review_iphone.png',
            );
          },
        );
      },
    );
  }
}
