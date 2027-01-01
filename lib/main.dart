import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';
import 'package:window_manager/window_manager.dart';

import 'package:pilinarafuture/app/accounts.dart';
import 'package:pilinarafuture/app/downloads.dart';
import 'package:pilinarafuture/app/lifetime.dart';
import 'package:pilinarafuture/app/playback.dart';
import 'package:pilinarafuture/app/routing.dart';
import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/back_detector.dart';
import 'package:pilinarafuture/common/widgets/custom_toast.dart';
import 'package:pilinarafuture/common/widgets/scale_app.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/diagnostics/data/logs.dart';
import 'package:pilinarafuture/features/replies/presentation/appearance.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/http/browser_relay.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/viewport.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/desktop/calc_window_position.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/max_screen_size.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

Future<void> _initTmpPath() async {
  tmpDirPath = kIsWeb ? '' : (await getTemporaryDirectory()).path;
}

Future<void> _initAppPath() async {
  appSupportDirPath = kIsWeb
      ? ''
      : (await getApplicationSupportDirectory()).path;
}

void main() async {
  ScaledWidgetsFlutterBinding.ensureInitialized();
  nav = createAppNavigation();
  if (const bool.fromEnvironment('pili.captureStartup')) {
    appPerformance.start();
  }
  final startup = appPerformance.begin(Operation.startup);
  await loadAppStrings(WidgetsBinding.instance.platformDispatcher.locales);
  initializeMediaPlayback();
  await _initAppPath();
  try {
    await appPerformance.measure(Operation.storage, appStorage.init);
  } catch (e) {
    startup?.end(Outcome.failed);
    await LoggerUtils.recordDiagnostic('应用存储初始化失败', {
      'errorType': e.runtimeType.toString(),
    });
    await Utils.copyText(e.toString(), needToast: false);
    if (kDebugMode) debugPrint('Local storage init error: $e');
    DeviceUtils.exitApp();
    return;
  }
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
      allowBadCertificates: kDebugMode || Pref.badCertificateCallback,
    );
  }
  ScaledWidgetsFlutterBinding.instance.scaleFactor = Pref.uiScale;
  final (directory, _, _, _) = await (
    resolveDownloadDirectory(),
    _initTmpPath(),
    CacheManager.ensureInitialized(),
    FontUtils.init(),
  ).wait;
  final downloads = installDownloads(directory);

  if (PlatformUtils.isMobile) {
    if (PlatformUtils.isAndroid) MaxScreenSize.init();
    await Future.wait([
      if (Pref.horizontalScreen) ?fullMode() else ?portraitUpMode(),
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

  installAccountSession();
  if (kIsWeb) {
    // A different tab can own the exclusive archive lock for its lifetime.
    unawaited(archiveSession.ready.catchError(Utils.reportError));
  } else {
    await archiveSession.ready;
  }

  SmartDialog.config.toast = SmartConfigToast(displayType: .onlyRefresh);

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
      FlutterDisplayMode.supported.then((mode) {
        final String? storageDisplay = prefs.stored(K.displayMode);
        DisplayMode? displayMode;
        if (storageDisplay != null) {
          displayMode = mode.firstWhereOrNull(
            (e) => e.toString() == storageDisplay,
          );
        }
        FlutterDisplayMode.setPreferredMode(displayMode ?? DisplayMode.auto);
      });
    } else {
      ScreenBrightnessPlatform.instance.setAutoReset(false);
    }
  }

  if (Pref.dynamicColor && !kIsWeb && !await appTheme.prepareSystemPalette()) {
    await prefs.write(K.dynamicColor.to(false));
  }

  await RouteRestoreService.instance.load();

  configureNavigation(nav);
  final app = hostApplication(
    child: FeatureScope(
      value: downloads,
      child: const ShellHost(child: MyApp()),
    ),
    keyHandler: onAppKeyEvent,
    stopDownloads: downloads.stop,
  );
  if (startup != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => startup.end());
  }
  if (Pref.enableLog) {
    // 异常捕获 logo记录
    final customParameters = {
      'Build Time': DateFormatUtils.format(
        BuildConfig.buildTime,
        format: DateFormatUtils.longFormatDs,
      ),
      'Commit Hash': BuildConfig.commitHash,
      if (!kIsWeb)
        'MPV Api Version':
            '${NativePlayer.apiVersion >> 16}.${NativePlayer.apiVersion & 0xFFFF}',
    };
    final fileHandler = kIsWeb ? null : LocalReportHandler(diagnosticLog);

    Catcher2(
      [?fileHandler, const ConsoleHandler()],
      app,
      logger: logger,
      customParameters: customParameters,
    );
  } else {
    runApp(app);
  }

  if (PlatformUtils.isDesktop) {
    final window = WindowManager.instance.getCurrent();
    if (window != null) {
      final showTitleBar = Pref.showWindowTitleBar;
      // macOS 隐藏标题栏时改用 contentUnderTitleBar，保持窗口可拖动
      final useContentUnderTitleBar = PlatformUtils.isMacOS && !showTitleBar;
      final (:minSize, :bounds, :shouldMaximize) = calcWindowBounds();
      window
        ..titleBarStyle = useContentUnderTitleBar || showTitleBar
            ? .normal
            : .hidden
        ..isWindowControlButtonsVisible = true
        ..bounds = bounds
        ..isVisibleInTaskbar = true
        ..title = Constants.appName;
      if (!PlatformUtils.isLinux) window.minimumSize = minSize;
      if (useContentUnderTitleBar) window.setContentUnderTitleBar(true);
      // phosh 等 Wayland 手机/平板的面板是 layer-shell，窗口以全屏状态恢复时
      // 会压在状态栏下面（GDK 不感知 exclusive zone）。
      if (Platform.isLinux && window.isFullScreen) window.isFullScreen = false;
      // Windows / macOS 有正常的 workArea，且已有 WindowController 的源头
      // 守卫，这里只给 Linux 上的 phosh 兜底。
      if (Pref.isWindowMaximized || (Platform.isLinux && shouldMaximize)) {
        window.maximize();
      }
      void show([_]) => window
        ..show()
        ..focus();
      switch (WidgetsBinding.instance.schedulerPhase) {
        case .idle || .postFrameCallbacks:
          WidgetsBinding.instance.scheduleFrameCallback(show);
        case .transientCallbacks || .midFrameMicrotasks || .persistentCallbacks:
          WidgetsBinding.instance.addPostFrameCallback(show);
      }
    }
  }
}

KeyEventResult onAppKeyEvent(KeyEvent event) {
  if (event is KeyDownEvent && event.logicalKey == .escape) {
    onAppBack();
    return .handled;
  }
  return .ignored;
}

void onAppBack() {
  if (SmartDialog.checkExist()) {
    SmartDialog.dismiss();
    return;
  }

  nav.navigatorKey.currentState?.maybePop();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: appTheme,
    builder: (context, _) => MaterialApp.router(
      title: Constants.appName,
      theme: appTheme.lightTheme,
      darkTheme: appTheme.darkTheme,
      themeMode: appTheme.mode,
      themeAnimationDuration: AppMotion.duration(context),
      themeAnimationCurve: AppMotion.out,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      locale: appLocale,
      supportedLocales: appLocales,
      routerDelegate: nav,
      routeInformationParser: const AddressParser(),
      builder: FlutterSmartDialog.init(
        toastBuilder: CustomToast.new,
        loadingBuilder: LoadingWidget.new,
        notifyStyle: const FlutterSmartNotifyStyle(
          warningBuilder: NotifyWarning.new,
        ),
        builder: _builder,
      ),
      scrollBehavior: PlatformUtils.isDesktop
          ? const CustomScrollBehavior()
          : null,
    ),
  );

  static Widget _builder(BuildContext context, Widget? child) => BackDetector(
    onBack: onAppBack,
    child: ViewportPreferences(
      android: PlatformUtils.isAndroid,
      applyScale: (scale) =>
          ScaledWidgetsFlutterBinding.instance.scaleFactor = scale,
      child: ReplyDisplay.scope(child!),
    ),
  );
}
