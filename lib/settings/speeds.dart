import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/settings/settings.dart';

enum SpeedAction { add, defaultSpeed, hold, remove }

enum SpeedChange { saved, duplicate, invalid, protected, stale, failed }

/// Presets and per-creator overrides keep their independent legacy keys.
/// Every operation resolves the current collection at the point of mutation.
extension PlaybackSpeeds on Settings {
  List<double> get speedList => read(K.speedsList);
  Map<int, AuthorPlaySpeed> get authorPlaySpeeds => read(K.authorPlaySpeeds);
  double get defaultSpeed => _validSpeed(K.playSpeedDefault);
  double get holdSpeed => _validSpeed(K.longPressSpeedDefault);

  double _validSpeed(DoubleKey key) {
    final value = read(key);
    return value > 0 ? value : key.initial;
  }

  double playSpeedForAuthor(int? mid) => mid == null
      ? defaultSpeed
      : resolvePlaySpeedForAuthor(
          mid: mid,
          authorSpeeds: authorPlaySpeeds,
          defaultSpeed: defaultSpeed,
        );

  Future<SpeedChange> editSpeed(SpeedAction action, double speed) async {
    if (!speed.isFinite || speed <= 0) return .invalid;
    final speeds = speedList;
    if (action == .add) {
      if (speeds.contains(speed)) return .duplicate;
    } else if (!speeds.contains(speed)) {
      return .stale;
    }
    if (action == .remove &&
        (speed == 1 || speed == defaultSpeed || speed == holdSpeed)) {
      return .protected;
    }
    if (action == .hold && read(K.enableAutoLongPressSpeed)) return .stale;
    return _saveSpeed(switch (action) {
      .add => K.speedsList.to([...speeds, speed]..sort()),
      .remove => K.speedsList.to([...speeds]..remove(speed)),
      .defaultSpeed => K.playSpeedDefault.to(speed),
      .hold => K.longPressSpeedDefault.to(speed),
    });
  }

  /// Refuse to overwrite the same creator changed in another editor.
  /// A different creator can be edited without invalidating this selection.
  Future<SpeedChange> editAuthor(
    int mid, {
    required AuthorPlaySpeed? expected,
    required AuthorPlaySpeed? next,
  }) async {
    final entries = authorPlaySpeeds;
    if (entries[mid] != expected) return .stale;
    if (next == null && expected == null) return .saved;
    if (next != null) {
      if (mid <= 0 ||
          next.mid != mid ||
          !next.speed.isFinite ||
          next.speed <= 0) {
        return .invalid;
      }
      if (!speedList.contains(next.speed)) return .stale;
    }
    final updated = {...entries};
    if (next == null) {
      updated.remove(mid);
    } else {
      updated[mid] = next;
    }
    return _saveSpeed(K.authorPlaySpeeds.to(updated));
  }

  Future<SpeedChange> _saveSpeed(Change change) async {
    try {
      await write(change);
      return .saved;
    } catch (_) {
      return .failed;
    }
  }
}
