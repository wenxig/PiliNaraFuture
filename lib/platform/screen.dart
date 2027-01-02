import 'dart:async';
import 'dart:developer';

import 'package:flutter/services.dart'
    show SystemChrome, SystemUiOverlay, DeviceOrientation;

import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/device_utils.dart';

bool _isDesktopFullScreen = false;

void enterDesktopFullScreen({bool inAppFullScreen = false}) {
  if (!inAppFullScreen && !_isDesktopFullScreen) {
    WindowController.instance.window?.isFullScreen = _isDesktopFullScreen =
        true;
  }
}

void exitDesktopFullScreen() {
  if (_isDesktopFullScreen) {
    WindowController.instance.window?.isFullScreen = _isDesktopFullScreen =
        false;
  }
}

/// A platform channel may reply after a newer rotation or system-bar request.
/// Apply one request at a time, retaining only the latest unstarted target.
/// A failure never marks that value as applied, so a later retry is possible.
final class ScreenRequest<T extends Object> {
  ScreenRequest(this._apply, {T? initial, required this.onError})
    : _applied = initial,
      _target = initial;

  final Future<void> Function(T) _apply;
  final void Function(Type) onError;
  T? _applied;
  T? _target;
  T? get target => _target;
  Completer<void>? _pending;
  bool _force = false;

  Future<void>? request(T next, {bool force = false}) {
    if (!force && next == _target) return _pending?.future;
    _target = next;
    _force = force;
    final pending = _pending;
    if (pending != null) return pending.future;
    final waiter = _pending = Completer<void>();
    unawaited(_drain(waiter));
    return waiter.future;
  }

  Future<void> _drain(Completer<void> waiter) async {
    try {
      while (_applied != _target || _force) {
        final next = _target!;
        _force = false;
        try {
          await _apply(next);
          _applied = next;
        } catch (error) {
          // A failed call can have partially changed the platform. Always
          // apply a different pending target, even the previous value.
          if (_target == next && !_force) {
            _target = _applied;
          } else {
            _force = true;
          }
          onError(error.runtimeType);
        }
      }
    } finally {
      _pending = null;
      waiter.complete();
    }
  }
}

void _failed(Type type) =>
    log('Screen change failed ($type)', name: 'platform.display');

final _orientation = ScreenRequest<List<DeviceOrientation>>(
  SystemChrome.setPreferredOrientations,
  onError: _failed,
);
Future<void>? _setPreferredOrientations(List<DeviceOrientation> orientations) =>
    DeviceUtils.isChromeOS ? null : _orientation.request(orientations);

Future<void>? portraitUpMode() {
  return _setPreferredOrientations(const [.portraitUp]);
}

Future<void>? portraitDownMode() {
  return _setPreferredOrientations(const [.portraitDown]);
}

Future<void>? landscapeLeftMode() {
  return _setPreferredOrientations(const [.landscapeLeft]);
}

Future<void>? landscapeRightMode() {
  return _setPreferredOrientations(const [.landscapeRight]);
}

Future<void>? fullMode() {
  return _setPreferredOrientations(
    const [.portraitUp, .portraitDown, .landscapeLeft, .landscapeRight],
  );
}

final _bars = ScreenRequest<bool>(
  (visible) => visible
      ? SystemChrome.setEnabledSystemUIMode(
          PlatformUtils.isAndroid && DeviceUtils.sdkInt < 29
              ? .manual
              : .edgeToEdge,
          overlays: SystemUiOverlay.values,
        )
      : SystemChrome.setEnabledSystemUIMode(.immersiveSticky),
  initial: true,
  onError: _failed,
);
bool get systemBarsVisible => _bars.target!;
Future<void>? hideSystemBar({bool force = false}) =>
    _bars.request(false, force: force);
Future<void>? showSystemBar() => _bars.request(true);

/// A settings preview can open from either a portrait route or an already
/// fullscreen player. Restore exactly the orientation and bars it inherited.
final class LandscapePreview {
  List<DeviceOrientation>? _before;
  bool _active = false;
  bool _restoreBars = false;

  void enter({bool immersive = false}) {
    if (_active || !PlatformUtils.isMobile) return;
    _active = true;
    _before = _orientation.target;
    _restoreBars = immersive && systemBarsVisible;
    if (_restoreBars) unawaited(hideSystemBar());
    unawaited(
      PlatformUtils.isAndroid ? landscapeLeftMode() : landscapeRightMode(),
    );
  }

  void close({required bool autoRotate}) {
    if (!_active) return;
    _active = false;
    if (_restoreBars) unawaited(showSystemBar());
    final before = _before;
    _before = null;
    unawaited(
      before != null
          ? _setPreferredOrientations(before)
          : autoRotate
          ? fullMode()
          : portraitUpMode(),
    );
  }
}
