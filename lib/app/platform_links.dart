import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/links.dart';

import 'package:pilinarafuture/router/browser_stub.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/router/browser_web.dart'
    as browser;

/// One subscription per app lifetime. A queued web launch cannot fire after exit.
final class PlatformLinks {
  PlatformLinks(this.links);
  final LinkNavigation links;
  StreamSubscription<Uri>? _subscription;
  bool _closed = false;
  bool _started = false;

  void start() {
    if (_closed || _started) return;
    _started = true;
    if (kIsWeb) {
      final source = Uri.tryParse(Uri.base.queryParameters['source'] ?? '');
      browser.consumeSource();
      if (Uri.base.fragment.isEmpty &&
          source != null &&
          source.scheme == 'https' &&
          const {'bilibili.com', 'www.bilibili.com'}.contains(source.host) &&
          source.pathSegments.any((p) => p.isNotEmpty)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_closed) links.routeUri(source, selfHandle: true, off: true);
        });
      }
      return;
    }
    _subscription = AppLinks().uriLinkStream.listen((uri) {
      if (_closed) return;
      if (PlatformUtils.isDesktop) {
        WindowController.instance.window
          ?..show()
          ..focus();
      }
      links.routeUri(uri);
    });
  }

  Future<void> close() async {
    _closed = true;
    await _subscription?.cancel();
    _subscription = null;
  }
}
