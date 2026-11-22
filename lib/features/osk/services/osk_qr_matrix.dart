import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Niemodyfikowalna macierz binarnego kodu QR zgodnego ze standardem ISO/IEC 18004
/// (tryb Byte, poziom korekcji błędów L, wersje 1–25).
@immutable
class OskQrMatrix {
  final int version;
  final int size;
  final List<bool> modules;

  const OskQrMatrix({
    required this.version,
    required this.size,
    required this.modules,
  });

  /// Zwraca `true`, jeśli moduł w wierszu [row] i kolumnie [col] jest ciemny.
  bool isDark(int row, int col) => modules[row * size + col];

  /// Generuje poprawny, skanowalny kod QR dla dowolnego tekstu UTF-8 (do ~1273 bajtów).
  factory OskQrMatrix.fromText(String text) {
    final Uint8List dataBytes = Uint8List.fromList(utf8.encode(text));
    final int version = _selectVersion(dataBytes.length);
    final int size = version * 4 + 17;

    final _QrSpec spec = _qrSpecs[version];
    final Uint8List codewords = _encodeDataAndEc(dataBytes, version, spec);
    final List<bool> bitStream = _bytesToBits(codewords, spec.remainderBits);

    final List<bool?> grid = List<bool?>.filled(size * size, null);
    final List<bool> isFunction = List<bool>.filled(size * size, false);

    _placeFinderPatterns(grid, isFunction, size);
    _placeAlignmentPatterns(grid, isFunction, version, size);
    _placeTimingPatterns(grid, isFunction, size);
    _placeDarkModule(grid, isFunction, version, size);
    _reserveFormatAreas(isFunction, size);
    if (version >= 7) {
      _reserveVersionAreas(isFunction, size);
    }

    _placeDataBits(grid, isFunction, bitStream, size);

    int bestMask = 0;
    int bestPenalty = 1 << 30;
    List<bool>? bestModules;

    for (int mask = 0; mask < 8; mask++) {
      final List<bool> candidate = List<bool>.generate(size * size, (int idx) {
        final bool base = grid[idx] ?? false;
        if (isFunction[idx]) {
          return base;
        }
        final int r = idx ~/ size;
        final int c = idx % size;
        return _maskBit(mask, r, c) ? !base : base;
      });
      _writeFormatInfo(candidate, size, mask);
      if (version >= 7) {
        _writeVersionInfo(candidate, size, version);
      }
      final int penalty = _computePenalty(candidate, size);
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        bestMask = mask;
        bestModules = candidate;
      }
    }

    assert(bestMask >= 0);
    return OskQrMatrix(
      version: version,
      size: size,
      modules: List<bool>.unmodifiable(bestModules!),
    );
  }

  static int _selectVersion(int byteLength) {
    for (int v = 1; v < _qrSpecs.length; v++) {
      final int headerBits = 4 + (v <= 9 ? 8 : 16);
      final int capacityBits = _qrSpecs[v].totalDataCodewords * 8;
      if (headerBits + byteLength * 8 <= capacityBits) {
        return v;
      }
    }
    throw ArgumentError(
      'Dane są zbyt długie dla kodu QR ($byteLength B).',
    );
  }

  static Uint8List _encodeDataAndEc(
    Uint8List dataBytes,
    int version,
    _QrSpec spec,
  ) {
    final List<int> bits = <int>[];
    void pushBits(int value, int count) {
      for (int i = count - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    // Mode indicator: Byte (0100)
    pushBits(0x4, 4);
    // Character count indicator
    pushBits(dataBytes.length, version <= 9 ? 8 : 16);
    for (final int b in dataBytes) {
      pushBits(b, 8);
    }

    final int maxDataBits = spec.totalDataCodewords * 8;
    final int terminator = math.min(4, maxDataBits - bits.length);
    for (int i = 0; i < terminator; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final List<int> dataCodewords = <int>[];
    for (int i = 0; i < bits.length; i += 8) {
      int byteVal = 0;
      for (int j = 0; j < 8; j++) {
        byteVal = (byteVal << 1) | bits[i + j];
      }
      dataCodewords.add(byteVal);
    }

    const List<int> padBytes = <int>[0xEC, 0x11];
    int padIdx = 0;
    while (dataCodewords.length < spec.totalDataCodewords) {
      dataCodewords.add(padBytes[padIdx % 2]);
      padIdx++;
    }

    // Podział na bloki i wyliczenie Reed-Solomon ECC
    final List<List<int>> dataBlocks = <List<int>>[];
    final List<List<int>> ecBlocks = <List<int>>[];
    final Uint8List rsGen = _reedSolomonGenerator(spec.ecCodewordsPerBlock);

    int offset = 0;
    for (int i = 0; i < spec.group1Blocks; i++) {
      final List<int> block =
          dataCodewords.sublist(offset, offset + spec.group1DataCodewords);
      offset += spec.group1DataCodewords;
      dataBlocks.add(block);
      ecBlocks.add(_computeReedSolomon(block, rsGen));
    }
    for (int i = 0; i < spec.group2Blocks; i++) {
      final List<int> block =
          dataCodewords.sublist(offset, offset + spec.group2DataCodewords);
      offset += spec.group2DataCodewords;
      dataBlocks.add(block);
      ecBlocks.add(_computeReedSolomon(block, rsGen));
    }

    final List<int> interleaved = <int>[];
    final int maxDataLen =
        math.max(spec.group1DataCodewords, spec.group2DataCodewords);
    for (int i = 0; i < maxDataLen; i++) {
      for (final List<int> block in dataBlocks) {
        if (i < block.length) {
          interleaved.add(block[i]);
        }
      }
    }
    for (int i = 0; i < spec.ecCodewordsPerBlock; i++) {
      for (final List<int> ec in ecBlocks) {
        interleaved.add(ec[i]);
      }
    }

    return Uint8List.fromList(interleaved);
  }

  static List<bool> _bytesToBits(Uint8List bytes, int remainderBits) {
    final List<bool> bits = <bool>[];
    for (final int b in bytes) {
      for (int i = 7; i >= 0; i--) {
        bits.add(((b >> i) & 1) == 1);
      }
    }
    for (int i = 0; i < remainderBits; i++) {
      bits.add(false);
    }
    return bits;
  }

  static void _placeFinderPatterns(
    List<bool?> grid,
    List<bool> isFunction,
    int size,
  ) {
    void placeOne(int top, int left) {
      for (int dr = -1; dr <= 7; dr++) {
        for (int dc = -1; dc <= 7; dc++) {
          final int r = top + dr;
          final int c = left + dc;
          if (r < 0 || r >= size || c < 0 || c >= size) continue;
          final bool inBox = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          final bool dark = inBox &&
              (dr == 0 ||
                  dr == 6 ||
                  dc == 0 ||
                  dc == 6 ||
                  (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4));
          grid[r * size + c] = dark;
          isFunction[r * size + c] = true;
        }
      }
    }

    placeOne(0, 0);
    placeOne(0, size - 7);
    placeOne(size - 7, 0);
  }

  static void _placeAlignmentPatterns(
    List<bool?> grid,
    List<bool> isFunction,
    int version,
    int size,
  ) {
    final List<int> positions = _alignmentPositions[version];
    if (positions.isEmpty) return;

    for (final int rCenter in positions) {
      for (final int cCenter in positions) {
        final bool overlapsFinder =
            (rCenter <= 8 && cCenter <= 8) ||
                (rCenter <= 8 && cCenter >= size - 9) ||
                (rCenter >= size - 9 && cCenter <= 8);
        if (overlapsFinder) continue;

        for (int dr = -2; dr <= 2; dr++) {
          for (int dc = -2; dc <= 2; dc++) {
            final int r = rCenter + dr;
            final int c = cCenter + dc;
            final bool dark = dr == -2 ||
                dr == 2 ||
                dc == -2 ||
                dc == 2 ||
                (dr == 0 && dc == 0);
            grid[r * size + c] = dark;
            isFunction[r * size + c] = true;
          }
        }
      }
    }
  }

  static void _placeTimingPatterns(
    List<bool?> grid,
    List<bool> isFunction,
    int size,
  ) {
    for (int i = 8; i < size - 8; i++) {
      final bool dark = i.isEven;
      if (!isFunction[6 * size + i]) {
        grid[6 * size + i] = dark;
        isFunction[6 * size + i] = true;
      }
      if (!isFunction[i * size + 6]) {
        grid[i * size + 6] = dark;
        isFunction[i * size + 6] = true;
      }
    }
  }

  static void _placeDarkModule(
    List<bool?> grid,
    List<bool> isFunction,
    int version,
    int size,
  ) {
    final int r = 4 * version + 9;
    grid[r * size + 8] = true;
    isFunction[r * size + 8] = true;
  }

  static void _reserveFormatAreas(List<bool> isFunction, int size) {
    for (int i = 0; i <= 8; i++) {
      if (i != 6) {
        isFunction[8 * size + i] = true;
        isFunction[i * size + 8] = true;
      }
    }
    for (int i = size - 8; i < size; i++) {
      isFunction[8 * size + i] = true;
    }
    for (int i = size - 7; i < size; i++) {
      isFunction[i * size + 8] = true;
    }
  }

  static void _reserveVersionAreas(List<bool> isFunction, int size) {
    for (int i = 0; i < 6; i++) {
      for (int j = 0; j < 3; j++) {
        isFunction[i * size + (size - 11 + j)] = true;
        isFunction[(size - 11 + j) * size + i] = true;
      }
    }
  }

  static void _placeDataBits(
    List<bool?> grid,
    List<bool> isFunction,
    List<bool> bits,
    int size,
  ) {
    int bitIndex = 0;
    bool upward = true;
    for (int right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (int step = 0; step < size; step++) {
        final int r = upward ? (size - 1 - step) : step;
        for (int offset = 0; offset < 2; offset++) {
          final int c = right - offset;
          final int idx = r * size + c;
          if (!isFunction[idx]) {
            grid[idx] = bitIndex < bits.length ? bits[bitIndex] : false;
            bitIndex++;
          }
        }
      }
      upward = !upward;
    }
  }

  static bool _maskBit(int mask, int r, int c) {
    return switch (mask) {
      0 => (r + c) % 2 == 0,
      1 => r % 2 == 0,
      2 => c % 3 == 0,
      3 => (r + c) % 3 == 0,
      4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
      5 => ((r * c) % 2) + ((r * c) % 3) == 0,
      6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
      7 => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
      _ => false,
    };
  }

  static void _writeFormatInfo(List<bool> modules, int size, int mask) {
    // ECC Level L = 01
    final int data = (1 << 3) | mask;
    int rem = data;
    for (int i = 0; i < 10; i++) {
      rem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537);
    }
    final int bits = ((data << 10) | rem) ^ 0x5412;

    for (int i = 0; i <= 5; i++) {
      modules[8 * size + i] = ((bits >> i) & 1) == 1;
    }
    modules[8 * size + 7] = ((bits >> 6) & 1) == 1;
    modules[8 * size + 8] = ((bits >> 7) & 1) == 1;
    modules[7 * size + 8] = ((bits >> 8) & 1) == 1;
    for (int i = 9; i < 15; i++) {
      modules[(14 - i) * size + 8] = ((bits >> i) & 1) == 1;
    }

    for (int i = 0; i < 8; i++) {
      modules[8 * size + (size - 1 - i)] = ((bits >> i) & 1) == 1;
    }
    for (int i = 8; i < 15; i++) {
      modules[(size - 15 + i) * size + 8] = ((bits >> i) & 1) == 1;
    }
  }

  static void _writeVersionInfo(List<bool> modules, int size, int version) {
    int rem = version;
    for (int i = 0; i < 12; i++) {
      rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25);
    }
    final int bits = (version << 12) | rem;
    for (int i = 0; i < 18; i++) {
      final bool dark = ((bits >> i) & 1) == 1;
      final int r = i ~/ 3;
      final int c = size - 11 + (i % 3);
      modules[r * size + c] = dark;
      modules[c * size + r] = dark;
    }
  }

  static int _computePenalty(List<bool> modules, int size) {
    int penalty = 0;
    // Reguła 1: ciągi >= 5 jednakowych modułów w wierszach i kolumnach
    for (int r = 0; r < size; r++) {
      int runRow = 1;
      int runCol = 1;
      for (int c = 1; c < size; c++) {
        if (modules[r * size + c] == modules[r * size + c - 1]) {
          runRow++;
        } else {
          if (runRow >= 5) penalty += 3 + (runRow - 5);
          runRow = 1;
        }
        if (modules[c * size + r] == modules[(c - 1) * size + r]) {
          runCol++;
        } else {
          if (runCol >= 5) penalty += 3 + (runCol - 5);
          runCol = 1;
        }
      }
      if (runRow >= 5) penalty += 3 + (runRow - 5);
      if (runCol >= 5) penalty += 3 + (runCol - 5);
    }

    // Reguła 2: bloki 2x2
    for (int r = 0; r < size - 1; r++) {
      for (int c = 0; c < size - 1; c++) {
        final bool v = modules[r * size + c];
        if (modules[r * size + c + 1] == v &&
            modules[(r + 1) * size + c] == v &&
            modules[(r + 1) * size + c + 1] == v) {
          penalty += 3;
        }
      }
    }

    // Reguła 4: proporcja ciemnych modułów do 50%
    int darkCount = 0;
    for (final bool m in modules) {
      if (m) darkCount++;
    }
    final int total = size * size;
    final int k = ((darkCount * 20 - total * 10).abs()) ~/ total;
    penalty += k * 10;
    return penalty;
  }

  static Uint8List _reedSolomonGenerator(int degree) {
    Uint8List result = Uint8List.fromList(<int>[1]);
    int root = 1;
    for (int i = 0; i < degree; i++) {
      final Uint8List next = Uint8List(result.length + 1);
      for (int j = 0; j < result.length; j++) {
        next[j] ^= result[j];
        next[j + 1] ^= _gfMultiply(result[j], root);
      }
      result = next;
      root = _gfMultiply(root, 2);
    }
    return result;
  }

  static List<int> _computeReedSolomon(List<int> data, Uint8List generator) {
    final int ecLen = generator.length - 1;
    final List<int> rem = List<int>.filled(ecLen, 0);
    for (final int b in data) {
      final int factor = b ^ rem[0];
      for (int i = 0; i < ecLen - 1; i++) {
        rem[i] = rem[i + 1];
      }
      rem[ecLen - 1] = 0;
      for (int i = 0; i < ecLen; i++) {
        rem[i] ^= _gfMultiply(generator[i + 1], factor);
      }
    }
    return rem;
  }

  static int _gfMultiply(int x, int y) {
    int z = 0;
    for (int i = 7; i >= 0; i--) {
      z = (z << 1) ^ ((z >> 7) * 0x11D);
      z ^= ((y >> i) & 1) * x;
    }
    return z;
  }
}

class _QrSpec {
  final int totalDataCodewords;
  final int ecCodewordsPerBlock;
  final int group1Blocks;
  final int group1DataCodewords;
  final int group2Blocks;
  final int group2DataCodewords;
  final int remainderBits;

  const _QrSpec({
    required this.totalDataCodewords,
    required this.ecCodewordsPerBlock,
    required this.group1Blocks,
    required this.group1DataCodewords,
    this.group2Blocks = 0,
    this.group2DataCodewords = 0,
    this.remainderBits = 0,
  });
}

// Specyfikacja QR ECC-L dla wersji 1..25 (ISO/IEC 18004)
const List<_QrSpec> _qrSpecs = <_QrSpec>[
  _QrSpec(totalDataCodewords: 0, ecCodewordsPerBlock: 0, group1Blocks: 0, group1DataCodewords: 0),
  _QrSpec(totalDataCodewords: 19, ecCodewordsPerBlock: 7, group1Blocks: 1, group1DataCodewords: 19),
  _QrSpec(totalDataCodewords: 34, ecCodewordsPerBlock: 10, group1Blocks: 1, group1DataCodewords: 34, remainderBits: 7),
  _QrSpec(totalDataCodewords: 55, ecCodewordsPerBlock: 15, group1Blocks: 1, group1DataCodewords: 55, remainderBits: 7),
  _QrSpec(totalDataCodewords: 80, ecCodewordsPerBlock: 20, group1Blocks: 1, group1DataCodewords: 80, remainderBits: 7),
  _QrSpec(totalDataCodewords: 108, ecCodewordsPerBlock: 26, group1Blocks: 1, group1DataCodewords: 108, remainderBits: 7),
  _QrSpec(totalDataCodewords: 136, ecCodewordsPerBlock: 18, group1Blocks: 2, group1DataCodewords: 68, remainderBits: 7),
  _QrSpec(totalDataCodewords: 156, ecCodewordsPerBlock: 20, group1Blocks: 2, group1DataCodewords: 78),
  _QrSpec(totalDataCodewords: 194, ecCodewordsPerBlock: 24, group1Blocks: 2, group1DataCodewords: 97),
  _QrSpec(totalDataCodewords: 232, ecCodewordsPerBlock: 30, group1Blocks: 2, group1DataCodewords: 116),
  _QrSpec(totalDataCodewords: 274, ecCodewordsPerBlock: 18, group1Blocks: 2, group1DataCodewords: 68, group2Blocks: 2, group2DataCodewords: 69),
  _QrSpec(totalDataCodewords: 324, ecCodewordsPerBlock: 20, group1Blocks: 4, group1DataCodewords: 81),
  _QrSpec(totalDataCodewords: 370, ecCodewordsPerBlock: 24, group1Blocks: 2, group1DataCodewords: 92, group2Blocks: 2, group2DataCodewords: 93),
  _QrSpec(totalDataCodewords: 428, ecCodewordsPerBlock: 26, group1Blocks: 4, group1DataCodewords: 107),
  _QrSpec(totalDataCodewords: 461, ecCodewordsPerBlock: 30, group1Blocks: 3, group1DataCodewords: 115, group2Blocks: 1, group2DataCodewords: 116, remainderBits: 3),
  _QrSpec(totalDataCodewords: 523, ecCodewordsPerBlock: 22, group1Blocks: 5, group1DataCodewords: 87, group2Blocks: 1, group2DataCodewords: 88, remainderBits: 3),
  _QrSpec(totalDataCodewords: 589, ecCodewordsPerBlock: 24, group1Blocks: 5, group1DataCodewords: 98, group2Blocks: 1, group2DataCodewords: 99, remainderBits: 3),
  _QrSpec(totalDataCodewords: 647, ecCodewordsPerBlock: 28, group1Blocks: 1, group1DataCodewords: 107, group2Blocks: 5, group2DataCodewords: 108, remainderBits: 3),
  _QrSpec(totalDataCodewords: 721, ecCodewordsPerBlock: 30, group1Blocks: 5, group1DataCodewords: 120, group2Blocks: 1, group2DataCodewords: 121, remainderBits: 3),
  _QrSpec(totalDataCodewords: 795, ecCodewordsPerBlock: 28, group1Blocks: 3, group1DataCodewords: 113, group2Blocks: 4, group2DataCodewords: 114, remainderBits: 3),
  _QrSpec(totalDataCodewords: 861, ecCodewordsPerBlock: 28, group1Blocks: 3, group1DataCodewords: 107, group2Blocks: 5, group2DataCodewords: 108, remainderBits: 3),
  _QrSpec(totalDataCodewords: 932, ecCodewordsPerBlock: 28, group1Blocks: 4, group1DataCodewords: 116, group2Blocks: 4, group2DataCodewords: 117, remainderBits: 4),
  _QrSpec(totalDataCodewords: 1006, ecCodewordsPerBlock: 28, group1Blocks: 2, group1DataCodewords: 111, group2Blocks: 7, group2DataCodewords: 112, remainderBits: 4),
  _QrSpec(totalDataCodewords: 1094, ecCodewordsPerBlock: 30, group1Blocks: 4, group1DataCodewords: 121, group2Blocks: 5, group2DataCodewords: 122, remainderBits: 4),
  _QrSpec(totalDataCodewords: 1174, ecCodewordsPerBlock: 30, group1Blocks: 6, group1DataCodewords: 117, group2Blocks: 4, group2DataCodewords: 118, remainderBits: 4),
  _QrSpec(totalDataCodewords: 1276, ecCodewordsPerBlock: 26, group1Blocks: 8, group1DataCodewords: 106, group2Blocks: 4, group2DataCodewords: 107, remainderBits: 4),
];

const List<List<int>> _alignmentPositions = <List<int>>[
  <int>[],
  <int>[],
  <int>[6, 18],
  <int>[6, 22],
  <int>[6, 26],
  <int>[6, 30],
  <int>[6, 34],
  <int>[6, 22, 38],
  <int>[6, 24, 42],
  <int>[6, 26, 46],
  <int>[6, 28, 50],
  <int>[6, 30, 54],
  <int>[6, 32, 58],
  <int>[6, 34, 62],
  <int>[6, 26, 46, 66],
  <int>[6, 26, 48, 70],
  <int>[6, 26, 50, 74],
  <int>[6, 30, 54, 78],
  <int>[6, 30, 56, 82],
  <int>[6, 30, 58, 86],
  <int>[6, 34, 62, 90],
  <int>[6, 28, 50, 72, 94],
  <int>[6, 26, 50, 74, 98],
  <int>[6, 30, 54, 78, 102],
  <int>[6, 28, 54, 80, 106],
  <int>[6, 32, 58, 84, 110],
];

/// Własny wektorowy renderer kodu QR (`CustomPainter`) bez zależności zewnętrznych.
class OskQrCodePainter extends CustomPainter {
  final OskQrMatrix matrix;
  final Color foregroundColor;
  final Color backgroundColor;
  final int quietZoneModules;

  const OskQrCodePainter({
    required this.matrix,
    this.foregroundColor = const Color(0xFF0F172A),
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.quietZoneModules = 3,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final Paint bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final int totalModules = matrix.size + quietZoneModules * 2;
    final double cellSize = side / totalModules;
    final double originX = (size.width - side) / 2 + quietZoneModules * cellSize;
    final double originY = (size.height - side) / 2 + quietZoneModules * cellSize;

    final Paint fgPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (int r = 0; r < matrix.size; r++) {
      for (int c = 0; c < matrix.size; c++) {
        if (matrix.isDark(r, c)) {
          canvas.drawRect(
            Rect.fromLTWH(
              originX + c * cellSize,
              originY + r * cellSize,
              cellSize + 0.25,
              cellSize + 0.25,
            ),
            fgPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant OskQrCodePainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.foregroundColor != foregroundColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.quietZoneModules != quietZoneModules;
  }
}

/// Widżet prezentujący wyrenderowany wektorowo kod QR z ramką wysokiego kontrastu.
class OskQrCodeView extends StatelessWidget {
  final OskQrMatrix matrix;
  final double size;
  final Color foregroundColor;
  final Color backgroundColor;

  const OskQrCodeView({
    super.key,
    required this.matrix,
    this.size = 220,
    this.foregroundColor = const Color(0xFF0F172A),
    this.backgroundColor = const Color(0xFFFFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Kod QR synchronizacji postępów OSK (wersja ${matrix.version})',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFCBD5E1),
            width: 1.5,
          ),
        ),
        child: CustomPaint(
          painter: OskQrCodePainter(
            matrix: matrix,
            foregroundColor: foregroundColor,
            backgroundColor: backgroundColor,
          ),
          size: Size.square(size - 20),
        ),
      ),
    );
  }
}
