import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/features/subtitles/application/appearance.dart';
import 'package:pilinarafuture/features/subtitles/presentation/surface.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/settings/settings.dart';

CaptionStyle subtitleConfiguration(
  SubtitleAppearance appearance, {
  required bool fullscreen,
  required bool avoidControls,
}) {
  (TextStyle, TextStyle?) styles(SubtitleLane lane) {
    final opacity = appearance[lane.opacity];
    final style = TextStyle(
      height: 1.5,
      fontSize: 16 * appearance[fullscreen ? lane.fullscreenScale : lane.scale],
      letterSpacing: 0.1,
      wordSpacing: 0.1,
      color: Colors.white,
      fontWeight: FontWeight.values[appearance[lane.weight].round()],
      backgroundColor: opacity == 0
          ? null
          : Colors.black.withValues(alpha: opacity),
    );
    final stroke = opacity == 0
        ? style.copyWith(
            foreground: Paint()
              ..color = Colors.black
              ..style = PaintingStyle.stroke
              ..strokeWidth = appearance[lane.stroke],
          )
        : null;
    return (style, stroke);
  }

  final (primary, outline) = styles(.primary);
  final (secondary, secondaryOutline) = styles(.secondary);
  final horizontal = appearance[K.subtitlePaddingH];
  final bottom = appearance[K.subtitlePaddingB];
  return CaptionStyle(
    style: primary,
    strokeStyle: outline,
    secondaryStyle: secondary,
    secondaryStrokeStyle: secondaryOutline,
    spacing: appearance[K.subtitleSecondarySpacing],
    padding: EdgeInsets.only(
      left: horizontal,
      right: horizontal,
      bottom: avoidControls && bottom < 70 ? 70 : bottom,
    ),
    textScaleFactor: 1,
  );
}

/// Clearance belongs to the individual surface. A restored player can be
/// mounted while the old one is still fading out with different controls.
class SubtitleLayer extends StatefulWidget {
  const SubtitleLayer({
    super.key,
    required this.player,
    required this.appearance,
    required this.fullscreen,
    required this.controls,
  });
  final PlatformPlayer player;
  final SubtitleAppearance appearance;
  final bool fullscreen, controls;

  @override
  State<SubtitleLayer> createState() => _SubtitleLayerState();
}

class _SubtitleLayerState extends State<SubtitleLayer> {
  bool _moved = false;

  @override
  void didUpdateWidget(SubtitleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.controls ||
        widget.appearance != oldWidget.appearance ||
        widget.player != oldWidget.player) {
      _moved = false;
    }
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final appearance = widget.appearance;
      final configuration = subtitleConfiguration(
        appearance,
        fullscreen: widget.fullscreen,
        avoidControls: widget.controls && !_moved,
      );
      final draggable = appearance.draggable;
      return IgnorePointer(
        ignoring: !draggable,
        child: SubtitleSurface(
          player: widget.player,
          configuration: configuration,
          enableDragSubtitle: draggable,
          onUpdatePadding: (padding) {
            final bottom = padding.bottom;
            if (!mounted ||
                !draggable ||
                !bottom.isFinite ||
                bottom.round() == configuration.padding.bottom) {
              return;
            }
            if (widget.controls && !_moved) setState(() => _moved = true);
            appearance.move(bottom);
          },
        ),
      );
    },
  );
}
