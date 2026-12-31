import 'package:hive_ce/hive.dart' show Box;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

/// Only mounted covers subscribe and each observes its own entry. A reused
/// grid cell reads the new key immediately, including when it has no progress.
final class OfflineProgressBadge extends StatefulWidget {
  const OfflineProgressBadge({
    super.key,
    required this.store,
    required this.cid,
    required this.durationMs,
  });
  final Box<int> store;
  final int cid;
  final int durationMs;

  @override
  State<OfflineProgressBadge> createState() => _OfflineProgressBadgeState();
}

final class _OfflineProgressBadgeState extends State<OfflineProgressBadge> {
  late Stream<Object?> _changes = _watch();
  Stream<Object?> _watch() => widget.store.watch(key: widget.cid.toString());

  @override
  void didUpdateWidget(OfflineProgressBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cid != widget.cid ||
        !identical(oldWidget.store, widget.store)) {
      _changes = _watch();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Object?>(
    stream: _changes,
    builder: (context, _) {
      final duration = widget.durationMs;
      if (duration <= 0) return const SizedBox.shrink();
      final progress = widget.store.get(widget.cid.toString());
      final length = DurationUtils.formatDuration(duration ~/ 1000);
      if (progress == null || progress < 0) {
        return PBadge(text: length, right: 6, bottom: 7, type: .gray);
      }
      final colors = ColorScheme.of(context);
      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Column(
          crossAxisAlignment: .end,
          children: [
            Padding(
              padding: const .only(right: 6, bottom: 3),
              child: PBadge(
                isStack: false,
                text: progress >= duration - 400
                    ? tr('pages.download.detail.widgets.item.text_4715b1c2')
                    : '${DurationUtils.formatDuration(progress ~/ 1000)}/$length',
                type: .gray,
              ),
            ),
            VideoProgressIndicator(
              color: colors.primary,
              backgroundColor: colors.secondaryContainer,
              progress: (progress / duration).clamp(0, 1),
            ),
          ],
        ),
      );
    },
  );
}
