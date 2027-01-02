import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/platform/environment.dart';

typedef BrowserUpdate = Future<void> Function();

final browserStartup = BrowserStartup(defer: PlatformUtils.isAndroid);

/// Android's proxy feature check and cookie manager both start Chromium.
/// Keep their initial work until the first embedded page. Account changes,
/// especially logout, must still update persistent cookies immediately.
final class BrowserStartup {
  BrowserStartup({required bool defer}) : _active = !defer;
  final _lock = Lock();
  bool _active;
  int _revision = 0, _cookieRevision = 0;
  BrowserUpdate? _proxy, _restore;

  Future<void> configureProxy(BrowserUpdate apply) {
    _revision++;
    _proxy = apply;
    return _active ? _lock.synchronized(_applyProxy) : Future.value();
  }

  Future<void> _applyProxy() async {
    while (_proxy != null) {
      final apply = _proxy!;
      await apply();
      if (identical(_proxy, apply)) _proxy = null;
    }
  }

  Future<void> writeCookies(BrowserUpdate write, {bool startup = false}) {
    _revision++;
    final revision = ++_cookieRevision;
    if (startup && !_active) {
      _restore = write;
      return Future.value();
    }
    _restore = null;
    return _lock.synchronized(() async {
      try {
        await write();
      } catch (_) {
        // A failed logout must be retried before a new browser can inherit
        // the old login. A more recent account update always takes priority.
        if (revision == _cookieRevision) _restore = write;
        rethrow;
      }
    });
  }

  Future<void> prepare() async {
    _active = true;
    // A logout or proxy edit can be queued during the platform call. Don't
    // attach a browser before that newer operation has finished.
    int revision;
    do {
      revision = _revision;
      await _lock.synchronized(() async {
        await _applyProxy();
        if (_restore case final write?) {
          await write();
          if (identical(_restore, write)) _restore = null;
        }
      });
    } while (revision != _revision);
  }

  Future<T> readCookies<T>(Future<T> Function() read) async {
    await prepare();
    return _lock.synchronized(read);
  }
}
