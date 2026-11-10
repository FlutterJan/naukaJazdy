import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';

/// Provider udostępniający singleton [RoadSignRepository].
final roadSignRepositoryProvider = Provider<RoadSignRepository>(
  (ref) => RoadSignRepository.instance,
);

/// Repozytorium znaków drogowych wczytujące lokalny plik `assets/road_signs_pl.json`
/// w 100% offline z cache'em w pamięci RAM.
class RoadSignRepository {
  static const String assetPath = 'assets/road_signs_pl.json';

  static final RoadSignRepository instance = RoadSignRepository._internal();

  factory RoadSignRepository() => instance;

  RoadSignRepository._internal();

  @visibleForTesting
  RoadSignRepository.detached();

  Future<void>? _initFuture;
  bool _isInitialized = false;

  List<RoadSignModel> _allSigns = const <RoadSignModel>[];
  Map<String, List<RoadSignModel>> _signsByCategory =
      const <String, List<RoadSignModel>>{};
  Map<String, RoadSignModel> _signsByCode = const <String, RoadSignModel>{};

  bool get isInitialized => _isInitialized;
  List<RoadSignModel> get allSigns => _allSigns;

  /// Jednorazowo wczytuje i parsuje `assets/road_signs_pl.json`.
  Future<void> ensureInitialized() {
    if (_isInitialized) {
      return Future<void>.value();
    }
    return _initFuture ??= _loadFromAssets();
  }

  Future<void> _loadFromAssets() async {
    try {
      final String rawJson = await rootBundle.loadString(assetPath);
      parseFromJsonString(rawJson);
    } catch (_) {
      _initFuture = null;
      rethrow;
    }
  }

  /// Parsuje dane z ciągu JSON (również do bezpośredniego testowania).
  @visibleForTesting
  void parseFromJsonString(String rawJson) {
    final dynamic decoded = jsonDecode(rawJson);
    final List<dynamic> rawSigns;
    if (decoded is Map<String, dynamic>) {
      rawSigns = decoded['signs'] as List<dynamic>? ?? const <dynamic>[];
    } else if (decoded is List<dynamic>) {
      rawSigns = decoded;
    } else {
      rawSigns = const <dynamic>[];
    }

    final List<RoadSignModel> all = <RoadSignModel>[];
    final Map<String, List<RoadSignModel>> grouped =
        <String, List<RoadSignModel>>{};
    final Map<String, RoadSignModel> byCode = <String, RoadSignModel>{};

    for (final item in rawSigns) {
      if (item is Map<String, dynamic>) {
        final sign = RoadSignModel.fromJson(item);
        if (sign.code.isEmpty) continue;
        all.add(sign);
        (grouped[sign.category] ??= <RoadSignModel>[]).add(sign);
        byCode[sign.code.trim().toUpperCase()] = sign;
      }
    }

    _allSigns = List<RoadSignModel>.unmodifiable(all);
    _signsByCategory = Map<String, List<RoadSignModel>>.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<RoadSignModel>.unmodifiable(entry.value),
    });
    _signsByCode = Map<String, RoadSignModel>.unmodifiable(byCode);
    _isInitialized = true;
  }

  /// Zwraca listę znaków dla danej kategorii w czasie O(1).
  List<RoadSignModel> getSignsForCategory(String categoryId) {
    final String normalized = resolveCategoryId(categoryId);
    return _signsByCategory[normalized] ?? const <RoadSignModel>[];
  }

  /// Zwraca znak o dokładnym kodzie (bez względu na wielkość liter) w czasie O(1).
  RoadSignModel? getSignByCode(String code) {
    return _signsByCode[code.trim().toUpperCase()];
  }

  /// Mapuje zarówno identyfikatory kategorii (`'warning'`, `'prohibition'`, ...),
  /// jak i starsze adresy URL ze scrapera dla pełnej kompatybilności wstecznej.
  static String resolveCategoryId(String categoryOrUrl) {
    final String lower = categoryOrUrl.trim().toLowerCase();
    if (_knownCategoryIds.contains(lower)) {
      return lower;
    }
    if (lower.contains('ostrzegaw')) return 'warning';
    if (lower.contains('zakaz')) return 'prohibition';
    if (lower.contains('nakaz')) return 'mandatory';
    if (lower.contains('informacyj')) return 'information';
    if (lower.contains('kierunk') || lower.contains('miejscow')) {
      return 'direction';
    }
    if (lower.contains('uzupel') || lower.contains('uzupeł')) {
      return 'complementary';
    }
    if (lower.contains('tabliczk')) return 'plates';
    if (lower.contains('poziom')) return 'horizontal';
    if (lower.contains('sygnal')) return 'traffic_lights';
    if (lower.contains('dodatkow')) return 'additional';
    return lower;
  }

  static const Set<String> _knownCategoryIds = <String>{
    'warning',
    'prohibition',
    'mandatory',
    'information',
    'direction',
    'complementary',
    'plates',
    'horizontal',
    'traffic_lights',
    'additional',
  };
}

