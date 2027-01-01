import 'dart:math' show min;

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/state/signals.dart';

/// The Wi-Fi-only preference applies to the automatic first play of a
/// session, never to an explicit play/pause or the following parts.
final class PlaybackPolicy {
  PlaybackPolicy({required bool autoplay}) : _autoplay = signal(autoplay);
  final Signal<bool> _autoplay;
  bool _initial = true;
  final _quality = LatestIntent();

  bool get autoplay => _autoplay.value;
  set autoplay(bool value) {
    _initial = false;
    _autoplay.value = value;
  }

  /// Return the same network sample for picture, audio and codec selection.
  Future<bool?> network({
    required bool wifiOnly,
    required bool needsProfile,
    required Future<bool> Function() wifi,
    required bool Function() current,
  }) async {
    final check = _initial && _autoplay.peek() && wifiOnly;
    if (!check && !needsProfile) {
      _initial = false;
      return null;
    }
    final connected = await wifi();
    if (!current()) return null;
    if (check && _initial && !connected) _autoplay.value = false;
    _initial = false;
    return connected;
  }

  static int initialQuality({
    required int preferred,
    int? halfScreen,
    required bool fullscreen,
  }) => !fullscreen && halfScreen != null
      ? min(preferred, halfScreen)
      : preferred;

  void cancelUpgrade() => _quality.cancel();

  /// Delayed network information cannot overrule manual quality changes,
  /// a source handoff, or an exit and re-entry to fullscreen.
  Future<void> upgrade({
    required Future<bool> Function() wifi,
    required bool Function() current,
    required int Function(bool) available,
    required int? selected,
    required void Function(int) remember,
    required void Function(int) apply,
  }) async {
    final latest = _quality.begin();
    final connected = await wifi();
    if (!latest() || !current()) return;
    final target = available(connected);
    if (selected != null && target <= selected) {
      remember(selected);
      return;
    }
    remember(target);
    apply(target);
  }
}
