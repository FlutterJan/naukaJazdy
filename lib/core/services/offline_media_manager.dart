import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/platform/platform_io.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stan paczki multimediów offline dla danej kategorii prawa jazdy.
enum OfflinePackStatus {
  idle,
  queued,
  downloading,
  paused,
  completed,
  error,
}

enum _StopReason {
  pause,
  cancel,
}

typedef OfflineDirectoryResolver = Future<Directory> Function();
typedef OfflineHttpClientFactory = http.Client Function();
typedef OfflineQuestionsProvider = List<QuestionModel> Function(
  LicenseCategory category,
);

/// Provider udostępniający globalnego menedżera pamięci offline multimediów.
final offlineMediaManagerProvider = Provider<OfflineMediaManager>(
  (ref) => OfflineMediaManager.instance,
);

/// Podsumowanie statusu i postępu pobierania dla pojedynczej kategorii.
@immutable
class OfflineCategoryPackState {
  final LicenseCategory category;
  final OfflinePackStatus status;
  final int totalItems;
  final int completedItems;
  final int downloadedBytes;
  final double progress;
  final String? errorMessage;

  const OfflineCategoryPackState({
    required this.category,
    this.status = OfflinePackStatus.idle,
    this.totalItems = 0,
    this.completedItems = 0,
    this.downloadedBytes = 0,
    this.progress = 0.0,
    this.errorMessage,
  });

  /// Zaokrąglony procent pobrania `0–100`.
  int get percent => (progress.clamp(0.0, 1.0) * 100).round();

  /// Rozmiar pobranych plików w MB sformatowany z jednym miejscem po przecinku.
  String get formattedSizeMb => OfflineMediaManager.formatMegabytes(
        downloadedBytes,
      );

  bool get isBusy =>
      status == OfflinePackStatus.downloading ||
      status == OfflinePackStatus.queued;

  OfflineCategoryPackState copyWith({
    OfflinePackStatus? status,
    int? totalItems,
    int? completedItems,
    int? downloadedBytes,
    double? progress,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OfflineCategoryPackState(
      category: category,
      status: status ?? this.status,
      totalItems: totalItems ?? this.totalItems,
      completedItems: completedItems ?? this.completedItems,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      progress: progress ?? this.progress,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Zbiorczy stan całego cache'u multimediów offline na urządzeniu.
@immutable
class OfflineMediaState {
  final bool isInitialized;
  final int totalCacheBytes;
  final int totalCachedFiles;
  final LicenseCategory? activeCategory;
  final List<LicenseCategory> queuedCategories;
  final Map<LicenseCategory, OfflineCategoryPackState> packs;

  const OfflineMediaState({
    this.isInitialized = false,
    this.totalCacheBytes = 0,
    this.totalCachedFiles = 0,
    this.activeCategory,
    this.queuedCategories = const <LicenseCategory>[],
    this.packs = const <LicenseCategory, OfflineCategoryPackState>{},
  });

  /// Całkowity zajęty rozmiar pamięci podręcznej w MB.
  String get formattedTotalSizeMb =>
      OfflineMediaManager.formatMegabytes(totalCacheBytes);

  OfflineCategoryPackState packFor(LicenseCategory category) {
    return packs[category] ?? OfflineCategoryPackState(category: category);
  }
}

class _OfflineMediaTarget {
  final String normalizedName;
  final MediaType mediaType;
  final Uri remoteUri;
  final File localFile;

  const _OfflineMediaTarget({
    required this.normalizedName,
    required this.mediaType,
    required this.remoteUri,
    required this.localFile,
  });

  String get cacheKey => '${mediaType.name}:$normalizedName';
}

/// Serwis pobierania paczek multimediów (zdjęć i filmów `.mp4`) do pamięci
/// lokalnej z obsługą kolejkowania, paska postępu, wstrzymywania i czyszczenia.
class OfflineMediaManager extends ChangeNotifier {
  static const String _prefsKey = 'offline_media_pack_statuses_v1';

  static final OfflineMediaManager instance = OfflineMediaManager._internal();

  OfflineMediaManager._internal()
      : _directoryResolver = _defaultDirectoryResolver,
        _clientFactory = http.Client.new,
        _questionsProvider = null,
        _injectedPrefs = null;

  /// Konstruktor izolowany do testów jednostkowych i widżetowych.
  @visibleForTesting
  OfflineMediaManager.detached({
    OfflineDirectoryResolver? directoryResolver,
    OfflineHttpClientFactory? clientFactory,
    OfflineQuestionsProvider? questionsProvider,
    SharedPreferences? prefs,
  })  : _directoryResolver = directoryResolver ?? _defaultDirectoryResolver,
        _clientFactory = clientFactory ?? http.Client.new,
        _questionsProvider = questionsProvider,
        _injectedPrefs = prefs;

  final OfflineDirectoryResolver _directoryResolver;
  final OfflineHttpClientFactory _clientFactory;
  final OfflineQuestionsProvider? _questionsProvider;
  SharedPreferences? _injectedPrefs;

  Directory? _rootDir;
  Directory? _videosDir;
  Directory? _photosDir;

  Future<void>? _initFuture;
  bool _isInitialized = false;
  bool _disposed = false;

  /// Znormalizowane nazwy plików w cache'u -> rozmiar pliku w bajtach.
  final Map<String, int> _cachedPhotoBytes = <String, int>{};
  final Map<String, int> _cachedVideoBytes = <String, int>{};

  /// Trwałe statusy paczek (`completed`, `paused`, `error`).
  final Map<LicenseCategory, OfflinePackStatus> _persistedStatuses =
      <LicenseCategory, OfflinePackStatus>{};
  final Map<LicenseCategory, String> _lastErrors =
      <LicenseCategory, String>{};

  final Queue<LicenseCategory> _queue = Queue<LicenseCategory>();
  LicenseCategory? _activeCategory;
  bool _workerRunning = false;

  _StopReason? _stopReason;
  LicenseCategory? _stopTarget;
  http.Client? _activeClient;
  StreamSubscription<List<int>>? _activeStreamSub;
  Completer<void>? _activeStreamDone;
  int _activeItemReceivedBytes = 0;
  int? _activeItemTotalBytes;
  DateTime _lastProgressEmit = DateTime.fromMillisecondsSinceEpoch(0);

  OfflineMediaState _state = const OfflineMediaState();

  /// Bieżący niemodyfikowalny stan menedżera offline.
  OfflineMediaState get state => _state;

  /// Czy katalog lokalny oraz indeks plików zostały już zainicjalizowane.
  bool get isInitialized => _isInitialized;

  /// Czy proces inicjalizacji został uruchomiony (np. w `main()` aplikacji).
  bool get hasStartedInitialization => _initFuture != null || _isInitialized;

  /// Katalog główny lokalnego cache'u multimediów (jeśli zainicjalizowany).
  Directory? get rootDirectory => _rootDir;

  /// Formatuje bajty jako rozmiar w MB z dokładnością do 0.1 MB.
  static String formatMegabytes(int bytes) {
    if (bytes <= 0) return '0.0';
    final double mb = bytes / (1024 * 1024);
    return mb.toStringAsFixed(1);
  }

  /// Normalizuje surową nazwę pliku z CSV lub adresu URL do bezpiecznej nazwy dyskowej.
  static String cacheFileNameFor(String rawFileName, MediaType mediaType) {
    final trimmed = rawFileName.trim();
    if (trimmed.isEmpty || mediaType == MediaType.none) {
      return '';
    }

    String baseName = trimmed;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        final nonEmpty =
            uri.pathSegments.where((segment) => segment.trim().isNotEmpty);
        if (nonEmpty.isNotEmpty) {
          baseName = nonEmpty.last;
        }
      }
    } else {
      final parts = trimmed.split(RegExp(r'[/\\]+'));
      final nonEmpty = parts.where((segment) => segment.trim().isNotEmpty);
      if (nonEmpty.isNotEmpty) {
        baseName = nonEmpty.last;
      }
    }

    String sanitized = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    sanitized = sanitized.replaceAll(RegExp(r'^\.+'), '');
    if (sanitized.isEmpty) {
      return '';
    }

    if (mediaType == MediaType.video) {
      final clean = sanitized
          .replaceAll(RegExp(r'\.wmv$', caseSensitive: false), '')
          .replaceAll(RegExp(r'\.mp4$', caseSensitive: false), '');
      if (clean.isEmpty) {
        return '';
      }
      return '$clean.mp4';
    }

    return sanitized;
  }

  static Future<Directory> _defaultDirectoryResolver() async {
    if (PlatformEnv.isWeb) {
      return Directory('/web-cache');
    }
    if (PlatformEnv.isFlutterTest) {
      return Directory(
        '${Directory.systemTemp.path}${PlatformEnv.pathSeparator}nauka_jazdy_offline_media_test',
      );
    }
    try {
      final supportDir = await getPlatformAppSupportDirectory();
      return Directory(
        '${supportDir.path}${PlatformEnv.pathSeparator}offline_media',
      );
    } catch (_) {
      return Directory(
        '${Directory.systemTemp.path}${PlatformEnv.pathSeparator}nauka_jazdy_offline_media',
      );
    }
  }

  /// Wstrzykuje instancję [SharedPreferences] (np. z poziomu providera aplikacji).
  void syncFromPrefs(SharedPreferences prefs) {
    _injectedPrefs = prefs;
    _loadPersistedStatuses();
    if (_isInitialized) {
      _recomputeState();
    }
  }

  /// Zapewnia jednorazową inicjalзацию katalogu lokalnego i indeksu plików.
  Future<void> initialize() {
    return _initFuture ??= _performInitialize();
  }

  Future<void> _performInitialize() async {
    try {
      if (PlatformEnv.isWeb) {
        _rootDir = Directory('/web-cache');
        _videosDir = Directory('/web-cache/videos');
        _photosDir = Directory('/web-cache/photos');
      } else {
        final root = await _directoryResolver();
        final videos =
            Directory('${root.path}${PlatformEnv.pathSeparator}videos');
        final photos =
            Directory('${root.path}${PlatformEnv.pathSeparator}photos');

        if (!root.existsSync()) root.createSync(recursive: true);
        if (!videos.existsSync()) videos.createSync(recursive: true);
        if (!photos.existsSync()) photos.createSync(recursive: true);

        _rootDir = root;
        _videosDir = videos;
        _photosDir = photos;
      }

      if (_injectedPrefs == null) {
        try {
          _injectedPrefs = await SharedPreferences.getInstance();
        } catch (_) {
          // Brak kanału SharedPreferences w środowisku izolowanym — kontynuujemy w pamięci.
        }
      }

      _loadPersistedStatuses();
      if (!PlatformEnv.isWeb) {
        await _rescanDiskIndex();
      }
      _isInitialized = true;
      _recomputeState();
    } catch (error) {
      _initFuture = null;
      debugPrint('OfflineMediaManager.initialize failed: $error');
    }
  }

  /// Odświeża przeliczenie paczek (np. po doładowaniu pytań z CSV).
  Future<void> refresh() async {
    await initialize();
    if (!PlatformEnv.isWeb) {
      await _rescanDiskIndex();
    }
    _recomputeState();
  }

  /// Synchroniczne sprawdzenie w `0 ms`, czy plik wideo lub zdjęcie znajduje się
  /// już w lokalnej pamięci podręcznej urządzenia.
  /// W przeglądarce (`Web`) zawsze zwraca `null`, delegując odtwarzanie do strumieniowego HTTP cache.
  File? getCachedMediaFileSync(String rawFileName, MediaType mediaType) {
    if (PlatformEnv.isWeb ||
        mediaType == MediaType.none ||
        rawFileName.trim().isEmpty) {
      return null;
    }
    final dir = mediaType == MediaType.video ? _videosDir : _photosDir;
    if (dir == null) {
      return null;
    }
    final normalized = cacheFileNameFor(rawFileName, mediaType);
    if (normalized.isEmpty) {
      return null;
    }

    final file = File('${dir.path}${PlatformEnv.pathSeparator}$normalized');
    try {
      if (file.existsSync()) {
        final len = file.lengthSync();
        if (len > 0) {
          return file;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Asynchroniczne sprawdzenie lokalnego pliku w cache'u (z inicjalizacją katalogu).
  Future<File?> getCachedMediaFile(
    String rawFileName,
    MediaType mediaType,
  ) async {
    if (mediaType == MediaType.none || rawFileName.trim().isEmpty) {
      return null;
    }
    await initialize();
    return getCachedMediaFileSync(rawFileName, mediaType);
  }

  /// Sprawdza, czy nagrania wideo z paczki offline dla [category] są już pobrane lokalnie.
  bool hasDownloadedVideosForCategory(LicenseCategory category) {
    if (_persistedStatuses[category] == OfflinePackStatus.completed ||
        _state.packFor(category).status == OfflinePackStatus.completed) {
      return true;
    }
    final List<_OfflineMediaTarget> videoTargets = _collectTargetsSync(category)
        .where((target) => target.mediaType == MediaType.video)
        .toList(growable: false);
    if (videoTargets.isEmpty) {
      return false;
    }
    return videoTargets.every(_isTargetCached);
  }

  /// Dodaje paczkę multimediów kategorii [category] do kolejki pobierania.
  Future<void> enqueueCategoryDownload(LicenseCategory category) async {
    await initialize();
    _lastErrors.remove(category);

    if (_activeCategory == category && _stopReason == null) {
      return;
    }
    if (_queue.contains(category)) {
      return;
    }

    final targets = await _collectTargetsForCategory(category);
    if (targets.isEmpty) {
      _persistedStatuses[category] = OfflinePackStatus.completed;
      await _savePersistedStatuses();
      _recomputeState();
      return;
    }

    final bool allCached = targets.every((t) => _isTargetCached(t));
    if (allCached) {
      _persistedStatuses[category] = OfflinePackStatus.completed;
      await _savePersistedStatuses();
      _recomputeState();
      return;
    }

    if (_persistedStatuses[category] == OfflinePackStatus.paused ||
        _persistedStatuses[category] == OfflinePackStatus.error) {
      _persistedStatuses.remove(category);
    }

    _queue.addLast(category);
    _recomputeState();

    if (!_workerRunning) {
      unawaited(_processQueue());
    }
  }

  /// Wstrzymuje pobieranie lub oczekiwanie w kolejce dla wskazanej kategorii [category].
  Future<void> pauseCategory(LicenseCategory category) async {
    await initialize();

    if (_queue.remove(category)) {
      _persistedStatuses[category] = OfflinePackStatus.paused;
      await _savePersistedStatuses();
      _recomputeState();
      return;
    }

    if (_activeCategory == category) {
      _stopReason = _StopReason.pause;
      _stopTarget = category;
      _persistedStatuses[category] = OfflinePackStatus.paused;
      _recomputeState();
      await _abortActiveHttpTransfer();
      await _savePersistedStatuses();
      _recomputeState();
    }
  }

  /// Wznawia wstrzymaną paczkę multimediów kategorii [category].
  Future<void> resumeCategory(LicenseCategory category) async {
    await enqueueCategoryDownload(category);
  }

  /// Anuluje pobieranie lub oczekiwanie w kolejce dla kategorii [category].
  Future<void> cancelCategory(LicenseCategory category) async {
    await initialize();

    if (_queue.remove(category)) {
      _persistedStatuses.remove(category);
      _lastErrors.remove(category);
      await _savePersistedStatuses();
      _recomputeState();
      return;
    }

    if (_activeCategory == category) {
      _stopReason = _StopReason.cancel;
      _stopTarget = category;
      _persistedStatuses.remove(category);
      _lastErrors.remove(category);
      _recomputeState();
      await _abortActiveHttpTransfer();
      await _savePersistedStatuses();
      _recomputeState();
    }
  }

  /// Usuwa z dysku pliki offline przypisane wyłącznie do wskazanej kategorii [category].
  Future<void> clearCategoryCache(LicenseCategory category) async {
    await initialize();

    if (_queue.remove(category)) {
      // Usunięto z kolejki oczekiwania.
    }
    if (_activeCategory == category) {
      _stopReason = _StopReason.cancel;
      _stopTarget = category;
      await _abortActiveHttpTransfer();
    }

    _persistedStatuses.remove(category);
    _lastErrors.remove(category);
    await _savePersistedStatuses();

    // Nie usuwamy plików współdzielonych z innymi aktywnymi lub pobranymi paczkami.
    final Set<String> protectedKeys = <String>{};
    for (final other in LicenseCategory.values) {
      if (other == category) continue;
      final bool otherKept = _activeCategory == other ||
          _queue.contains(other) ||
          _persistedStatuses[other] == OfflinePackStatus.completed ||
          _persistedStatuses[other] == OfflinePackStatus.paused;
      if (!otherKept) continue;
      final otherTargets = await _collectTargetsForCategory(other);
      for (final target in otherTargets) {
        protectedKeys.add(target.cacheKey);
      }
    }

    final targets = await _collectTargetsForCategory(category);
    for (final target in targets) {
      if (protectedKeys.contains(target.cacheKey)) {
        continue;
      }
      await _deleteTargetFile(target);
    }

    await _rescanDiskIndex();
    _recomputeState();
  }

  /// Całkowicie czyści wszystkie pobrane multimedia offline i kolejki pobierania.
  Future<void> clearAllCache() async {
    await initialize();

    _queue.clear();
    if (_activeCategory != null) {
      _stopReason = _StopReason.cancel;
      _stopTarget = _activeCategory;
      await _abortActiveHttpTransfer();
    }

    _persistedStatuses.clear();
    _lastErrors.clear();
    await _savePersistedStatuses();

    if (!PlatformEnv.isWeb) {
      await _clearDirectoryContents(_videosDir);
      await _clearDirectoryContents(_photosDir);
    }

    _cachedPhotoBytes.clear();
    _cachedVideoBytes.clear();
    _recomputeState();
  }

  Future<void> _abortActiveHttpTransfer() async {
    final done = _activeStreamDone;
    if (done != null && !done.isCompleted) {
      done.complete();
    }

    final client = _activeClient;
    _activeClient = null;
    if (client != null) {
      try {
        client.close();
      } catch (_) {}
    }

    final sub = _activeStreamSub;
    _activeStreamSub = null;
    if (sub != null) {
      try {
        await sub.cancel();
      } catch (_) {}
    }
  }

  Future<void> _processQueue() async {
    if (_workerRunning) return;
    _workerRunning = true;

    try {
      while (_queue.isNotEmpty) {
        final category = _queue.removeFirst();
        if (_persistedStatuses[category] == OfflinePackStatus.paused) {
          continue;
        }
        await _downloadCategoryPack(category);
      }
    } finally {
      _workerRunning = false;
      _activeCategory = null;
      _activeItemReceivedBytes = 0;
      _activeItemTotalBytes = null;
      _stopReason = null;
      _stopTarget = null;
      _recomputeState();
    }
  }

  Future<void> _downloadCategoryPack(LicenseCategory category) async {
    _activeCategory = category;
    _stopReason = null;
    _stopTarget = null;
    _activeItemReceivedBytes = 0;
    _activeItemTotalBytes = null;
    _lastErrors.remove(category);
    _recomputeState();

    final targets = await _collectTargetsForCategory(category);
    if (targets.isEmpty) {
      _persistedStatuses[category] = OfflinePackStatus.completed;
      await _savePersistedStatuses();
      _activeCategory = null;
      _recomputeState();
      return;
    }

    final http.Client client = _clientFactory();
    _activeClient = client;

    try {
      for (final target in targets) {
        if (_isStopRequestedFor(category)) {
          await _finalizeStop(category);
          return;
        }

        if (_isTargetCached(target)) {
          continue;
        }

        await _downloadSingleFile(
          client: client,
          category: category,
          target: target,
        );

        if (_isStopRequestedFor(category)) {
          await _finalizeStop(category);
          return;
        }

        _activeItemReceivedBytes = 0;
        _activeItemTotalBytes = null;
        _recomputeState();
      }

      if (_isStopRequestedFor(category)) {
        await _finalizeStop(category);
        return;
      }

      _persistedStatuses[category] = OfflinePackStatus.completed;
      await _savePersistedStatuses();
    } catch (error) {
      if (_isStopRequestedFor(category)) {
        await _finalizeStop(category);
        return;
      }
      _persistedStatuses[category] = OfflinePackStatus.error;
      _lastErrors[category] = error.toString();
      await _savePersistedStatuses();
    } finally {
      _activeItemReceivedBytes = 0;
      _activeItemTotalBytes = null;
      _activeStreamSub = null;
      _activeStreamDone = null;
      if (identical(_activeClient, client)) {
        _activeClient = null;
      }
      try {
        client.close();
      } catch (_) {}
      _activeCategory = null;
      _recomputeState();
    }
  }

  bool _isStopRequestedFor(LicenseCategory category) {
    return _stopReason != null && _stopTarget == category;
  }

  Future<void> _finalizeStop(LicenseCategory category) async {
    if (_stopReason == _StopReason.pause) {
      _persistedStatuses[category] = OfflinePackStatus.paused;
    } else if (_stopReason == _StopReason.cancel) {
      _persistedStatuses.remove(category);
    }
    _stopReason = null;
    _stopTarget = null;
    await _savePersistedStatuses();
    _recomputeState();
  }

  Future<void> _downloadSingleFile({
    required http.Client client,
    required LicenseCategory category,
    required _OfflineMediaTarget target,
  }) async {
    final bool isWeb = PlatformEnv.isWeb;
    final File? partFile = isWeb ? null : File('${target.localFile.path}.part');
    if (partFile != null && partFile.existsSync()) {
      await partFile.delete();
    }

    final request = http.Request('GET', target.remoteUri);
    final streamedResponse = await client.send(request);
    if (streamedResponse.statusCode < 200 ||
        streamedResponse.statusCode >= 300) {
      throw http.ClientException(
        'HTTP ${streamedResponse.statusCode} dla ${target.normalizedName}',
        target.remoteUri,
      );
    }

    _activeItemReceivedBytes = 0;
    _activeItemTotalBytes = streamedResponse.contentLength;
    _recomputeState();

    final sink = partFile?.openWrite();
    final completer = Completer<void>();
    _activeStreamDone = completer;

    int receivedBytes = 0;
    Object? streamError;
    _activeStreamSub = streamedResponse.stream.listen(
      (chunk) {
        if (_isStopRequestedFor(category)) {
          unawaited(_abortActiveHttpTransfer());
          return;
        }
        sink?.add(chunk);
        receivedBytes += chunk.length;
        _activeItemReceivedBytes = receivedBytes;
        final now = DateTime.now();
        if (now.difference(_lastProgressEmit).inMilliseconds >= 90) {
          _lastProgressEmit = now;
          _recomputeState();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        streamError = error;
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
      cancelOnError: true,
    );

    await completer.future;
    _activeStreamSub = null;
    _activeStreamDone = null;

    if (sink != null) {
      await sink.flush();
      await sink.close();
    }

    if (_isStopRequestedFor(category)) {
      if (partFile != null && partFile.existsSync()) {
        await partFile.delete();
      }
      return;
    }

    if (streamError != null) {
      if (partFile != null && partFile.existsSync()) {
        await partFile.delete();
      }
      throw streamError!;
    }

    final int downloadedLength = isWeb
        ? receivedBytes
        : (partFile != null && partFile.existsSync()
            ? partFile.lengthSync()
            : 0);
    if (downloadedLength <= 0) {
      if (partFile != null && partFile.existsSync()) {
        await partFile.delete();
      }
      throw FileSystemException(
        'Pusty plik pobrany dla ${target.normalizedName}',
        target.localFile.path,
      );
    }

    if (!isWeb && partFile != null) {
      if (target.localFile.existsSync()) {
        await target.localFile.delete();
      }
      await partFile.rename(target.localFile.path);
    }

    if (target.mediaType == MediaType.video) {
      _cachedVideoBytes[target.normalizedName] = downloadedLength;
    } else if (target.mediaType == MediaType.image) {
      _cachedPhotoBytes[target.normalizedName] = downloadedLength;
    }
  }

  Future<List<_OfflineMediaTarget>> _collectTargetsForCategory(
    LicenseCategory category,
  ) async {
    final List<QuestionModel> questions;
    if (_questionsProvider != null) {
      questions = _questionsProvider(category);
    } else {
      final repo = QuestionRepository.instance;
      if (!repo.isInitialized) {
        try {
          await repo.ensureInitialized();
        } catch (_) {
          return const <_OfflineMediaTarget>[];
        }
      }
      questions = repo.getAllQuestionsForLicense(category.code);
    }

    return _collectTargetsSync(category, overrideQuestions: questions);
  }

  List<_OfflineMediaTarget> _collectTargetsSync(
    LicenseCategory category, {
    List<QuestionModel>? overrideQuestions,
  }) {
    final root = _rootDir;
    final videosDir = _videosDir;
    final photosDir = _photosDir;
    if (root == null || videosDir == null || photosDir == null) {
      return const <_OfflineMediaTarget>[];
    }

    final List<QuestionModel> questions;
    if (overrideQuestions != null) {
      questions = overrideQuestions;
    } else if (_questionsProvider != null) {
      questions = _questionsProvider(category);
    } else {
      final repo = QuestionRepository.instance;
      if (!repo.isInitialized) {
        return const <_OfflineMediaTarget>[];
      }
      questions = repo.getAllQuestionsForLicense(category.code);
    }

    final LinkedHashMap<String, _OfflineMediaTarget> unique =
        LinkedHashMap<String, _OfflineMediaTarget>();

    for (final q in questions) {
      if (q.mediaType == MediaType.none || q.mediaFileName.trim().isEmpty) {
        continue;
      }

      final normalized = cacheFileNameFor(q.mediaFileName, q.mediaType);
      if (normalized.isEmpty) {
        continue;
      }

      final String key = '${q.mediaType.name}:$normalized';
      if (unique.containsKey(key)) {
        continue;
      }

      final Uri? uri = q.mediaType == MediaType.video
          ? Uri.tryParse(MediaPreloaderService.resolveVideoUrl(q.mediaFileName))
          : Uri.tryParse(MediaPreloaderService.resolvePhotoUrl(q.mediaFileName));
      if (uri == null) {
        continue;
      }

      final Directory dir =
          q.mediaType == MediaType.video ? videosDir : photosDir;
      unique[key] = _OfflineMediaTarget(
        normalizedName: normalized,
        mediaType: q.mediaType,
        remoteUri: uri,
        localFile: File('${dir.path}${PlatformEnv.pathSeparator}$normalized'),
      );
    }

    return unique.values.toList(growable: false);
  }

  bool _isTargetCached(_OfflineMediaTarget target) {
    final int? bytes = target.mediaType == MediaType.video
        ? _cachedVideoBytes[target.normalizedName]
        : _cachedPhotoBytes[target.normalizedName];
    if (bytes != null && bytes > 0) {
      return true;
    }
    return false;
  }

  int _cachedBytesForTarget(_OfflineMediaTarget target) {
    final int? bytes = target.mediaType == MediaType.video
        ? _cachedVideoBytes[target.normalizedName]
        : _cachedPhotoBytes[target.normalizedName];
    return bytes ?? 0;
  }

  Future<void> _deleteTargetFile(_OfflineMediaTarget target) async {
    try {
      if (target.localFile.existsSync()) {
        await target.localFile.delete();
      }
      final part = File('${target.localFile.path}.part');
      if (part.existsSync()) {
        await part.delete();
      }
    } catch (_) {}
    if (target.mediaType == MediaType.video) {
      _cachedVideoBytes.remove(target.normalizedName);
    } else if (target.mediaType == MediaType.image) {
      _cachedPhotoBytes.remove(target.normalizedName);
    }
  }

  Future<void> _clearDirectoryContents(Directory? dir) async {
    if (dir == null || !dir.existsSync()) return;
    for (final entity in dir.listSync(followLinks: false)) {
      if (entity is File) {
        try {
          entity.deleteSync();
        } catch (_) {}
      }
    }
  }

  Future<void> _rescanDiskIndex() async {
    _cachedPhotoBytes.clear();
    _cachedVideoBytes.clear();

    await _scanDirInto(_photosDir, _cachedPhotoBytes);
    await _scanDirInto(_videosDir, _cachedVideoBytes);
  }

  Future<void> _scanDirInto(
    Directory? dir,
    Map<String, int> targetMap,
  ) async {
    if (dir == null || !dir.existsSync()) return;
    for (final entity in dir.listSync(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.part')) {
        // Sprzątamy niedokończone pliki po ubiciu procesu.
        try {
          entity.deleteSync();
        } catch (_) {}
        continue;
      }
      try {
        final len = entity.lengthSync();
        if (len > 0) {
          targetMap[name] = len;
        }
      } catch (_) {}
    }
  }

  void _loadPersistedStatuses() {
    final prefs = _injectedPrefs;
    if (prefs == null) return;
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      _persistedStatuses.clear();
      for (final category in LicenseCategory.values) {
        final statusName = decoded[category.code];
        if (statusName is String) {
          for (final status in OfflinePackStatus.values) {
            if (status.name == statusName &&
                (status == OfflinePackStatus.completed ||
                    status == OfflinePackStatus.paused)) {
              _persistedStatuses[category] = status;
              break;
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _savePersistedStatuses() async {
    final prefs = _injectedPrefs;
    if (prefs == null) return;
    final Map<String, String> encoded = <String, String>{};
    for (final entry in _persistedStatuses.entries) {
      if (entry.value == OfflinePackStatus.completed ||
          entry.value == OfflinePackStatus.paused) {
        encoded[entry.key.code] = entry.value.name;
      }
    }
    try {
      await prefs.setString(_prefsKey, jsonEncode(encoded));
    } catch (_) {}
  }

  void _recomputeState() {
    if (_disposed) return;

    int totalBytes = 0;
    for (final b in _cachedPhotoBytes.values) {
      totalBytes += b;
    }
    for (final b in _cachedVideoBytes.values) {
      totalBytes += b;
    }
    if (_activeCategory != null) {
      totalBytes += _activeItemReceivedBytes;
    }
    final int totalFiles = _cachedPhotoBytes.length + _cachedVideoBytes.length;

    final Map<LicenseCategory, OfflineCategoryPackState> packs =
        <LicenseCategory, OfflineCategoryPackState>{};

    for (final category in LicenseCategory.values) {
      final targets = _collectTargetsSync(category);
      final int totalItems = targets.length;
      int completedItems = 0;
      int packBytes = 0;

      for (final target in targets) {
        final int itemBytes = _cachedBytesForTarget(target);
        if (itemBytes > 0) {
          completedItems++;
          packBytes += itemBytes;
        }
      }

      OfflinePackStatus status;
      double progress;

      if (_activeCategory == category) {
        status = OfflinePackStatus.downloading;
        packBytes += _activeItemReceivedBytes;
        double currentFraction = 0.0;
        final totalCurrent = _activeItemTotalBytes;
        if (totalCurrent != null && totalCurrent > 0) {
          currentFraction =
              (_activeItemReceivedBytes / totalCurrent).clamp(0.0, 0.99);
        }
        progress = totalItems > 0
            ? ((completedItems + currentFraction) / totalItems).clamp(0.0, 1.0)
            : 0.0;
      } else if (_queue.contains(category)) {
        status = OfflinePackStatus.queued;
        progress = totalItems > 0
            ? (completedItems / totalItems).clamp(0.0, 1.0)
            : 0.0;
      } else if (_persistedStatuses[category] == OfflinePackStatus.error) {
        status = OfflinePackStatus.error;
        progress = totalItems > 0
            ? (completedItems / totalItems).clamp(0.0, 1.0)
            : 0.0;
      } else if (_persistedStatuses[category] == OfflinePackStatus.paused) {
        status = OfflinePackStatus.paused;
        progress = totalItems > 0
            ? (completedItems / totalItems).clamp(0.0, 1.0)
            : 0.0;
      } else if (totalItems > 0 && completedItems >= totalItems) {
        status = OfflinePackStatus.completed;
        progress = 1.0;
      } else if (_persistedStatuses[category] == OfflinePackStatus.completed &&
          totalItems == 0) {
        status = OfflinePackStatus.completed;
        progress = 1.0;
      } else {
        status = OfflinePackStatus.idle;
        progress = totalItems > 0
            ? (completedItems / totalItems).clamp(0.0, 1.0)
            : 0.0;
      }

      packs[category] = OfflineCategoryPackState(
        category: category,
        status: status,
        totalItems: totalItems,
        completedItems: completedItems,
        downloadedBytes: packBytes,
        progress: progress,
        errorMessage: _lastErrors[category],
      );
    }

    _state = OfflineMediaState(
      isInitialized: _isInitialized,
      totalCacheBytes: totalBytes,
      totalCachedFiles: totalFiles,
      activeCategory: _activeCategory,
      queuedCategories: _queue.toList(growable: false),
      packs: Map<LicenseCategory, OfflineCategoryPackState>.unmodifiable(packs),
    );

    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_abortActiveHttpTransfer());
    super.dispose();
  }
}
