import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

import 'package:pilinarafuture/app/accounts.dart';
import 'package:pilinarafuture/app/downloads.dart';
import 'package:pilinarafuture/app/playback.dart';
import 'package:pilinarafuture/common/widgets/scale_app.dart';
import 'package:pilinarafuture/http/browser_relay.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/screen.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/services/download/session.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/display_modes.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/max_screen_size.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// Boot services in dependency order. A storage failure has already been
/// reported and requests shutdown, so there is no UI to attach in that case.
Future<DownloadSession?> prepareApplication() async {
  final monitor = appPerformance;
  // The catalog and the on-disk recovery journal do not depend on each
  // other. No consumer of preferences or app messages starts before both.
  final (_, ready) = await (
    monitor.measure(
      Operation.startupStrings,
      () => loadAppStrings(WidgetsBinding.instance.platformDispatcher.locales),
    ),
    _openStorage(monitor),
  ).wait;
  if (!ready) return null;

  // Restore navigation and the system palette while the network and media
  // services come up. They use independent channels and only need settings.
  final (downloads, _, _) = await (
    _openServices(monitor),
    monitor.measure(Operation.startupRoutes, RouteRestoreService.instance.load),
    prefs.dynamicColor && !kIsWeb
        ? monitor.measure(Operation.startupTheme, _loadPalette)
        : Future<void>.value(),
  ).wait;
  SmartDialog.config.toast = SmartConfigToast(displayType: .onlyRefresh);
  _configureScreen();
  return downloads;
}

Future<bool> _openStorage(PerformanceMonitor monitor) async {
  monitor.measureSync(Operation.startupMedia, initializeMediaPlayback);
  await monitor.measure(Operation.startupDirectory, _initAppPath);
  try {
    await monitor.measure(Operation.storage, appStorage.init);
  } catch (e) {
    await LoggerUtils.recordDiagnostic('应用存储初始化失败', {
      'errorType': e.runtimeType.toString(),
    });
    await Utils.copyText(e.toString(), needToast: false);
    if (kDebugMode) debugPrint('Local storage init error: $e');
    DeviceUtils.exitApp();
    return false;
  }
  return true;
}

Future<DownloadSession> _openServices(PerformanceMonitor monitor) async {
  await monitor.measure(Operation.startupNetwork, _network);
  ScaledWidgetsFlutterBinding.instance.scaleFactor = prefs.uiScale;
  final directory = await monitor.measure(
    Operation.startupResources,
    _resources,
  );
  final downloads = installDownloads(directory);
  await monitor.measure(Operation.startupPlatform, _platform);
  monitor.measureSync(Operation.startupAccounts, installAccountSession);
  if (kIsWeb) {
    // A different tab can own the exclusive archive lock for its lifetime.
    unawaited(archiveSession.ready.catchError(Utils.reportError));
  } else {
    await monitor.measure(Operation.startupArchive, () => archiveSession.ready);
  }
  return downloads;
}

Future<void> _initTmpPath() async {
  tmpDirPath = kIsWeb ? '' : (await getTemporaryDirectory()).path;
}

Future<void> _initAppPath() async {
  appSupportDirPath = kIsWeb
      ? ''
      : (await getApplicationSupportDirectory()).path;
}

Future<void> _network() async {
  if (kIsWeb) {
    final address = prefs.read(K.browserRelayUrl);
    if (prefs.read(K.browserRelayEnabled) && BrowserRelay.valid(address)) {
      BrowserRelay.current = BrowserRelay(
        address: address,
        resources: prefs.read(K.browserRelayResources),
      );
    }
  } else {
    await NetworkProxy.refresh();
    HttpOverrides.global = ResourceHttpOverrides(
      allowBadCertificates: kDebugMode || prefs.read(K.badCertificateCallback),
    );
  }
}

Future<String> _resources() async {
  final (directory, _, _, _) = await (
    resolveDownloadDirectory(),
    _initTmpPath(),
    CacheManager.ensureInitialized(),
    FontUtils.init(),
  ).wait;
  return directory;
}

Future<void> _platform() async {
  if (PlatformUtils.isMobile) {
    if (PlatformUtils.isAndroid) MaxScreenSize.init();
    await Future.wait([
      if (prefs.read(K.horizontalScreen)) ?fullMode() else ?portraitUpMode(),
      installMediaSystem(),
      connectMobilePlayer(),
    ]);
  } else if (PlatformUtils.isDesktop) {
    if (PlatformUtils.isWindows) {
      await prepareWindowsWebView(
        supportDirectory: appSupportDirPath,
        browserArguments: NetworkProxy.windowsBrowserArguments,
      );
    }
    await installMediaSystem();
  }
}

void _configureScreen() {
  if (PlatformUtils.isMobile) {
    SystemChrome.setEnabledSystemUIMode(.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
    if (PlatformUtils.isAndroid) {
      unawaited(displayModes.restore());
    } else {
      ScreenBrightnessPlatform.instance.setAutoReset(false);
    }
  }
}

Future<void> _loadPalette() async {
  if (!await appTheme.prepareSystemPalette()) {
    await prefs.write(K.dynamicColor.to(false));
  }
}
