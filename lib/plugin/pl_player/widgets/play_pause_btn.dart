import 'package:pilinarafuture/plugin/pl_player/widgets/common_btn.dart';
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/press_feedback.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:async';

import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';

class PlayOrPauseButton extends StatefulWidget {
  final PlPlayerController plPlayerController;

  const PlayOrPauseButton({super.key, required this.plPlayerController});

  @override
  PlayOrPauseButtonState createState() => PlayOrPauseButtonState();
}

class PlayOrPauseButtonState extends State<PlayOrPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final StreamSubscription<bool> subscription;
  late Player player;

  @override
  void initState() {
    super.initState();
    player = widget.plPlayerController.videoPlayerController!;
    controller = AnimationController(
      vsync: this,
      value: player.state.playing ? 1 : 0,
      duration: AppMotion.standard,
    );
    subscription = player.stream.playing.listen((playing) {
      if (playing) {
        controller.forward();
      } else {
        controller.reverse();
      }
    });
  }

  @override
  void dispose() {
    subscription.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ComBtn.bottomTarget,
      height: ComBtn.bottomTarget,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.plPlayerController.onDoubleTapCenter,
        child: PressFeedback(
          enabled: true,
          child: Center(
            child: AnimatedIcon(
              semanticLabel: player.state.playing
                  ? tr(
                      'plugin.pl_player.widgets.play_pause_btn.semanticlabel_8d12fc0d',
                    )
                  : tr(
                      'plugin.pl_player.widgets.play_pause_btn.semanticlabel_c3396195',
                    ),
              progress: controller.drive(CurveTween(curve: Curves.easeInOut)),
              icon: AnimatedIcons.play_pause,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
