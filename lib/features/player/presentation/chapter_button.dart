import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart'
    show computed, ComputedOptions, FlutterComputed, ReadonlySignal;

import 'package:pilinarafuture/common/widgets/disabled_icon.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Reading the clock inside the computed keeps ticks within the same chapter
/// out of the label and its parent toolbar.
class ChapterButton extends StatefulWidget {
  const ChapterButton({
    super.key,
    required this.markers,
    required this.position,
    required this.wide,
    required this.width,
    required this.onTap,
  });

  final ProgressMarkers markers;
  final ReadonlySignal<int> position;
  final bool wide;
  final double width;
  final VoidCallback onTap;

  @override
  State<ChapterButton> createState() => _ChapterButtonState();
}

class _ChapterButtonState extends State<ChapterButton> {
  late var _title = _bind();

  // Read only through ValueListenableBuilder. Tracking the first evaluation
  // with a SignalBuilder also subscribes to the raw position dependency.
  FlutterComputed<(String?, bool)> _bind() => computed(
    () {
      final title = _read();
      return (title, title == '' && !widget.markers.showVP.value);
    },
    options: const ComputedOptions(autoDispose: true),
  );

  String? _read() {
    final points = widget.markers.viewPointList;
    if (points.isEmpty) return null;
    final seconds = widget.position.value;
    for (final point in points) {
      final from = point.from;
      final to = point.to;
      if (from != null && to != null && seconds >= from && seconds < to) {
        return point.title ?? '';
      }
    }
    return '';
  }

  @override
  void didUpdateWidget(ChapterButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.markers, oldWidget.markers) ||
        !identical(widget.position, oldWidget.position)) {
      _title = _bind();
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _title,
    builder: (_, state, _) {
      final (title, disabled) = state;
      if (title == null) return const SizedBox.shrink();
      if (title.isEmpty) {
        return PlayerControlButton(
          width: widget.width,
          height: 30,
          tooltip: tr('plugin.pl_player.view.view.tooltip_dbb3bdfd'),
          icon: DisabledIcon(
            disable: disabled,
            child: const Icon(
              CustomIcons.view_headline_rotate_90,
              size: 22,
              color: Colors.white,
            ),
          ),
          onTap: widget.onTap,
        );
      }
      return PressTarget(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.wide ? 160 : 135),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 4),
                const ExcludeSemantics(
                  child: Text(
                    '>',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
