// Launch the real app and emit one small, content-free line per process.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/main.dart' as app;
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/router/navigation.dart';

import 'launch_metrics.dart';

Future<void> main() async {
  if (!kProfileMode) throw StateError('Use a profile build for measurements.');
  final clock = Stopwatch()..start();
  await app.launchApplication(recordStartup: true);
  final attached = clock.elapsedMicroseconds;
  final binding = WidgetsBinding.instance;
  await binding.waitUntilFirstFrameRasterized.timeout(
    const Duration(seconds: 30),
  );
  final raster = clock.elapsedMicroseconds;
  // The platform signal can arrive before a route is attached. Record the
  // next app frame with a mounted navigator, not a network completion.
  await binding.endOfFrame.timeout(const Duration(seconds: 10));
  final shell =
      nav.navigatorKey.currentState?.mounted == true &&
          binding.lifecycleState == AppLifecycleState.resumed &&
          binding.sendFramesToEngine &&
          binding.renderViews.isNotEmpty
      ? clock.elapsedMicroseconds
      : null;
  await appPerformance.stop();
  final metrics = launchMetrics(
    appPerformance.report!,
    attachedUs: attached,
    rasterSignalUs: raster,
    shellFrameUs: shell,
  );
  debugPrintSynchronously('PNF_LAUNCH ${jsonEncode(metrics)}');
}
