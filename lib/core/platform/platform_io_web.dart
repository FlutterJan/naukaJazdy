import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Minimalny stub `FileSystemEntity` dla kompilacji Flutter Web (bez `dart:io`).
abstract class FileSystemEntity {
  String get path;
  Uri get uri => Uri.file(path);
}

/// Minimalny stub `FileSystemException` dla kompilacji Flutter Web.
class FileSystemException implements Exception {
  final String message;
  final String? path;

  const FileSystemException([this.message = '', this.path]);

  @override
  String toString() => path == null
      ? 'FileSystemException: $message'
      : 'FileSystemException: $message ($path)';
}

/// Minimalny stub `IOSink` dla kompilacji Flutter Web.
class IOSink {
  void add(List<int> data) {}
  Future<void> flush() async {}
  Future<void> close() async {}
}

/// Minimalny stub `File` dla kompilacji Flutter Web (operacje dyskowe nie są wykonywane na Web).
class File implements FileSystemEntity {
  @override
  final String path;

  const File(this.path);

  @override
  Uri get uri => Uri.parse(path);

  bool existsSync() => false;

  Future<bool> exists() async => false;

  int lengthSync() => 0;

  Future<int> length() async => 0;

  Future<File> delete({bool recursive = false}) async => this;

  void deleteSync({bool recursive = false}) {}

  Future<File> rename(String newPath) async => File(newPath);

  IOSink openWrite() => IOSink();

  Future<String> readAsString() async =>
      throw UnsupportedError('dart:io File is not supported on Web');

  Future<File> writeAsString(String contents, {bool flush = false}) async =>
      throw UnsupportedError('dart:io File is not supported on Web');

  void writeAsBytesSync(Uint8List bytes) =>
      throw UnsupportedError('dart:io File is not supported on Web');
}

/// Minimalny stub `Directory` dla kompilacji Flutter Web.
class Directory implements FileSystemEntity {
  @override
  final String path;

  const Directory(this.path);

  @override
  Uri get uri => Uri.parse(path);

  static Directory get systemTemp => const Directory('/tmp');

  bool existsSync() => false;

  void createSync({bool recursive = false}) {}

  Future<Directory> create({bool recursive = false}) async => this;

  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) =>
      const <FileSystemEntity>[];

  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) =>
      const Stream<FileSystemEntity>.empty();
}

Future<Directory> getPlatformTempDirectory() async => Directory.systemTemp;

Future<Directory> getPlatformAppSupportDirectory() async =>
    const Directory('/web-cache');

ImageProvider createLocalFileImageProvider(File file) =>
    throw UnsupportedError('FileImage is not supported on Web');

VideoPlayerController createLocalVideoController(
  File file, {
  VideoPlayerOptions? videoPlayerOptions,
}) =>
    throw UnsupportedError('VideoPlayerController.file is not supported on Web');
