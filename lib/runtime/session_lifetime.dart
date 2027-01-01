import 'package:pilinarafuture/runtime/view_model.dart';

/// A session may outlive a page during transfers to and from an overlay.
/// Each attachment has its own idempotent release. The last one retires the
/// session permanently, even if cleanup re-enters or throws.
final class SessionLifetime {
  SessionLifetime(this._retire);

  void Function()? _retire;
  int _attachments = 0;

  void Function() retain() {
    if (_retire == null) throw StateError('Session has ended.');
    _attachments++;
    var held = true;
    return () {
      if (!held) return;
      held = false;
      if (--_attachments > 0) return;
      final retire = _retire!;
      _retire = null;
      retire();
    };
  }
}

/// A route and a floating window can independently keep the same model alive.
mixin RetainedSession on ViewModel {
  late final _lifetime = SessionLifetime(dispose);

  void Function() retain() {
    if (disposed) throw StateError('Closed session');
    return _lifetime.retain();
  }
}
