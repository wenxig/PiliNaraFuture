import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Both history and watch-later use seconds, with -1 meaning completed.
Iterable<Widget> watchProgress({
  required ColorScheme colors,
  required int? progress,
  required int? duration,
  required String completed,
  bool showUnstarted = false,
  bool compact = false,
}) sync* {
  final started = progress != null && progress != 0;
  final length = duration ?? 0;
  if (!started && !showUnstarted) {
    if (length > 0) {
      yield PBadge(
        text: DurationUtils.formatDuration(length),
        right: 6,
        bottom: 6,
        type: .gray,
      );
    }
    return;
  }
  yield PBadge(
    text: progress == -1
        ? completed
        : '${DurationUtils.formatDuration(progress)}/${DurationUtils.formatDuration(duration)}',
    right: 6,
    bottom: compact ? 6 : 8,
    type: .gray,
  );
  if (compact || !started || (progress != -1 && length <= 0)) return;
  yield Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: VideoProgressIndicator(
      color: colors.primary,
      backgroundColor: colors.secondaryContainer,
      progress: progress == -1 ? 1 : (progress / length).clamp(0, 1),
    ),
  );
}
