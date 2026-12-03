import 'dart:io' show Platform, SocketException;

import 'package:flutter/foundation.dart';

bool isSocketException(Object error) => error is SocketException;

bool get isWeb => kIsWeb;
bool get isIOS => !kIsWeb && Platform.isIOS;
bool get isAndroid => !kIsWeb && Platform.isAndroid;
bool get isMacOS => !kIsWeb && Platform.isMacOS;
bool get isWindows => !kIsWeb && Platform.isWindows;
bool get isLinux => !kIsWeb && Platform.isLinux;
bool get isDesktopBrowser => false;
bool get isFlutterTest =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
String get operatingSystem => kIsWeb ? 'web' : Platform.operatingSystem;
String get operatingSystemVersion =>
    kIsWeb ? 'browser' : Platform.operatingSystemVersion;
String get pathSeparator => kIsWeb ? '/' : Platform.pathSeparator;
String? environmentVariable(String name) =>
    kIsWeb ? null : Platform.environment[name];
