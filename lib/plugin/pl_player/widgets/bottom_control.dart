import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/download_speed.dart';
import 'package:pilinarafuture/features/player/presentation/progress_chart.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';

class BottomControl extends StatelessWidget {
  const BottomControl({
    super.key,
    required this.animCtr,
    required this.controller,
    required this.buildBottomControl,
    required this.markers,
    this.isPipMode = false,
    this.rightControlInset = 34,
  });

  final double rightControlInset;
  final AnimationController animCtr;
  final PlPlayerController controller;
  final ValueGetter<Widget> buildBottomControl;
  final ProgressMarkers markers;
  final bool isPipMode;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final primary = colorScheme.isLight
        ? colorScheme.inversePrimary
        : colorScheme.primary;

    return Padding(
      padding: const .fromLTRB(10, 12, 10, desktopProgressBottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isPipMode && !markers.isFileSource)
            SignalBuilder(
              builder: (_) {
                if (!controller.usesFullscreenLayout) {
                  return const SizedBox.shrink();
                }
                final layout = controller.fullscreenLayout.value;
                final hasButtons = layout.items(.right).any(layout.showInBar);
                // 外层已有 10 像素边距，网速与最靠内的按钮再间隔 8 像素。
                final right = hasButtons
                    ? rightControlInset +
                          PlayerControlButton.defaultSize +
                          8 -
                          10
                    : 10.0;
                return Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: right, bottom: 4),
                    child: IgnorePointer(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PlaybackDownloadSpeed(
                          controller: controller,
                          alwaysVisible: true,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              10,
              0,
              10,
              desktopProgressInnerBottomPadding,
            ),
            child: SignalBuilder(
              builder: (_) => IgnorePointer(
                ignoring: !controller.showControls.value,
                child: PlaybackTrack(
                  controller: controller,
                  markers: markers,
                  primary: primary,
                  isPipMode: isPipMode,
                  controls: animCtr,
                ),
              ),
            ),
          ),
          buildBottomControl(),
        ],
      ),
    );
  }
}
