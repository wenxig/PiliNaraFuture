import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/app/bootstrap.dart';
import 'package:pilinarafuture/app/lifetime.dart';
import 'package:pilinarafuture/app/routing.dart';
import 'package:pilinarafuture/app/runner.dart';
import 'package:pilinarafuture/app/window.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/back_detector.dart';
import 'package:pilinarafuture/common/widgets/custom_toast.dart';
import 'package:pilinarafuture/common/widgets/scale_app.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/replies/presentation/appearance.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/viewport.dart';

Future<void> main() => launchApplication(
  recordStartup: const bool.fromEnvironment('pili.captureStartup'),
);

/// The profile entry point follows the same initialization path as a normal
/// launch. Keep the framework binding and runApp in the caller's zone.
Future<void> launchApplication({required bool recordStartup}) async {
  ScaledWidgetsFlutterBinding.ensureInitialized();
  nav = createAppNavigation();
  if (recordStartup) appPerformance.start();
  final startup = appPerformance.begin(Operation.startup);
  TraceSpan? mount;
  try {
    final downloads =
        await (startup?.run(prepareApplication) ?? prepareApplication());
    if (downloads == null) {
      startup?.end(Outcome.failed);
      return;
    }
    mount = startup?.run(() => appPerformance.begin(Operation.startupMount));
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        mount?.end();
        startup.end();
      });
    }
    runApplication(app);
    showMainWindow();
  } catch (_) {
    mount?.end(Outcome.failed);
    startup?.end(Outcome.failed);
    rethrow;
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
    SmartDialog.dismiss<void>();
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
