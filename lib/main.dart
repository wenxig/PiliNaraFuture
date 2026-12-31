import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/http/browser_relay.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/settings/settings.dart';

import 'dart:async';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';

import 'dart:io';

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/back_detector.dart';
import 'package:pilinarafuture/common/widgets/custom_toast.dart';
import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart';
import 'package:pilinarafuture/common/widgets/scale_app.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/models/common/theme/theme_color_type.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/desktop/calc_window_position.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/core_palettes_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/ios/pip_helper.dart';
import 'package:pilinarafuture/utils/json_file_handler.dart';
import 'package:pilinarafuture/utils/max_screen_size.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/theme_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:collection/collection.dart';
import 'package:dynamic_color/dynamic_color.dart' show DynamicColorPlugin;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';
import 'package:window_manager/window_manager.dart';

WebViewEnvironment? webViewEnvironment;

EdgeInsets? tmpPadding;

Future<void> _initDownPath() async {
  if (PlatformUtils.isDesktop) {
    final customDownPath = Pref.downloadPath;
    if (customDownPath != null && customDownPath.isNotEmpty) {
      try {
        final dir = Directory(customDownPath);
        if (!dir.existsSync()) {
          await dir.create(recursive: true);
        }
        downloadPath = customDownPath;
      } catch (e) {
        downloadPath = defDownloadPath;
        await prefs.remove(K.downloadPath);
        if (kDebugMode) {
          debugPrint('download path error: $e');
        }
      }
    } else {
      downloadPath = defDownloadPath;
    }
  } else if (PlatformUtils.isAndroid) {
    final externalStorageDirPath = (await getExternalStorageDirectory())?.path;
    downloadPath = externalStorageDirPath != null
        ? path.join(externalStorageDirPath, PathUtils.downloadDir)
        : defDownloadPath;
  } else {
    downloadPath = defDownloadPath;
  }
}

Future<void> _initTmpPath() async {
  tmpDirPath = kIsWeb ? '' : (await getTemporaryDirectory()).path;
}

Future<void> _initAppPath() async {
  appSupportDirPath = kIsWeb
      ? ''
      : (await getApplicationSupportDirectory()).path;
}

void configureNavigation(AppNavigation nav) {
  nav
    ..onAddressChanged = RouteRestoreService.instance.addressChanged
    ..observers = [
      GetObserver(null, Get.routing),
      RouteParametersObserver(nav.activity),
      routeObserver,
      routeStackObserver,
      RouteRestoreService.instance,
      FlutterSmartDialog.observer,
    ];
}

void main() async {
  ScaledWidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('pili.captureStartup')) {
    appPerformance.start();
  }
  final startup = appPerformance.begin(Operation.startup);
  await loadAppStrings(WidgetsBinding.instance.platformDispatcher.locales);
  initializeMediaPlayback();
  await _initAppPath();
  try {
    await appPerformance.measure(Operation.storage, GStorage.init);
  } catch (e) {
    startup?.end(Outcome.failed);
    await LoggerUtils.recordDiagnostic('应用存储初始化失败', {
      'errorType': e.runtimeType.toString(),
    });
    await Utils.copyText(e.toString(), needToast: false);
    if (kDebugMode) debugPrint('GStorage init error: $e');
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
  await Future.wait([
    _initDownPath(),
    _initTmpPath(),
    CacheManager.ensureInitialized(),
    FontUtils.init(),
  ]);
  Get
    ..lazyPut(AccountService.new)
    ..lazyPut(DownloadService.new)
    ..put(DownloadFolderService())
    ..put(DownloadLibraryService());

  if (PlatformUtils.isMobile) {
    if (PlatformUtils.isAndroid) MaxScreenSize.init();
    await Future.wait([
      if (Pref.horizontalScreen) ?fullMode() else ?portraitUpMode(),
      setupServiceLocator(),
      if (PlatformUtils.isIOS) IOSPipHelper.init(),
    ]);
  } else if (PlatformUtils.isWindows) {
    if (await WebViewEnvironment.getAvailableVersion() != null) {
      webViewEnvironment = await WebViewEnvironment.create(
        settings: WebViewEnvironmentSettings(
          additionalBrowserArguments: NetworkProxy.windowsBrowserArguments,
          userDataFolder: path.join(appSupportDirPath, 'flutter_inappwebview'),
        ),
      );
    }
    await setupServiceLocator();
  } else if (PlatformUtils.isMacOS || PlatformUtils.isLinux) {
    await setupServiceLocator();
  }

  Request();
  Request.setCookie();
  RequestUtils.syncHistoryStatus();
  if (kIsWeb) {
    // A different tab can own the exclusive archive lock for its lifetime.
    unawaited(DanmakuDownloadQueue.ready.catchError(Utils.reportError));
  } else {
    await DanmakuDownloadQueue.ready;
  }

  SmartDialog.config.toast = SmartConfigToast(displayType: .onlyRefresh);

  // ESC 全平台注册：平板/手机外接键盘也可用（PageRoute 默认不消费 escape）
  FocusManager.instance.addEarlyKeyEventHandler(onAppKeyEvent);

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

  if (Pref.dynamicColor && !kIsWeb) {
    await MyApp.initPlatformState();
  }

  await RouteRestoreService.instance.load();

  configureNavigation(nav);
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
    final fileHandler = kIsWeb ? null : await JsonFileHandler.init();

    Catcher2(
      [?fileHandler, const ConsoleHandler()],
      const MyApp(),
      logger: logger,
      customParameters: customParameters,
    );
  } else {
    runApp(const MyApp());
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

  Get.key.currentState?.maybePop();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static ColorScheme? _light, _dark;

  static (ThemeData, ThemeData) getAllTheme() {
    final dynamicColor = _light != null && _dark != null && Pref.dynamicColor;

    final ColorScheme lightScheme, darkScheme;
    if (dynamicColor) {
      lightScheme = _light!;
      darkScheme = _dark!;
    } else {
      final customColor = Pref.customColor;
      final brandColor =
          colorThemeTypes.elementAtOrNull(customColor)?.color ??
          Color(customColor);
      final variant = Pref.schemeVariant;

      lightScheme = brandColor.asColorSchemeSeed(variant, .light);
      darkScheme = brandColor.asColorSchemeSeed(variant, .dark);
    }

    return (
      ThemeUtils.lightTheme = ThemeUtils.getThemeData(
        colorScheme: lightScheme,
        isDynamic: dynamicColor,
      ),
      ThemeUtils.darkTheme = ThemeUtils.getThemeData(
        isDark: true,
        colorScheme: darkScheme,
        isDynamic: dynamicColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (light, dark) = getAllTheme();
    return GetMaterialApp.router(
      title: Constants.appName,
      theme: light,
      darkTheme: dark,
      themeMode: ThemeUtils.themeMode = Pref.themeMode,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      locale: appLocale,
      fallbackLocale: chineseLocale,
      supportedLocales: appLocales,
      routerDelegate: nav,
      routeInformationParser: const AddressParser(),
      defaultTransition: Pref.pageTransition,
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
    );
  }

  // 修复后的 Builder 方法
  static Widget _builder(BuildContext context, Widget? child) {
    final uiScale = Pref.uiScale;
    var mediaQuery = MediaQuery.of(context);
    final scale = Pref.defaultTextScale;
    final textScaler = scale == 1
        ? mediaQuery.textScaler
        : TextScaler.linear(scale);

    // 修复 HyperOS 小窗/自由窗口模式下 MediaQuery 异常上报接近整个窗口
    // 高度的安全区 padding，导致内容被顶出屏幕只剩底栏的问题。
    // 参考: https://github.com/flutter/flutter/issues/161086
    if (PlatformUtils.isAndroid) {
      final sizeHeight = mediaQuery.size.height;
      final viewPadding = mediaQuery.viewPadding;
      final topAbnormal = viewPadding.top > sizeHeight * 0.4;
      final bottomAbnormal = viewPadding.bottom > sizeHeight * 0.4;
      if (topAbnormal || bottomAbnormal) {
        mediaQuery = mediaQuery.copyWith(
          padding: mediaQuery.padding.copyWith(
            top: topAbnormal ? 0 : mediaQuery.padding.top,
            bottom: bottomAbnormal ? 0 : mediaQuery.padding.bottom,
          ),
          viewPadding: viewPadding.copyWith(
            top: topAbnormal ? 0 : viewPadding.top,
            bottom: bottomAbnormal ? 0 : viewPadding.bottom,
          ),
        );
      }
    }
    // -----------------------------------------------------------------------

    if (uiScale != 1.0) {
      child = MediaQuery(
        data: mediaQuery.copyWith(
          textScaler: textScaler,
          size: mediaQuery.size / uiScale,
          padding: tmpPadding ?? mediaQuery.padding / uiScale,
          viewInsets: mediaQuery.viewInsets / uiScale,
          viewPadding: tmpPadding ?? mediaQuery.viewPadding / uiScale,
          devicePixelRatio: mediaQuery.devicePixelRatio * uiScale,
        ),
        child: child!,
      );
    } else {
      child = MediaQuery(
        data: mediaQuery.copyWith(
          textScaler: textScaler,
          padding: tmpPadding ?? mediaQuery.padding,
          viewPadding: tmpPadding ?? mediaQuery.viewPadding,
        ),
        child: child!,
      );
    }
    return BackDetector(
      onBack: onAppBack,
      child: child,
    );
  }

  /// from [DynamicColorBuilderState.initPlatformState]
  static Future<bool> initPlatformState() async {
    if (_light != null || _dark != null) return true;
    // Platform messages may fail, so we use a try/catch PlatformException.
    try {
      final colors = await DynamicColorPlugin.channel.invokeMethod(
        DynamicColorPlugin.methodName,
      );

      if (colors != null) {
        final corePalettes = CorePalettesExt.fromList(colors.toList());
        if (kDebugMode) {
          debugPrint('dynamic_color: Core palette detected.');
        }
        _light = corePalettes.toColorScheme();
        _dark = corePalettes.toColorScheme(brightness: Brightness.dark);
        return true;
      }
    } on PlatformException {
      if (kDebugMode) {
        debugPrint('dynamic_color: Failed to obtain core palette.');
      }
    }

    try {
      final Color? accentColor = await DynamicColorPlugin.getAccentColor();

      if (accentColor != null) {
        if (kDebugMode) {
          debugPrint('dynamic_color: Accent color detected.');
        }
        final variant = Pref.schemeVariant;
        _light = accentColor.asColorSchemeSeed(variant, .light);
        _dark = accentColor.asColorSchemeSeed(variant, .dark);
        return true;
      }
    } on PlatformException {
      if (kDebugMode) {
        debugPrint('dynamic_color: Failed to obtain accent color.');
      }
    }
    if (kDebugMode) {
      debugPrint('dynamic_color: Dynamic color not detected on this device.');
    }
    prefs.write(K.dynamicColor.to(false));
    return false;
  }
}
