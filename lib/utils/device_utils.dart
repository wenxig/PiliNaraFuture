import 'package:pilinarafuture/utils/exit_app_native.dart'
    if (dart.library.js_interop) 'exit_app_web.dart';

import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, Size;
import 'package:nativeapi/nativeapi.dart' as nativeapi show Size;

abstract final class DeviceUtils {
  static final int sdkInt = PlatformUtils.isAndroid
      ? PiliAndroidHelper.sdkInt
      : 0;

  static final isChromeOS =
      PlatformUtils.isAndroid && PiliAndroidHelper.isChromeOS;

  static bool get isTablet {
    return size.shortestSide >= 600;
  }

  static Size get size {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    return view.physicalSize / view.devicePixelRatio;
  }

  static String get platformName => PlatformUtils.isDesktop
      ? 'desktop'
      : isTablet
      ? 'pad'
      : 'phone';

  static const desktopMinSize = nativeapi.Size(width: 400, height: 720);
  static void exitApp() => exitApplication();
}
