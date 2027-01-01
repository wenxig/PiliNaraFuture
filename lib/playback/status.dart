import 'package:pilinarafuture/state/signals.dart';

enum DataStatus { none, loading, loaded, error }

extension PlPlayerDataStatus on Signal<DataStatus> {
  bool get none => value == DataStatus.none;
  bool get loading => value == DataStatus.loading;
  bool get loaded => value == DataStatus.loaded;
  bool get error => value == DataStatus.error;
}

enum PlayerStatus {
  completed,
  playing,
  paused,
  ;

  bool get isCompleted => this == PlayerStatus.completed;
  bool get isPlaying => this == PlayerStatus.playing;
  bool get isPaused => this == PlayerStatus.paused;
}
