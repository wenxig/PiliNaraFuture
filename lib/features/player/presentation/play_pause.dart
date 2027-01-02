import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/spring.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class PlayPauseIcon extends StatelessWidget {
  const PlayPauseIcon({
    super.key,
    required this.playing,
    required this.size,
    this.color,
    this.semanticLabel,
  });

  final bool playing;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => SpringProgress(
    open: playing,
    builder: (_, progress) => AnimatedIcon(
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      icon: AnimatedIcons.play_pause,
      progress: progress,
    ),
  );
}

class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.initialPlaying,
    required this.changes,
    required this.onPressed,
  });

  final bool initialPlaying;
  final Stream<bool> changes;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PlayerControlButton(
    width: PlayerControlButton.bottomTarget,
    height: PlayerControlButton.bottomTarget,
    onTap: onPressed,
    icon: Center(
      child: StreamBuilder<bool>(
        key: ObjectKey(changes),
        stream: changes,
        initialData: initialPlaying,
        builder: (context, snapshot) {
          final playing = snapshot.data ?? initialPlaying;
          return PlayPauseIcon(
            playing: playing,
            semanticLabel: playing
                ? tr(
                    'plugin.pl_player.widgets.play_pause_btn.semanticlabel_8d12fc0d',
                  )
                : tr(
                    'plugin.pl_player.widgets.play_pause_btn.semanticlabel_c3396195',
                  ),
            color: Colors.white,
            size: 20,
          );
        },
      ),
    ),
  );
}
