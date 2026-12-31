import 'dart:async';

import 'package:flutter/foundation.dart';

/// One gate per detail page. The shared player can already have completed its
/// first-frame future for another video, or still expose a 1x1 idle texture.
class FirstFrame extends ValueNotifier<bool> {
  FirstFrame() : super(false);

  VoidCallback? _detach;
  int _revision = 0;

  void watch({
    required Future<void> rendered,
    required Listenable output,
    required Stream<(int, int)> sizes,
    required bool Function() hasPicture,
  }) {
    if (value) return;
    _stop();
    final revision = _revision;
    rendered.then((_) {
      if (_revision != revision) return;
      void check() {
        if (_revision == revision && hasPicture()) finish();
      }

      output.addListener(check);
      final subscription = sizes.listen((_) => check());
      _detach = () {
        output.removeListener(check);
        subscription.cancel();
      };
      check();
    });
  }

  void _stop() {
    _revision++;
    _detach?.call();
    _detach = null;
  }

  void finish() {
    _stop();
    value = true;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
