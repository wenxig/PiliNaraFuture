import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// Only the progress meter listens to transport bytes. A detached form can
/// later reconnect to the app session without retaining its old controllers.
class UploadActivity extends StatelessWidget {
  const UploadActivity({
    super.key,
    required this.uploads,
    required this.job,
    this.copied = false,
  });

  final VideoUploads uploads;
  final UploadJob job;
  final bool copied;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final result = job.result.value;
      final phase = job.phase.value;
      final cancelling = job.cancelling.value;
      final title =
          result?.message ??
          (cancelling
              ? tr('upload.cancelling')
              : switch (phase) {
                  .preparing => tr('upload.preparing'),
                  .transferring => tr('upload.transferring'),
                  .assembling => tr('upload.assembling'),
                  .submitting => tr('upload.submitting'),
                });
      final bvid = result?.bvid;
      final canCopy = bvid != null && bvid.isNotEmpty;
      final colors = ColorScheme.of(context);
      return EntryFade(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    job.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextTheme.of(context).titleSmall,
                  ),
                ),
                if (canCopy)
                  IconButton(
                    tooltip: tr('upload.copy'),
                    onPressed: () => copyVideoLink(bvid),
                    icon: const Icon(Icons.link),
                  ),
                if (result != null)
                  IconButton(
                    tooltip: tr('upload.dismiss'),
                    onPressed: () => uploads.dismiss(job),
                    icon: const Icon(Icons.close),
                  )
                else if (phase != UploadPhase.submitting)
                  IconButton(
                    tooltip: tr('upload.cancel'),
                    onPressed: cancelling ? null : job.cancel,
                    icon: const Icon(Icons.cancel_outlined),
                  ),
              ],
            ),
            if (result == null || result.ok)
              SignalBuilder(
                builder: (_) {
                  final value = job.progress.value;
                  return TweenAnimationBuilder<double>(
                    duration: AppMotion.duration(context, AppMotion.press),
                    tween: Tween(end: value),
                    curve: AppMotion.out,
                    builder: (_, progress, _) => LinearProgressIndicator(
                      value: progress,
                      semanticsLabel: title,
                    ),
                  );
                },
              ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result != null) ...[
                  Icon(
                    switch (result.status) {
                      .accepted => Icons.check_circle_outline,
                      .cancelled => Icons.cancel_outlined,
                      .failed => Icons.error_outline,
                      .uncertain => Icons.info_outline,
                    },
                    color: result.status == UploadStatus.failed
                        ? colors.error
                        : colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.press),
                      layoutBuilder: (active, outgoing) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...outgoing, ?active],
                      ),
                      child: Text(title, key: ValueKey(title)),
                    ),
                  ),
                ),
                if (result == null || result.ok)
                  SignalBuilder(
                    builder: (_) => Text(
                      '${(job.progress.value * 100).toStringAsFixed(1)}%',
                      style: TextTheme.of(context).bodySmall,
                    ),
                  ),
              ],
            ),
            if (canCopy)
              Text(
                copied ? tr('pages.upload.view.text_c8351504', [bvid]) : bvid,
                style: TextTheme.of(context).bodySmall,
              ),
            const SizedBox(height: 12),
          ],
        ),
      );
    },
  );
}

Future<bool> copyVideoLink(String bvid, {bool automatic = false}) async {
  try {
    await Utils.copyText(
      'https://www.bilibili.com/video/$bvid',
      needToast: false,
    );
    if (!automatic) SmartDialog.showToast(tr('upload.copied'));
    return true;
  } catch (_) {
    if (!automatic) SmartDialog.showToast(tr('upload.copyFailed'));
    return false;
  }
}
