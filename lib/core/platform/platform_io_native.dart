import 'dart:io' as io;

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:video_player/video_player.dart';

export 'dart:io' show Directory, File, FileSystemEntity, FileSystemException;

Future<io.Directory> getPlatformTempDirectory() =>
    path_provider.getTemporaryDirectory();

Future<io.Directory> getPlatformAppSupportDirectory() =>
    path_provider.getApplicationSupportDirectory();

ImageProvider createLocalFileImageProvider(io.File file) => FileImage(file);

VideoPlayerController createLocalVideoController(
  io.File file, {
  VideoPlayerOptions? videoPlayerOptions,
}) =>
    VideoPlayerController.file(
      file,
      videoPlayerOptions: videoPlayerOptions,
    );
