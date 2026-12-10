import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

abstract final class PlatformUtils {
  static final bool isAndroid = !kIsWeb && Platform.isAndroid;
  static final bool isIOS = !kIsWeb && Platform.isIOS;
  static final bool isMacOS = !kIsWeb && Platform.isMacOS;
  static final bool isWindows = !kIsWeb && Platform.isWindows;
  static final bool isLinux = !kIsWeb && Platform.isLinux;

  @pragma("vm:platform-const")
  static final bool isMobile = isAndroid || isIOS;

  @pragma("vm:platform-const")
  static final bool isDesktop = isWindows || isMacOS || isLinux;

  @pragma("vm:platform-const")
  static final bool isDarwin = isIOS || isMacOS;
}
