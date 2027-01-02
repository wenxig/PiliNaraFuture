import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:nativeapi/nativeapi.dart' show Rectangle;
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

/// The desktop runner starts hidden. Mirror the normal app's window setup
/// without opening its saved preferences or changing its saved bounds.
Future<void> prepareBenchmarkWindow() async {
  if (Platform.isAndroid) {
    // This flag follows the activity window. It does not modify the device
    // timeout or unlock the device, and clears when the benchmark exits.
    await WakelockPlus.enable();
    return;
  }
  if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) return;
  final binding = WidgetsBinding.instance;
  final window = WindowManager.instance.getCurrent();
  if (window == null) throw StateError('No native benchmark window');
  window
    ..titleBarStyle = .normal
    ..bounds = const Rectangle(x: 48, y: 48, width: 1024, height: 704)
    ..show()
    ..focus();
  runApp(const SizedBox.shrink());
  final view = binding.platformDispatcher.views.first;
  const timeout = Duration(seconds: 5);
  final watch = Stopwatch()..start();
  do {
    await binding.endOfFrame.timeout(timeout);
    if (watch.elapsed > timeout) throw StateError('No drawable benchmark view');
  } while (view.physicalSize.isEmpty);
  await binding.endOfFrame.timeout(timeout);
}
