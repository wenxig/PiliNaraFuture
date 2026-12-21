import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadChineseStrings();
  await testMain();
}
