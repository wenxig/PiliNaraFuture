import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/i18n/strings.dart';

// These integration tests run an upstream and a proxy on ephemeral local ports.
// Keep real off-device connections disabled, as in the Flutter test binding.
class _LoopbackOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..findProxy = ((_) => 'DIRECT')
        ..connectionFactory = (uri, _, _) {
          if (uri.host != 'localhost' &&
              InternetAddress.tryParse(uri.host)?.isLoopback != true) {
            throw StateError('Expected a loopback test server');
          }
          return Socket.startConnect(uri.host, uri.port);
        };
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadChineseStrings();
  HttpOverrides.global = _LoopbackOverrides();
  await testMain();
}
