import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/player/presentation/hints.dart';
import 'package:pilinarafuture/features/player/presentation/progress_chart.dart';
import 'package:pilinarafuture/models_new/video/video_shot/data.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

typedef SeekTime = ({int seconds, int total, double? anchor});

/// The player supplies one visible time snapshot. Neither playback ticks nor
/// an image request need to rebuild the video or its controls.
class SeekHint extends StatelessWidget {
  const SeekHint({
    super.key,
    required this.readTime,
    required this.preview,
    required this.image,
    required this.fullscreen,
    required this.largePreview,
  });

  final SeekTime? Function() readTime;
  final ReadonlySignal<LoadingState<PreviewTile>?>? preview;
  final ImageProvider Function(String url) image;
  final bool fullscreen;
  final bool largePreview;

  @override
  Widget build(BuildContext context) => PlayerHint(
    beginScale: 1,
    read: () {
      final time = readTime();
      final frame = preview?.value;
      if (time == null && frame == null) return null;
      final height = largePreview ? 108.0 : 81.0;
      return CustomMultiChildLayout(
        delegate: _SeekLayout(time?.anchor, fullscreen, height),
        children: [
          if (time != null)
            LayoutId(
              id: _Part.time,
              child: HintPill(
                text:
                    '${DurationUtils.formatDuration(time.seconds)} / ${DurationUtils.formatDuration(time.total)}',
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                fontSize: 12,
              ),
            ),
          if (frame != null)
            LayoutId(
              id: _Part.image,
              child: switch (frame) {
                Success(:final response) => PreviewImage(
                  tile: response,
                  image: image(response.url),
                  height: height,
                ),
                _ => _Placeholder(height: height, ratio: 16 / 9),
              },
            ),
        ],
      );
    },
  );
}

enum _Part { time, image }

/// Use the actual tile width for both desktop anchors. This keeps the time
/// under the tile when a sheet of unknown size finishes decoding.
class _SeekLayout extends MultiChildLayoutDelegate {
  _SeekLayout(this.anchor, this.fullscreen, this.height);

  final double? anchor;
  final bool fullscreen;
  final double height;

  @override
  void performLayout(Size size) {
    final desktop = anchor != null;
    final margin = math.min(12.0, size.shortestSide / 2);
    final available = math.max(0.0, size.width - margin * 2);
    final label = hasChild(_Part.time)
        ? layoutChild(
            _Part.time,
            BoxConstraints.loose(Size(available, size.height)),
          )
        : Size.zero;
    const labelBottom = desktopProgressTimeIndicatorBottom;
    final pictureBottom = math.max(
      desktopProgressSeekPreviewBottom,
      labelBottom + label.height + 5,
    );
    final labelTop = math.min(
      label.height * (fullscreen ? 1.2 : .8),
      math.max(0.0, (size.height - label.height) * .2),
    );
    final belowLabel = label.isEmpty ? 0.0 : labelTop + label.height + 5;
    final pictureHeight = math.max(
      0.0,
      size.height - margin - (desktop ? pictureBottom : belowLabel),
    );
    final tile = hasChild(_Part.image)
        ? layoutChild(
            _Part.image,
            BoxConstraints.loose(
              Size(available, math.min(height, pictureHeight)),
            ),
          )
        : Size.zero;

    double horizontal(double center, double width) => (center - width / 2)
        .clamp(margin, math.max(margin, size.width - margin - width))
        .toDouble();
    var center = size.width / 2;
    if (anchor case final value?) {
      const start =
          desktopProgressHorizontalInset + desktopProgressBarHeight / 2;
      final track = math.max(0.0, size.width - start * 2);
      final x = start + track * value.clamp(0, 1);
      final width = math.min(
        available,
        tile.isEmpty ? height * 16 / 9 : tile.width,
      );
      center = horizontal(x, width) + width / 2;
    }
    void place(_Part part, Size child, double top) {
      final y = top
          .clamp(0.0, math.max(0.0, size.height - child.height))
          .toDouble();
      positionChild(part, Offset(horizontal(center, child.width), y));
    }

    if (hasChild(_Part.time)) {
      place(
        _Part.time,
        label,
        desktop ? size.height - labelBottom - label.height : labelTop,
      );
    }
    if (hasChild(_Part.image)) {
      place(
        _Part.image,
        tile,
        desktop
            ? size.height - pictureBottom - tile.height
            : math.max(belowLabel, (size.height - tile.height) / 2),
      );
    }
  }

  @override
  bool shouldRelayout(_SeekLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      height != oldDelegate.height ||
      fullscreen != oldDelegate.fullscreen;
}

/// Image owns the image stream, cache handles and cancellation. Select one
/// cell in the sheet's intrinsic coordinate space, including rectangular grids.
class PreviewImage extends StatelessWidget {
  const PreviewImage({
    super.key,
    required this.tile,
    required this.image,
    required this.height,
  });

  final PreviewTile tile;
  final ImageProvider image;
  final double height;

  static double _axis(int index, int count) =>
      count <= 1 ? 0 : 2 * index / (count - 1) - 1;

  @override
  Widget build(BuildContext context) => Image(
    image: image,
    height: height * tile.rows,
    fit: BoxFit.fill,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
    frameBuilder: (context, raw, frame, _) {
      if (frame == null) {
        return _Placeholder(height: height, ratio: tile.aspectRatio);
      }
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Align(
              widthFactor: 1 / tile.columns,
              heightFactor: 1 / tile.rows,
              alignment: Alignment(
                _axis(tile.column, tile.columns),
                _axis(tile.row, tile.rows),
              ),
              child: raw,
            ),
          ),
        ),
      );
    },
    errorBuilder: (context, _, _) =>
        _Placeholder(height: height, ratio: tile.aspectRatio, failed: true),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.height,
    required this.ratio,
    this.failed = false,
  });

  final double height;
  final double ratio;
  final bool failed;

  @override
  Widget build(BuildContext context) => Container(
    width: height * ratio,
    height: height,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0x94000000),
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      border: Border.all(color: const Color(0x73FFFFFF), width: 1.5),
    ),
    child: failed || MediaQuery.disableAnimationsOf(context)
        ? Icon(
            failed ? Icons.broken_image_outlined : Icons.photo_outlined,
            color: Colors.white70,
            size: 22,
          )
        : const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
  );
}
