import 'dart:io' show exit;

import 'package:win32/win32.dart' as kernel32;

import 'package:pilinarafuture/platform/environment.dart';

void exitApplication() {
  if (PlatformUtils.isWindows) {
    // flutter_inappwebview
    // 6.2.0-beta.2+ https://github.com/pichillilorenzo/flutter_inappwebview/issues/2482
    // 6.1.5 https://github.com/pichillilorenzo/flutter_inappwebview/issues/2512#issuecomment-3031039587
    final hProcess = kernel32.GetCurrentProcess();
    kernel32.TerminateProcess(hProcess, 0);
  } else {
    exit(0);
  }
}
