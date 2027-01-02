import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:flutter/services.dart';

/// Picture-in-Picture on iOS, implemented in `ios/Runner/PipPlugin.swift`.
abstract final class IOSPipHelper {
  static const _channel = MethodChannel('io.github.wenxig.pilinarafuture/pip');

  static bool isAvailable = false;

  /// Whether the PiP window is shown or about to be shown.
  static bool isActive = false;

  static bool _autoEnter = false;

  /// Whether the native side needs playback state updates.
  static bool get needsUpdate => isActive || _autoEnter;

  static bool _attached = false;

  static Future<void> init({
    required bool Function() resumed,
    required void Function() onFailure,
    required void Function(bool) onActive,
    required void Function() onBackgroundClose,
    required void Function(bool) onPlayback,
    required void Function(Duration) onSkip,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (!_attached) return;
      switch ((call.method, call.arguments)) {
        case ('onStateChanged', {'active': bool active}):
          final changed = isActive != active;
          isActive = active;
          if (!active && !_autoEnter) _attached = false;
          final args = call.arguments as Map;
          if (changed) onActive(active);
          if (args['error'] != null && resumed()) onFailure();
          if (args['closed'] == true && !resumed()) onBackgroundClose();
        case ('setPlaying', bool playing):
          onPlayback(playing);
        case ('skip', int offset):
          onSkip(Duration(milliseconds: offset));
      }
    });
    try {
      isAvailable = await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } catch (e) {
      isAvailable = false;
      if (kDebugMode) debugPrint('IOSPipHelper init: ${e.runtimeType}');
    }
  }

  static void disconnect() {
    _channel.setMethodCallHandler(null);
    isAvailable = false;
    dispose();
  }

  /// Enters PiP, or arms entering it automatically when the app goes to
  /// background if [autoEnter] is `true`.
  static void enter(
    int textureId, {
    required int? width,
    required int? height,
    required bool autoEnter,
    required Map<String, Object> state,
  }) {
    _attached = true;
    if (autoEnter) _autoEnter = true;
    _channel.invokeMethod('enter', {
      'textureId': textureId,
      'width': ?width,
      'height': ?height,
      'autoEnter': autoEnter,
      ...state,
    });
  }

  static void update(Map<String, Object> state) {
    _channel.invokeMethod('update', state);
  }

  static void disableAutoEnter() {
    if (_autoEnter) {
      _autoEnter = false;
      if (!isActive) _attached = false;
      _channel.invokeMethod('disableAutoEnter');
    }
  }

  static void dispose() {
    final release = _attached;
    _attached = false;
    _autoEnter = false;
    isActive = false;
    if (release) _channel.invokeMethod('dispose');
  }
}
