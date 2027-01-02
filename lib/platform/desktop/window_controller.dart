import 'package:nativeapi/nativeapi.dart' as nativeapi;
import 'package:window_manager/window_manager.dart';

import 'package:pilinarafuture/platform/desktop/player_window.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/window.dart';
import 'package:pilinarafuture/settings/settings.dart';

class WindowController {
  WindowController._();
  static WindowController get instance => _instance;
  static final WindowController _instance = WindowController._();

  int? _windowId;
  nativeapi.Window? _window;
  nativeapi.Window? get window => _window;

  double? _opacity;

  bool _isMaximized = false;
  set windowMaximizedPref(bool value) {
    prefs.write(K.isWindowMaximized.to(value));
  }

  late bool minimizeOnExit = prefs.read(K.minimizeOnExit);
  WindowPlayback? _playback;
  late final player = PlayerWindow(() => _window);
  late bool _pauseOnMinimize = prefs.read(K.pauseOnMinimize);
  set pauseOnMinimize(bool value) {
    _pauseOnMinimize = value;
    if (!value) _playback?.cancel();
  }

  late Future<void> Function() _onQuit;
  late bool _hasTray;

  void init({
    required Future<void> Function() onQuit,
    required bool hasTray,
    required WindowPlayback playback,
  }) {
    _playback = playback;
    _onQuit = onQuit;
    _hasTray = hasTray;
    assert(_window == null);

    final window = WindowManager.instance.getCurrent();
    if (window == null) return;
    _window = window;
    _windowId = window.addListener(_windowListener);
    _isMaximized = window.isMaximized;
  }

  void _windowListener(WindowEvent event) {
    switch (event) {
      case WindowFocusedEvent():
        // https://github.com/leanflutter/window_manager/issues/571
        _setOpacityOnWindows(1.0);
        break;
      case WindowBlurredEvent():
        break;
      case WindowMinimizedEvent():
        _pauseIfNeeded();
      case WindowMaximizedEvent():
        windowMaximizedPref = _isMaximized = true;
        break;
      case WindowRestoredEvent():
        _playback?.show();
        if (_isMaximized) {
          windowMaximizedPref = _isMaximized = false;
        }
        break;
      case WindowMovedEvent():
        onWindowMoved();
        break;
      case WindowResizedEvent():
        onWindowResized();
        break;
      case WindowCreatedEvent():
        break;
      case WindowClosedEvent():
        break;
      case WindowEnteredFullScreenEvent():
        break;
      case WindowExitedFullScreenEvent():
        break;
      case WindowCloseRequestedEvent():
        event.request.cancel();
        if (_hasTray && minimizeOnExit) {
          _hide();
        } else {
          _onQuit();
        }
        break;
      case WindowPropertyChangedEvent():
        break;
      case WindowOcclusionChangedEvent():
        break;
      case nativeapi.WindowDockedEvent():
        break;
      case nativeapi.WindowScaleFactorChangedEvent():
      case nativeapi.WindowUndockedEvent():
        break;
    }
  }

  // Never save compositor-controlled or temporary player bounds as the
  // user's normal window size, especially on narrow Wayland displays.
  nativeapi.Window? get _normalWindow {
    final window = _window;
    if (window == null ||
        player.changingGeometry ||
        window.isFullScreen ||
        window.isMaximized) {
      return null;
    }
    return window;
  }

  void onWindowMoved() {
    final window = _normalWindow;
    if (window == null) return;
    final position = window.position;
    prefs.write(K.windowPosition.to([position.x, position.y]));
  }

  void onWindowResized() {
    final window = _normalWindow;
    if (window == null) return;
    final bounds = window.bounds;
    prefs.writeAll([
      K.windowSize.to([bounds.width, bounds.height]),
      K.windowPosition.to([bounds.x, bounds.y]),
    ]);
  }

  void _pauseIfNeeded() {
    if (_pauseOnMinimize) _playback?.hide();
  }

  void _setOpacityOnWindows(double opacity) {
    if (PlatformUtils.isWindows && _opacity != opacity) {
      _opacity = opacity;
      _window?.opacity = opacity;
    }
  }

  void _hide() {
    _pauseIfNeeded();
    // https://github.com/leanflutter/window_manager/issues/571
    _setOpacityOnWindows(0.0);
    _window?.hide();
  }

  void show() {
    _window
      ?..show()
      ..focus();
    _playback?.show();
  }

  void toggleVisibility() {
    final window = _window;
    if (window == null) return;
    window.isVisible ? _hide() : show();
  }

  void dispose() {
    _playback?.cancel();
    _playback = null;
    _window?.removeListener(_windowId!);
    player.detach();
    _window = null;
  }
}
