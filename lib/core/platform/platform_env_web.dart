import 'package:flutter/foundation.dart';

bool isSocketException(Object error) => false;

bool get isWeb => kIsWeb;
bool get isIOS => false;
bool get isAndroid => false;
bool get isMacOS => false;
bool get isWindows => false;
bool get isLinux => false;

bool get isDesktopBrowser =>
    kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux);

bool get isFlutterTest => false;
String get operatingSystem => 'web';
String get operatingSystemVersion => 'browser';
String get pathSeparator => '/';
String? environmentVariable(String name) => null;
