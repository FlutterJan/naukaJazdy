import 'dart:async';
import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:video_player/video_player.dart';

typedef PreloaderVideoControllerFactory = VideoPlayerController Function(
  Uri videoUri,
);
typedef PreloaderImagePrecacher = Future<void> Function(
  String imageUrl,
  BuildContext context,
);
typedef PreloaderVideoBufferPrefetcher = Future<void> Function(Uri videoUri);
typedef PreloaderHttpClientFactory = http.Client Function();

/// Konfiguracja warstwy CDN dla multimediów pytań egzaminacyjnych
/// (Firebase Storage / Cloudflare R2 / mirror zapasowy) z bezpiecznym
/// czyszczeniem podwójnych ukośników.
class MediaCdnConfig {
  const MediaCdnConfig._();

  static const String _envPrimaryCdnBaseUrl = String.fromEnvironment(
    'MEDIA_CDN_URL',
  );

  static const String _envFallbackCdnBaseUrl = String.fromEnvironment(
    'MEDIA_FALLBACK_URL',
  );

  /// Zwraca adres podstawowego CDN (z Firebase Remote Config `media_cdn_primary_url`
  /// lub `--dart-define=MEDIA_CDN_URL`). Gdy pusty — wykorzystywany jest fallback GitHub.
  static String get primaryCdnBaseUrl {
    final String remote =
        PlatformRemoteConfigService.instance.mediaCdnPrimaryUrl.trim();
    if (remote.isNotEmpty) {
      return remote;
    }
    return _envPrimaryCdnBaseUrl.trim();
  }

  /// Zwraca adres zapasowego CDN (z Firebase Remote Config `media_cdn_fallback_url`
  /// lub `--dart-define=MEDIA_FALLBACK_URL`).
  static String get fallbackCdnBaseUrl {
    final String remote =
        PlatformRemoteConfigService.instance.mediaCdnFallbackUrl.trim();
    if (remote.isNotEmpty) {
      return remote;
    }
    return _envFallbackCdnBaseUrl.trim();
  }

  /// Buduje podstawowy adres CDN dla pliku [filename], usuwając podwójne ukośniki.
  static String resolvePrimaryMediaUrl(String filename) =>
      resolveMediaUrl(primaryCdnBaseUrl, filename);

  /// Buduje zapasowy adres CDN dla pliku [filename], usuwając podwójne ukośniki.
  static String resolveFallbackMediaUrl(String filename) =>
      resolveMediaUrl(fallbackCdnBaseUrl, filename);

  /// Łączy [baseUrl] z [filename], czyszcząc podwójne ukośniki w ścieżce
  /// przy zachowaniu schematu `http://` lub `https://`.
  static String resolveMediaUrl(String baseUrl, String filename) {
    final String trimmedFile = filename.trim();
    if (trimmedFile.isEmpty) {
      return '';
    }
    if (trimmedFile.startsWith('http://') || trimmedFile.startsWith('https://')) {
      return _cleanDoubleSlashes(trimmedFile);
    }

    final String cleanBase = _ensureTrailingSlash(_cleanDoubleSlashes(baseUrl.trim()));
    final String cleanFile = _cleanDoubleSlashes(trimmedFile)
        .replaceFirst(RegExp(r'^/+'), '');
    if (cleanBase.isEmpty) {
      return cleanFile;
    }
    return _cleanDoubleSlashes('$cleanBase$cleanFile');
  }

  /// Normalizuje nazwę pliku dla podanego [mediaType] (konwersja `.wmv` -> `.mp4` dla wideo).
  static String normalizeMediaFilename(String rawFileName, MediaType mediaType) {
    final String trimmed = rawFileName.trim();
    if (trimmed.isEmpty) return '';
    if (mediaType != MediaType.video) {
      return trimmed;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final String clean = trimmed
        .replaceAll(RegExp(r'\.wmv$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
    return '$clean.mp4';
  }

  static String _ensureTrailingSlash(String url) {
    if (url.isEmpty) return '';
    return url.endsWith('/') ? url : '$url/';
  }

  static String _cleanDoubleSlashes(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('https://')) {
      final String rest = url.substring('https://'.length);
      return 'https://${rest.replaceAll(RegExp(r'/+'), '/')}';
    }
    if (url.startsWith('http://')) {
      final String rest = url.substring('http://'.length);
      return 'http://${rest.replaceAll(RegExp(r'/+'), '/')}';
    }
    return url.replaceAll(RegExp(r'/+'), '/');
  }
}

/// Provider udostępniający globalną instancję [MediaPreloaderService].
final mediaPreloaderProvider = Provider<MediaPreloaderService>(
  (ref) => MediaPreloaderService.instance,
);

class _PreloadedVideoEntry {
  final String url;
  final VideoPlayerController controller;
  bool isDisposed = false;

  _PreloadedVideoEntry({
    required this.url,
    required this.controller,
  });
}

/// Serwis pre-cachowania multimediów (zdjęć oraz buforów/kontrolerów wideo `.mp4`)
/// dla kolejnego pytania `i + 1` w Trybie Nauki i Egzaminu.
///
/// Egzekwuje ścisły limit maksymalnie `2` aktywnych `VideoPlayerController`-ów
/// w pamięci RAM jednocześnie, aby zapobiec błędom dekodera sprzętowego (`MediaCodec` / `AVPlayer`).
class MediaPreloaderService {
  static const int maxActiveControllers = 2;
  static const String _videoBaseUrl =
      'https://raw.githubusercontent.com/JanZamojskiMobile/video/main/';
  static const String _photoBaseUrl =
      'https://raw.githubusercontent.com/JanZamojskiMobile/photo/main/';

  static final MediaPreloaderService instance =
      MediaPreloaderService._internal();

  MediaPreloaderService._internal()
      : _videoControllerFactory = _defaultVideoControllerFactory,
        _imagePrecacher = _defaultImagePrecacher,
        _videoBufferPrefetcher = null,
        _offlineMediaManager = OfflineMediaManager.instance,
        _primaryCdnOverride = null,
        _fallbackCdnOverride = null,
        _httpClientFactory = http.Client.new,
        _requestTimeout = const Duration(seconds: 3);

  /// Konstruktor testowy umożliwiający wstrzyknięcie fałszywych fabryk wideo/zdjęć/HTTP.
  @visibleForTesting
  MediaPreloaderService.detached({
    PreloaderVideoControllerFactory? videoControllerFactory,
    PreloaderImagePrecacher? imagePrecacher,
    PreloaderVideoBufferPrefetcher? videoBufferPrefetcher,
    OfflineMediaManager? offlineMediaManager,
    String? primaryCdnBaseUrl,
    String? fallbackCdnBaseUrl,
    PreloaderHttpClientFactory? httpClientFactory,
    Duration requestTimeout = const Duration(seconds: 3),
  })  : _videoControllerFactory =
            videoControllerFactory ?? _defaultVideoControllerFactory,
        _imagePrecacher = imagePrecacher ?? _defaultImagePrecacher,
        _videoBufferPrefetcher = videoBufferPrefetcher,
        _offlineMediaManager = offlineMediaManager,
        _primaryCdnOverride = primaryCdnBaseUrl,
        _fallbackCdnOverride = fallbackCdnBaseUrl,
        _httpClientFactory = httpClientFactory ?? http.Client.new,
        _requestTimeout = requestTimeout;

  /// Domyślna fabryka kontrolera wideo używana przez serwis w trybie produkcyjnym.
  @visibleForTesting
  static PreloaderVideoControllerFactory get defaultVideoControllerFactory =>
      _defaultVideoControllerFactory;

  final PreloaderVideoControllerFactory _videoControllerFactory;
  final PreloaderImagePrecacher _imagePrecacher;
  final PreloaderVideoBufferPrefetcher? _videoBufferPrefetcher;
  final OfflineMediaManager? _offlineMediaManager;
  final String? _primaryCdnOverride;
  final String? _fallbackCdnOverride;
  final PreloaderHttpClientFactory _httpClientFactory;
  final Duration _requestTimeout;

  String get primaryCdnBaseUrl =>
      _primaryCdnOverride ?? MediaCdnConfig.primaryCdnBaseUrl;

  String get fallbackCdnBaseUrl =>
      _fallbackCdnOverride ?? MediaCdnConfig.fallbackCdnBaseUrl;

  final LinkedHashMap<String, _PreloadedVideoEntry> _preloadedVideos =
      LinkedHashMap<String, _PreloadedVideoEntry>();
  final Set<VideoPlayerController> _inUseControllers =
      <VideoPlayerController>{};
  final Expando<bool> _disposedFlags = Expando<bool>('disposedVideo');
  final Map<String, Future<VideoPlayerController?>> _pendingVideoPreloads =
      <String, Future<VideoPlayerController?>>{};
  final Set<String> _cancelledPreloadUrls = <String>{};
  final Set<String> _precachedImages = <String>{};
  final Set<String> _prefetchedVideoBufferUrls = <String>{};

  int _totalDisposedCount = 0;

  @visibleForTesting
  Set<String> get prefetchedImageUrls =>
      Set<String>.unmodifiable(_precachedImages);

  @visibleForTesting
  Set<String> get prefetchedVideoBufferUrls =>
      Set<String>.unmodifiable(_prefetchedVideoBufferUrls);

  /// Czyści pamięć deduplikacji prefetchu (np. przy resetowaniu sesji lub w testach).
  void clearPrefetchCache() {
    _precachedImages.clear();
    _prefetchedVideoBufferUrls.clear();
  }

  /// Łączna liczba aktualnie żywych kontrolerów wideo (wyświetlanych + wstępnie przygotowanych).
  int get activeControllerCount =>
      _inUseControllers.length + _preloadedVideos.length;

  /// Liczba kontrolerów aktualnie podpiętych do widocznych odtwarzaczy UI.
  int get inUseControllerCount => _inUseControllers.length;

  /// Liczba wstępnie zainicjowanych kontrolerów w buforze gotowych na pytanie `i + 1`.
  int get preloadedControllerCount => _preloadedVideos.length;

  @visibleForTesting
  int get totalDisposedCount => _totalDisposedCount;

  static VideoPlayerController _defaultVideoControllerFactory(Uri videoUri) =>
      VideoPlayerController.networkUrl(
        videoUri,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

  static Future<void> _defaultImagePrecacher(
    String imageUrl,
    BuildContext context,
  ) async {
    if (!context.mounted) return;
    await precacheImage(
      CachedNetworkImageProvider(imageUrl),
      context,
      onError: (_, __) {},
    );
  }

  Future<void> _prefetchBufferWithFallback(
    Uri primaryUri, {
    Uri? fallbackUri,
  }) async {
    final customPrefetcher = _videoBufferPrefetcher;
    if (customPrefetcher != null) {
      try {
        await customPrefetcher(primaryUri);
        return;
      } catch (_) {
        if (fallbackUri != null &&
            fallbackUri.toString() != primaryUri.toString()) {
          try {
            await customPrefetcher(fallbackUri);
          } catch (_) {}
        }
        return;
      }
    }

    final bool primarySucceeded = await _headWithTimeout(primaryUri);
    if (!primarySucceeded &&
        fallbackUri != null &&
        fallbackUri.toString() != primaryUri.toString()) {
      await _headWithTimeout(fallbackUri);
    }
  }

  Future<bool> _headWithTimeout(Uri uri) async {
    final client = _httpClientFactory();
    try {
      final response = await client.head(uri).timeout(_requestTimeout);
      return response.statusCode < 400;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  /// Buduje pełny adres `.mp4` z nazwy pliku CSV.
  static String resolveVideoUrl(String rawFileName) {
    final trimmed = rawFileName.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed
        .replaceAll(RegExp(r'\.wmv$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
    return '$_videoBaseUrl$clean.mp4';
  }

  /// Buduje pełny adres zdjęcia z nazwy pliku CSV.
  static String resolvePhotoUrl(String rawFileName) {
    final trimmed = rawFileName.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '$_photoBaseUrl$trimmed';
  }

  String _resolvePrimaryForMedia(String rawFileName, MediaType mediaType) {
    final String effectivePrimary = primaryCdnBaseUrl.trim();
    if (effectivePrimary.isNotEmpty) {
      final normalized =
          MediaCdnConfig.normalizeMediaFilename(rawFileName, mediaType);
      return MediaCdnConfig.resolveMediaUrl(effectivePrimary, normalized);
    }
    return mediaType == MediaType.video
        ? resolveVideoUrl(rawFileName)
        : resolvePhotoUrl(rawFileName);
  }

  String? _resolveFallbackForMedia(
    String rawFileName,
    MediaType mediaType,
    String primaryUrl,
  ) {
    final String effectiveFallback = fallbackCdnBaseUrl.trim();
    if (effectiveFallback.isEmpty) {
      return null;
    }
    final normalized =
        MediaCdnConfig.normalizeMediaFilename(rawFileName, mediaType);
    final candidate =
        MediaCdnConfig.resolveMediaUrl(effectiveFallback, normalized);
    if (candidate.isEmpty || candidate == primaryUrl) {
      return null;
    }
    return candidate;
  }

  /// Wstępnie buforuje okno kolejnych pytań (`currentIndex + 1..ahead`) z deduplikacją
  /// już pobranych zasobów, bez blokowania wątku UI.
  Future<void> prefetchWindow({
    required List<QuestionModel> questions,
    required int currentIndex,
    int ahead = 3,
    BuildContext? context,
  }) async {
    if (questions.isEmpty || ahead <= 0) {
      return;
    }

    for (int offset = 1; offset <= ahead; offset++) {
      final int targetIndex = currentIndex + offset;
      if (targetIndex < 0 || targetIndex >= questions.length) {
        break;
      }
      if (context != null && !context.mounted) {
        return;
      }
      final question = questions[targetIndex];
      final String mediaName = question.mediaFileName.trim();
      if (mediaName.isEmpty || question.mediaType == MediaType.none) {
        continue;
      }

      final localCached = _offlineMediaManager?.getCachedMediaFileSync(
        mediaName,
        question.mediaType,
      );
      if (localCached != null) {
        continue;
      }

      if (question.mediaType == MediaType.image) {
        await _prefetchImageQuestion(mediaName, context: context);
        continue;
      }

      if (question.mediaType == MediaType.video) {
        final String primaryUrl =
            _resolvePrimaryForMedia(mediaName, MediaType.video);
        final String? fallbackUrl =
            _resolveFallbackForMedia(mediaName, MediaType.video, primaryUrl);
        if (offset == 1) {
          _prefetchedVideoBufferUrls.add(primaryUrl);
          await preloadVideo(
            primaryUrl,
            fallbackUrl: fallbackUrl,
          );
        } else {
          if (_prefetchedVideoBufferUrls.length > 200) {
            _prefetchedVideoBufferUrls.clear();
          }
          if (!_prefetchedVideoBufferUrls.add(primaryUrl)) {
            continue;
          }
          await _prefetchBufferWithFallback(
            Uri.parse(primaryUrl),
            fallbackUri: fallbackUrl != null ? Uri.parse(fallbackUrl) : null,
          );
        }
      }
    }
  }

  Future<void> _prefetchImageQuestion(
    String mediaName, {
    BuildContext? context,
  }) async {
    final String primaryUrl = _resolvePrimaryForMedia(mediaName, MediaType.image);
    final String? fallbackUrl =
        _resolveFallbackForMedia(mediaName, MediaType.image, primaryUrl);
    if (_precachedImages.length > 200) {
      _precachedImages.clear();
    }
    if (!_precachedImages.add(primaryUrl)) {
      return;
    }

    if (context == null || !context.mounted) {
      await _prefetchBufferWithFallback(
        Uri.parse(primaryUrl),
        fallbackUri: fallbackUrl != null ? Uri.parse(fallbackUrl) : null,
      );
      return;
    }

    try {
      await _imagePrecacher(primaryUrl, context);
    } catch (_) {
      if (fallbackUrl != null && context.mounted) {
        try {
          await _imagePrecacher(fallbackUrl, context);
          return;
        } catch (_) {}
      }
      _precachedImages.remove(primaryUrl);
    }
  }

  /// Podczas rozwiązywania pytania `i`, wstępnie przygotowuje media pytania `i + 1` z listy.
  Future<void> preloadNextFromList(
    BuildContext context, {
    required List<QuestionModel> questions,
    required int currentIndex,
  }) async {
    final int nextIndex = currentIndex + 1;
    if (nextIndex < 0 || nextIndex >= questions.length) {
      return;
    }
    await preloadQuestionMedia(context, question: questions[nextIndex]);
  }

  /// Pre-cachuje zdjęcie lub inicjalizuje wideo dla wskazanego pytania [question].
  Future<void> preloadQuestionMedia(
    BuildContext context, {
    required QuestionModel question,
  }) async {
    final String mediaName = question.mediaFileName.trim();
    if (mediaName.isEmpty || question.mediaType == MediaType.none) {
      return;
    }

    final localCached = _offlineMediaManager?.getCachedMediaFileSync(
      mediaName,
      question.mediaType,
    );
    if (localCached != null) {
      // Plik znajduje się już w pamięci offline — nie wykonujemy zbędnego prefetchu sieciowego.
      return;
    }

    if (question.mediaType == MediaType.image) {
      await _prefetchImageQuestion(mediaName, context: context);
      return;
    }

    if (question.mediaType == MediaType.video) {
      final String primaryUrl =
          _resolvePrimaryForMedia(mediaName, MediaType.video);
      final String? fallbackUrl =
          _resolveFallbackForMedia(mediaName, MediaType.video, primaryUrl);
      await preloadVideo(primaryUrl, fallbackUrl: fallbackUrl);
    }
  }

  /// Wstępnie przygotowuje `VideoPlayerController` dla [videoUrl] lub rozgrzewa nagłówki HTTP,
  /// pilnując limitu `<= 2` aktywnych kontrolerów w pamięci RAM.
  Future<VideoPlayerController?> preloadVideo(
    String videoUrl, {
    String? fallbackUrl,
  }) async {
    final String resolvedUrl = resolveVideoUrl(videoUrl);
    if (resolvedUrl.isEmpty) return null;

    final String? resolvedFallback = fallbackUrl != null &&
            fallbackUrl.trim().isNotEmpty &&
            resolveVideoUrl(fallbackUrl) != resolvedUrl
        ? resolveVideoUrl(fallbackUrl)
        : _resolveFallbackForMedia(videoUrl, MediaType.video, resolvedUrl);

    final existingEntry = _preloadedVideos[resolvedUrl];
    if (existingEntry != null && !existingEntry.isDisposed) {
      // Odświeżamy pozycję LRU.
      _preloadedVideos.remove(resolvedUrl);
      _preloadedVideos[resolvedUrl] = existingEntry;
      return existingEntry.controller;
    }

    final pending = _pendingVideoPreloads[resolvedUrl];
    if (pending != null) {
      return pending;
    }

    // Zwalniamy nieużywane poprzednie pre-loady zanim utworzymy nowy kontroler.
    _evictPreloadedToKeepBudget(preserveUrl: resolvedUrl, targetPreloadSlots: 1);

    // Jeśli nadal mamy >= maxActiveControllers żywych kontrolerów w UI, nie tworzymy 3. dekodera;
    // zamiast tego wykonujemy bezpieczne pobranie nagłówków/bufora HTTP.
    if (activeControllerCount >= maxActiveControllers) {
      await _prefetchBufferWithFallback(
        Uri.parse(resolvedUrl),
        fallbackUri:
            resolvedFallback != null ? Uri.parse(resolvedFallback) : null,
      );
      return null;
    }

    _cancelledPreloadUrls.remove(resolvedUrl);
    final Future<VideoPlayerController?> initFuture = _createAndInitPreload(
      resolvedUrl,
      fallbackUrl: resolvedFallback,
    );
    _pendingVideoPreloads[resolvedUrl] = initFuture;

    try {
      return await initFuture;
    } finally {
      _pendingVideoPreloads.remove(resolvedUrl);
    }
  }

  Future<VideoPlayerController?> _createAndInitPreload(
    String resolvedUrl, {
    String? fallbackUrl,
  }) async {
    final VideoPlayerController? primaryController =
        await _tryInitSingleVideoController(
      resolvedUrl,
      cacheKey: resolvedUrl,
    );
    if (primaryController != null) {
      return primaryController;
    }
    if (fallbackUrl == null ||
        fallbackUrl.isEmpty ||
        fallbackUrl == resolvedUrl ||
        _cancelledPreloadUrls.contains(resolvedUrl)) {
      return null;
    }
    return _tryInitSingleVideoController(
      fallbackUrl,
      cacheKey: resolvedUrl,
    );
  }

  Future<VideoPlayerController?> _tryInitSingleVideoController(
    String targetUrl, {
    required String cacheKey,
  }) async {
    VideoPlayerController? controller;
    try {
      final uri = Uri.parse(targetUrl);
      controller = _videoControllerFactory(uri);
      await controller.initialize();

      final bool exceededCap = activeControllerCount >= maxActiveControllers;
      final bool wasCancelled = _cancelledPreloadUrls.remove(cacheKey);
      if (wasCancelled || exceededCap || controller.value.hasError) {
        await safeDisposeController(controller);
        return null;
      }

      await controller.setVolume(0.0);
      await controller.seekTo(Duration.zero);

      final entry = _PreloadedVideoEntry(
        url: cacheKey,
        controller: controller,
      );
      _preloadedVideos[cacheKey] = entry;
      return controller;
    } catch (_) {
      if (controller != null) {
        await safeDisposeController(controller);
      }
      return null;
    }
  }

  /// Przejmuje wstępnie przygotowany kontroler dla [videoUrl], jeśli jest w buforze.
  VideoPlayerController? consumePreloadedController(String videoUrl) {
    final String resolvedUrl = resolveVideoUrl(videoUrl);
    final entry = _preloadedVideos.remove(resolvedUrl);
    if (entry == null || entry.isDisposed) {
      return null;
    }
    if (!entry.controller.value.isInitialized || entry.controller.value.hasError) {
      safeDisposeController(entry.controller);
      return null;
    }
    _inUseControllers.add(entry.controller);
    return entry.controller;
  }

  /// Rejestruje aktywny kontroler używany przez widoczny widget [ExamMediaViewer],
  /// dbając o zachowanie limitu `<= maxActiveControllers`.
  void registerActiveController(
    VideoPlayerController controller,
    String videoUrl,
  ) {
    _inUseControllers.add(controller);
    _evictPreloadedToKeepBudget(
      preserveUrl: resolveVideoUrl(videoUrl),
      targetPreloadSlots: 0,
    );
  }

  /// Odrejestrowuje kontroler po zamknięciu lub szybkiej zmianie pytania.
  void unregisterActiveController(VideoPlayerController controller) {
    _inUseControllers.remove(controller);
  }

  /// Bezpiecznie i idempotentnie zwalnia wskazany [VideoPlayerController]
  /// (zapobiega podwójnemu `dispose()` przy szybkim przełączaniu pytań).
  Future<void> safeDisposeController(VideoPlayerController controller) async {
    _inUseControllers.remove(controller);
    _preloadedVideos.removeWhere((_, entry) {
      if (identical(entry.controller, controller)) {
        entry.isDisposed = true;
        return true;
      }
      return false;
    });
    if (_disposedFlags[controller] == true) {
      return;
    }
    _disposedFlags[controller] = true;
    _totalDisposedCount++;
    try {
      await controller.dispose();
    } catch (_) {
      // Ignorujemy błędy platformowe przy zwalnianiu w testach/offlinie.
    }
  }

  /// Zwalnia wszystkie nieużywane wstępnie przygotowane kontrolery z RAM (np. przy wyjściu z ekranu).
  Future<void> evictUnusedPreloads() async {
    _cancelledPreloadUrls.addAll(_pendingVideoPreloads.keys);
    final entries = _preloadedVideos.values.toList(growable: false);
    _preloadedVideos.clear();
    for (final entry in entries) {
      entry.isDisposed = true;
      await safeDisposeController(entry.controller);
    }
  }

  void _evictPreloadedToKeepBudget({
    String? preserveUrl,
    required int targetPreloadSlots,
  }) {
    final int maxAllowedPreloaded =
        (maxActiveControllers - _inUseControllers.length - targetPreloadSlots)
            .clamp(0, maxActiveControllers);

    final keys = _preloadedVideos.keys.toList(growable: false);
    for (final key in keys) {
      if (_preloadedVideos.length <= maxAllowedPreloaded &&
          (preserveUrl == null || key == preserveUrl)) {
        continue;
      }
      if (key == preserveUrl && _preloadedVideos.length <= maxAllowedPreloaded) {
        continue;
      }
      final removed = _preloadedVideos.remove(key);
      if (removed != null && !removed.isDisposed) {
        removed.isDisposed = true;
        safeDisposeController(removed.controller);
      }
    }
  }
}
