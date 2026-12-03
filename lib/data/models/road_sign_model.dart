import 'package:flutter/foundation.dart';

/// Niezmienny model pojedynczego polskiego znaku drogowego wczytywanego z JSON.
@immutable
class RoadSignModel {
  final String code;
  final String category;
  final String namePl;
  final String nameEn;
  final String nameDe;
  final String nameUk;
  final String descriptionPl;
  final String legalRule;
  final String svgOrIconType;
  final String? imageUrl;
  final String officialAssetPath;
  final String signShape;
  final String wordTrapNotePl;
  final String penaltyInfoPl;
  final List<String> confusedWithCodes;

  const RoadSignModel({
    required this.code,
    required this.category,
    required this.namePl,
    required this.nameEn,
    required this.nameDe,
    required this.nameUk,
    required this.descriptionPl,
    required this.legalRule,
    required this.svgOrIconType,
    this.imageUrl,
    this.officialAssetPath = '',
    this.signShape = '',
    this.wordTrapNotePl = '',
    this.penaltyInfoPl = '',
    this.confusedWithCodes = const <String>[],
  });

  /// Buduje domyślną ścieżkę lokalnego pliku PNG dla podanego kodu znaku.
  static String defaultOfficialAssetPath(String code) =>
      defaultPngAssetPath(code);

  /// Buduje domyślną ścieżkę lokalnego pliku PNG pobranego ze znaki-drogowe.pl.
  static String defaultPngAssetPath(String code) {
    final String normalized = code.trim().replaceAll('/', '_').replaceAll(' ', '_');
    if (normalized.isEmpty) return '';
    return 'assets/signs_png/$normalized.png';
  }

  factory RoadSignModel.fromJson(Map<String, dynamic> json) {
    final String parsedCode = (json['code'] as String? ?? '').trim();
    final String rawAssetPath = (json['officialAssetPath'] as String? ?? '').trim();
    final String rawImageUrl = (json['imageUrl'] as String? ?? '').trim();
    final String normalizedOfficialAssetPath = (rawAssetPath.isEmpty ||
            rawAssetPath.startsWith('assets/signs_svg/') ||
            rawAssetPath.toLowerCase().endsWith('.svg'))
        ? defaultPngAssetPath(parsedCode)
        : rawAssetPath;
    final List<dynamic>? rawConfused = json['confusedWithCodes'] as List<dynamic>?;
    final List<String> parsedConfused = rawConfused == null
        ? const <String>[]
        : List<String>.unmodifiable(
            rawConfused
                .whereType<String>()
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty),
          );

    return RoadSignModel(
      code: parsedCode,
      category: (json['category'] as String? ?? '').trim(),
      namePl: (json['namePl'] as String? ?? '').trim(),
      nameEn: (json['nameEn'] as String? ?? '').trim(),
      nameDe: (json['nameDe'] as String? ?? '').trim(),
      nameUk: (json['nameUk'] as String? ?? '').trim(),
      descriptionPl: (json['descriptionPl'] as String? ?? '').trim(),
      legalRule: (json['legalRule'] as String? ?? '').trim(),
      svgOrIconType: (json['svgOrIconType'] as String? ?? '').trim(),
      imageUrl: rawImageUrl.isNotEmpty
          ? rawImageUrl
          : defaultPngAssetPath(parsedCode),
      officialAssetPath: normalizedOfficialAssetPath,
      signShape: (json['signShape'] as String? ?? '').trim(),
      wordTrapNotePl: (json['wordTrapNotePl'] as String? ?? '').trim(),
      penaltyInfoPl: (json['penaltyInfoPl'] as String? ?? '').trim(),
      confusedWithCodes: parsedConfused,
    );
  }

  /// Zwraca zlokalizowaną nazwę znaku dla kodu języka (`0=PL`, `1=EN`, `2=DE`, `3=UK`)
  /// z bezpiecznym fallbackiem do języka polskiego.
  String getLocalizedName(int languageIndex) {
    final String candidate = switch (languageIndex) {
      1 => nameEn,
      2 => nameDe,
      3 => nameUk,
      _ => namePl,
    };
    return candidate.isNotEmpty ? candidate : namePl;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoadSignModel &&
        other.code == code &&
        other.category == category &&
        other.namePl == namePl &&
        other.nameEn == nameEn &&
        other.nameDe == nameDe &&
        other.nameUk == nameUk &&
        other.descriptionPl == descriptionPl &&
        other.legalRule == legalRule &&
        other.svgOrIconType == svgOrIconType &&
        other.imageUrl == imageUrl &&
        other.officialAssetPath == officialAssetPath &&
        other.signShape == signShape &&
        other.wordTrapNotePl == wordTrapNotePl &&
        other.penaltyInfoPl == penaltyInfoPl &&
        listEquals(other.confusedWithCodes, confusedWithCodes);
  }

  @override
  int get hashCode => Object.hash(
        code,
        category,
        namePl,
        nameEn,
        nameDe,
        nameUk,
        descriptionPl,
        legalRule,
        svgOrIconType,
        imageUrl,
        officialAssetPath,
        signShape,
        wordTrapNotePl,
        penaltyInfoPl,
        Object.hashAll(confusedWithCodes),
      );
}

