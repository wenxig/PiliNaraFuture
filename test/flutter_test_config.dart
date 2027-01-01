import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/i18n/strings.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The Chrome test server exposes test/ and packages/, not the app
  // asset bundle. Browser tests that use translations inject their bundle.
  if (!kIsWeb) await loadChineseStrings();
  await testMain();
}
