import 'package:pilinarafuture/features/player/domain/double_tap_seek_layout.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// Old installs stored one common duration. An explicit direction continues
/// to override it, including a zero value.
extension SeekPreferences on Settings {
  int get doubleTapBackwardDuration =>
      stored(K.doubleTapBackwardDuration) ?? read(K.fastForBackwardDuration);
  int get doubleTapForwardDuration =>
      stored(K.doubleTapForwardDuration) ?? read(K.fastForBackwardDuration);

  DoubleTapSeekLayout get doubleTapLayout => DoubleTapSeekLayout.normalize(
    backwardPercent:
        stored(K.doubleTapBackwardZone) ??
        DoubleTapSeekLayout.defaultBackwardPercent,
    forwardPercent:
        stored(K.doubleTapForwardZone) ??
        DoubleTapSeekLayout.defaultForwardPercent,
  );

  Future<void> saveSeekLayout(DoubleTapSeekLayout layout) => writeAll([
    K.doubleTapBackwardZone.to(layout.backwardPercent),
    K.doubleTapForwardZone.to(layout.forwardPercent),
  ]);
}
