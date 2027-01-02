import 'dart:math' show max, min;

import 'package:nativeapi/nativeapi.dart'
    show Rectangle, Size, TitleBarStyle, Window;

import 'package:pilinarafuture/state/signals.dart';

typedef _Restore = ({
  Rectangle bounds,
  Size minimum,
  double aspect,
  TitleBarStyle? titleBar,
  bool pinned,
});

/// Owns the temporary changes to the main desktop window. Native move/resize
/// events include intermediate values, so remember only the last PiP bounds
/// when leaving, and suppress normal geometry persistence until restored.
final class PlayerWindow {
  PlayerWindow(this._current);

  final Window? Function() _current;
  final _pip = signal<Object?>(null);
  late final _pinned = signal(_current()?.isAlwaysOnTop ?? false);
  ReadonlySignal<bool> get pinned => _pinned;
  bool inPip(Object owner) => identical(_pip.value, owner);
  bool get changingGeometry => _restore != null;
  _Restore? _restore;
  Rectangle? _last;
  ({Object owner, bool originalPin})? _control;

  Window? _available(Object owner) {
    final control = _control;
    return control == null || identical(control.owner, owner)
        ? _current()
        : null;
  }

  void pin(Object owner, bool value) {
    if (changingGeometry) return;
    final window = _available(owner);
    if (window == null) return;
    final original = window.isAlwaysOnTop;
    window.isAlwaysOnTop = value;
    _control ??= (owner: owner, originalPin: original);
    _pinned.value = value;
  }

  void enter(
    Object owner, {
    required (int, int) decoded,
    required (int?, int?) source,
    required bool hideTitleBar,
  }) {
    if (changingGeometry) return;
    final window = _available(owner);
    if (window == null || window.isFullScreen) return;
    // Never combine a single decoded dimension with one from the metadata.
    final aspect = switch (decoded) {
      (final w, final h) when w > 0 && h > 0 => w / h,
      _ => switch (source) {
        (final w?, final h?) when w > 0 && h > 0 => w / h,
        _ => 16 / 9,
      },
    };
    final before = _restore = (
      bounds: window.bounds,
      minimum: window.minimumSize,
      aspect: window.aspectRatio,
      titleBar: hideTitleBar ? window.titleBarStyle : null,
      pinned: window.isAlwaysOnTop,
    );
    final size = _size(aspect, 280);
    final minimum = _size(aspect, 160);
    try {
      if (hideTitleBar) window.titleBarStyle = .hidden;
      window
        ..minimumSize = minimum
        ..isAlwaysOnTop = true;
      if (_last case final last?) {
        window.bounds = _fit(last, before.bounds, size, minimum, aspect);
      } else {
        window.contentSize = size;
      }
      window.aspectRatio = aspect;
    } catch (_) {
      _restoreWindow(window, before);
      rethrow;
    }
    _control ??= (owner: owner, originalPin: before.pinned);
    _pinned.value = true;
    _pip.value = owner;
  }

  static Size _size(double aspect, double shortSide) => Size(
    width: shortSide * max(1.0, aspect),
    height: shortSide / min(1.0, aspect),
  );

  static Rectangle _fit(
    Rectangle last,
    Rectangle normal,
    Size size,
    Size minimum,
    double aspect,
  ) {
    final portrait = aspect < 1;
    final same = (last.height > last.width) == portrait;
    // Preserve the width within one orientation, or the long side when
    // switching between a horizontal clip and a vertical one.
    final width = switch ((same, portrait)) {
      (true, _) => last.width,
      (false, true) when last.width > size.height =>
        min(last.width, normal.height) * aspect,
      (false, true) => size.width,
      (false, false) => max(last.height, size.width),
    };
    final target = max(width, minimum.width);
    return Rectangle(
      x: last.x,
      y: last.y,
      width: target,
      height: target / aspect,
    );
  }

  void exit(Object owner) {
    final before = _restore;
    if (before == null || !identical(_pip.peek(), owner)) return;
    final window = _current();
    if (window != null) {
      final last = window.bounds;
      if (last.width > 0 && last.height > 0) _last = last;
    }
    _restoreWindow(window, before);
  }

  void _restoreWindow(Window? window, _Restore before) {
    try {
      if (window != null) {
        // Release the video ratio before applying normal window dimensions.
        window.aspectRatio = 0;
        if (before.titleBar case final style?) window.titleBarStyle = style;
        window
          ..minimumSize = before.minimum
          ..bounds = before.bounds
          ..aspectRatio = before.aspect
          ..isAlwaysOnTop = before.pinned;
      }
    } finally {
      _restore = null;
      _pinned.value = before.pinned;
      _pip.value = null;
    }
  }

  void release(Object owner) {
    final control = _control;
    if (control == null || !identical(control.owner, owner)) return;
    try {
      exit(owner);
      if (_pinned.peek() != control.originalPin) {
        _current()?.isAlwaysOnTop = control.originalPin;
        _pinned.value = control.originalPin;
      }
    } finally {
      _control = null;
    }
  }

  void detach() {
    if (_control case final control?) release(control.owner);
    _last = null;
  }
}
