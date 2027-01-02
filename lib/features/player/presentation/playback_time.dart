import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';

/// Shape and scale both lines together. The widest line sets the natural width
/// even if playback briefly exceeds the duration reported by the stream.
class PlaybackTime extends StatelessWidget {
  const PlaybackTime({
    super.key,
    required this.position,
    required this.duration,
  });

  final String position;
  final String duration;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text.rich(
        TextSpan(
          text: '$position\n',
          children: [
            TextSpan(
              text: duration,
              style: const TextStyle(color: Color(0xFFD0D0D0)),
            ),
          ],
        ),
        style: TextStyle(
          fontFamily: 'Monospace',
          fontFeatures: const [FontFeature.tabularFigures()],
          color: Colors.white,
          height: 1.4,
          fontSize: PlatformUtils.isDesktop ? 12 : 10,
        ),
        semanticsLabel: tr('player.playbackTime', [position, duration]),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.right,
        maxLines: 2,
        softWrap: false,
      ),
    ),
  );
}
