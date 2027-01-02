import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/play_pause.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class AudioTransportControls extends StatelessWidget {
  const AudioTransportControls({
    super.key,
    required this.leading,
    required this.trailing,
    required this.playing,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    this.previousIcon = Icons.skip_previous_rounded,
    this.nextIcon = Icons.skip_next_rounded,
    this._previousTooltip,
    this._nextTooltip,
  });

  final IconData previousIcon;
  final IconData nextIcon;
  final String? _previousTooltip;
  String get previousTooltip =>
      _previousTooltip ?? tr('audio.transport.previousTooltip');
  final String? _nextTooltip;
  String get nextTooltip => _nextTooltip ?? tr('audio.transport.nextTooltip');
  final Widget leading;
  final Widget trailing;
  final bool playing;
  final VoidCallback? onPrevious;
  final VoidCallback? onPlayPause;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Center(child: leading)),
      Expanded(
        child: Center(
          child: IconButton(
            tooltip: previousTooltip,
            onPressed: onPrevious,
            icon: Icon(previousIcon, size: 40),
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: IconButton(
            tooltip: tr(
              'pages.audio.widgets.transport_controls.tooltip_f03e2b53',
            ),
            onPressed: onPlayPause,
            icon: PlayPauseIcon(playing: playing, size: 40),
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: IconButton(
            tooltip: nextTooltip,
            onPressed: onNext,
            icon: Icon(nextIcon, size: 40),
          ),
        ),
      ),
      Expanded(child: Center(child: trailing)),
    ],
  );
}
