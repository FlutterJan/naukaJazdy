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
  });

  factory RoadSignModel.fromJson(Map<String, dynamic> json) {
    return RoadSignModel(
      code: (json['code'] as String? ?? '').trim(),
      category: (json['category'] as String? ?? '').trim(),
      namePl: (json['namePl'] as String? ?? '').trim(),
      nameEn: (json['nameEn'] as String? ?? '').trim(),
      nameDe: (json['nameDe'] as String? ?? '').trim(),
      nameUk: (json['nameUk'] as String? ?? '').trim(),
      descriptionPl: (json['descriptionPl'] as String? ?? '').trim(),
      legalRule: (json['legalRule'] as String? ?? '').trim(),
      svgOrIconType: (json['svgOrIconType'] as String? ?? '').trim(),
      imageUrl: (json['imageUrl'] as String?)?.trim(),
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
        other.imageUrl == imageUrl;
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
      );
}

