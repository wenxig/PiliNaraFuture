import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/play_pause.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';

extension PlaybackButton on PlPlayerController {
  Widget playPauseButton() => switch (videoPlayerController) {
    final player? => PlayPauseButton(
      initialPlaying: player.state.playing,
      changes: player.stream.playing,
      onPressed: onDoubleTapCenter,
    ),
    null => const SizedBox.square(
      dimension: PlayerControlButton.bottomTarget,
    ),
  };
}
