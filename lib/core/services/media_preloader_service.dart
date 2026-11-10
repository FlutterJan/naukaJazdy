import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/services/offline_media_manager.dart';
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
        _videoBufferPrefetcher = _defaultVideoBufferPrefetcher,
        _offlineMediaManager = OfflineMediaManager.instance;

  /// Konstruktor testowy umożliwiający wstrzyknięcie fałszywych fabryk wideo/zdjęć/HTTP.
  @visibleForTesting
  MediaPreloaderService.detached({
    PreloaderVideoControllerFactory? videoControllerFactory,
    PreloaderImagePrecacher? imagePrecacher,
    PreloaderVideoBufferPrefetcher? videoBufferPrefetcher,
    OfflineMediaManager? offlineMediaManager,
  })  : _videoControllerFactory =
            videoControllerFactory ?? _defaultVideoControllerFactory,
        _imagePrecacher = imagePrecacher ?? _defaultImagePrecacher,
        _videoBufferPrefetcher =
            videoBufferPrefetcher ?? _defaultVideoBufferPrefetcher,
        _offlineMediaManager = offlineMediaManager;

  /// Domyślna fabryka kontrolera wideo używana przez serwis w trybie produkcyjnym.
  @visibleForTesting
  static PreloaderVideoControllerFactory get defaultVideoControllerFactory =>
      _defaultVideoControllerFactory;

  final PreloaderVideoControllerFactory _videoControllerFactory;
  final PreloaderImagePrecacher _imagePrecacher;
  final PreloaderVideoBufferPrefetcher _videoBufferPrefetcher;
  final OfflineMediaManager? _offlineMediaManager;

  final LinkedHashMap<String, _PreloadedVideoEntry> _preloadedVideos =
      LinkedHashMap<String, _PreloadedVideoEntry>();
  final Set<VideoPlayerController> _inUseControllers =
      <VideoPlayerController>{};
  final Expando<bool> _disposedFlags = Expando<bool>('disposedVideo');
  final Map<String, Future<VideoPlayerController?>> _pendingVideoPreloads =
      <String, Future<VideoPlayerController?>>{};
  final Set<String> _cancelledPreloadUrls = <String>{};
  final Set<String> _precachedImages = <String>{};

  int _totalDisposedCount = 0;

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

  static Future<void> _defaultVideoBufferPrefetcher(Uri videoUri) async {
    final client = http.Client();
    try {
      await client.head(videoUri).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Offline lub niedostępny serwer — bezpiecznie ignorujemy przy pre-fetchingu.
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
      final String url = resolvePhotoUrl(mediaName);
      if (_precachedImages.length > 200) {
        _precachedImages.clear();
      }
      if (!_precachedImages.add(url)) {
        return;
      }
      try {
        await _imagePrecacher(url, context);
      } catch (_) {
        _precachedImages.remove(url);
      }
      return;
    }

    if (question.mediaType == MediaType.video) {
      await preloadVideo(resolveVideoUrl(mediaName));
    }
  }

  /// Wstępnie przygotowuje `VideoPlayerController` dla [videoUrl] lub rozgrzewa nagłówki HTTP,
  /// pilnując limitu `<= 2` aktywnych kontrolerów w pamięci RAM.
  Future<VideoPlayerController?> preloadVideo(String videoUrl) async {
    final String resolvedUrl = resolveVideoUrl(videoUrl);
    if (resolvedUrl.isEmpty) return null;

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
      await _videoBufferPrefetcher(Uri.parse(resolvedUrl));
      return null;
    }

    _cancelledPreloadUrls.remove(resolvedUrl);
    final Future<VideoPlayerController?> initFuture = _createAndInitPreload(
      resolvedUrl,
    );
    _pendingVideoPreloads[resolvedUrl] = initFuture;

    try {
      return await initFuture;
    } finally {
      _pendingVideoPreloads.remove(resolvedUrl);
    }
  }

  Future<VideoPlayerController?> _createAndInitPreload(String resolvedUrl) async {
    VideoPlayerController? controller;
    try {
      final uri = Uri.parse(resolvedUrl);
      controller = _videoControllerFactory(uri);
      await controller.initialize();

      final bool exceededCap = activeControllerCount >= maxActiveControllers;
      final bool wasCancelled = _cancelledPreloadUrls.remove(resolvedUrl);
      if (wasCancelled || exceededCap || controller.value.hasError) {
        await safeDisposeController(controller);
        return null;
      }

      await controller.setVolume(0.0);
      await controller.seekTo(Duration.zero);

      final entry = _PreloadedVideoEntry(
        url: resolvedUrl,
        controller: controller,
      );
      _preloadedVideos[resolvedUrl] = entry;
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
