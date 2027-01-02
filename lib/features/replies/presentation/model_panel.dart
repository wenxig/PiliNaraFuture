import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

String modelTitle(ReviewStage stage) => switch (stage) {
  ReviewStage.text => tr('reply.model.text'),
  ReviewStage.image => tr('reply.model.image'),
};

String modelSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KiB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MiB';
}

/// Rounded sizes can hide a small remaining transfer.
/// A complete file can also be paused while it is awaiting verification.
String pausedModelStatus(ModelPackage package, int received) {
  final remaining = package.bytes - received;
  if (remaining == 0) {
    return tr('reply.model.awaitingVerification', [package.label]);
  }
  final saved = modelSize(received);
  final total = modelSize(package.bytes);
  if (saved == total) {
    return tr('reply.model.remaining', [package.label, modelSize(remaining)]);
  }
  return tr('reply.model.paused', [package.label, saved, total]);
}

String _retryMessage(DateTime until) =>
    tr('reply.model.limited', [DateFormatUtils.longFormatDs.format(until)]);

String _error(ModelIssue issue) => switch (issue) {
  ModelIssue.checksum => tr('reply.model.checksum'),
  ModelIssue.network => tr('reply.model.network'),
  ModelIssue.storage => tr('reply.model.storage'),
  ModelIssue.incompatible => tr('reply.model.incompatible'),
};

String _status(Installation progress) => switch (progress.job) {
  ModelJob.download => tr('reply.model.downloading', [progress.percent]),
  ModelJob.verify => tr('reply.model.verifying'),
  ModelJob.test => tr('reply.model.testing'),
  ModelJob.activate => tr('reply.model.installing'),
  ModelJob.pausing => tr('reply.model.pausing'),
  ModelJob.cancelling => tr('reply.model.cancelling'),
  ModelJob.remove => tr('reply.model.removing'),
  ModelJob.checking => tr('reply.model.checking'),
};

class ReviewModelPanel extends StatefulWidget {
  const ReviewModelPanel({super.key, required this.library});
  final ModelLibrary library;

  @override
  State<ReviewModelPanel> createState() => _ReviewModelPanelState();
}

class _ReviewModelPanelState extends State<ReviewModelPanel> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.library.open());
  }

  @override
  void didUpdateWidget(ReviewModelPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.library != oldWidget.library) unawaited(widget.library.open());
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.library;
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final checking = library.busy && library.progress?.stage == null;
        final issue = library.catalogIssue;
        final retry = library.retryAt(null);
        final message = switch (library) {
          ModelLibrary(supported: false) => tr('reply.model.unsupported'),
          ModelLibrary(ready: false) => tr('reply.model.verifying'),
          _ when checking => _status(library.progress!),
          _ when retry != null => _retryMessage(retry),
          _ when issue != null => _error(issue),
          _ when ReviewStage.values.any(library.updateAvailable) => tr(
            'reply.model.available',
          ),
          _ when library.checked => tr('reply.model.current'),
          _ => tr('reply.model.about'),
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionSize(
              alignment: AlignmentDirectional.topStart,
              child: ListTile(
                title: Text(tr('reply.model.title')),
                subtitle: Text(
                  message,
                  style: issue == null && retry == null
                      ? null
                      : TextStyle(color: ColorScheme.of(context).error),
                ),
                trailing: !library.supported
                    ? null
                    : checking
                    ? _Cancel(library)
                    : IconButton(
                        tooltip: tr('reply.model.check'),
                        icon: const Icon(Icons.refresh),
                        onPressed:
                            library.busy || !library.ready || retry != null
                            ? null
                            : library.refresh,
                      ),
              ),
            ),
            if (library.ready && library.supported)
              for (final stage in ReviewStage.values)
                _ModelRow(library: library, stage: stage),
          ],
        );
      },
    );
  }
}

class _Cancel extends StatelessWidget {
  const _Cancel(this.library);
  final ModelLibrary library;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('reply.model.cancel'),
    icon: const Icon(Icons.close),
    onPressed: library.canCancel ? library.cancel : null,
  );
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({required this.library, required this.stage});
  final ModelLibrary library;
  final ReviewStage stage;

  Future<void> _remove(BuildContext context, ModelPackage? old) async {
    final pending = library.paused(stage);
    final discard = pending != null;
    final bytes = old?.bytes;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          tr(discard ? 'reply.model.clearAsk' : 'reply.model.confirm', [
            modelTitle(stage),
          ]),
        ),
        content: Text(
          discard || bytes == null
              ? tr('reply.model.discard')
              : tr('reply.model.consequence', [modelSize(bytes)]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('reply.model.later')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              tr(discard ? 'reply.model.clear' : 'reply.model.remove'),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true &&
        context.mounted &&
        library.installed(stage)?.package == old &&
        library.paused(stage) == pending) {
      if (discard) {
        await library.discard(stage);
      } else {
        await library.remove(stage);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = library.installed(stage)?.package;
    final pending = library.paused(stage);
    final next = library.latest(stage);
    final remaining = modelSize(library.downloadSize(stage));
    final issue = library.issue(stage);
    final retry = library.retryAt(stage);
    final canInstall =
        current == null || library.updateAvailable(stage) || pending != null;
    final progress = library.progress?.stage == stage ? library.progress : null;
    final label = modelTitle(stage);
    final active = progress != null;
    final canRemove = current != null || issue == ModelIssue.checksum;
    final color = ColorScheme.of(context);
    return MotionSize(
      alignment: AlignmentDirectional.topStart,
      child: ListTile(
        title: Text(label),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (stage == ReviewStage.text) TierPicker(library),
            if (current != null)
              Text(
                tr('reply.model.local', [
                  current.label,
                  modelSize(current.bytes),
                ]),
              )
            else if (library.queued(stage))
              Text(tr('reply.model.queued', [next.label, remaining]))
            else if (!active && pending == null)
              Text(tr('reply.model.absent', [next.label, remaining])),
            if (!active && pending != null)
              Text(pausedModelStatus(pending.package, pending.received)),
            if (current != null && canInstall && !active && pending == null)
              Text(
                tr('reply.model.next', [next.label, remaining]),
                style: TextStyle(color: color.primary),
              ),
            if (progress != null) ...[
              Text(_status(progress)),
              if (progress.job == ModelJob.download)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: progress.percent / 100),
                    duration: AppMotion.duration(context, AppMotion.instant),
                    curve: AppMotion.out,
                    builder: (_, value, _) => LinearProgressIndicator(
                      value: value,
                      semanticsLabel: label,
                      semanticsValue: '${progress.percent}%',
                    ),
                  ),
                ),
            ],
            if (canInstall && retry != null)
              Text(_retryMessage(retry), style: TextStyle(color: color.error))
            else if (issue != null)
              Text(
                [
                  _error(issue),
                  if (current != null) tr('reply.model.kept'),
                ].join(' '),
                style: TextStyle(color: color.error),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active) ...[
              if (library.canPause)
                IconButton(
                  tooltip: tr('reply.model.pause', [label]),
                  onPressed: library.pause,
                  icon: const Icon(Icons.pause_outlined),
                ),
              _Cancel(library),
            ] else ...[
              if (canRemove || pending != null)
                IconButton(
                  tooltip: tr(
                    pending == null
                        ? 'reply.model.uninstall'
                        : 'reply.model.clearHint',
                    [label],
                  ),
                  onPressed: library.busy
                      ? null
                      : () => _remove(context, current),
                  icon: const Icon(Icons.delete_outline),
                ),
              if (canInstall)
                IconButton.filledTonal(
                  tooltip: tr(
                    pending != null
                        ? 'reply.model.resume'
                        : current != null
                        ? 'reply.model.update'
                        : 'reply.model.download',
                    [label],
                  ),
                  onPressed: library.busy || retry != null
                      ? null
                      : () => library.install(stage),
                  icon: Icon(
                    pending != null
                        ? Icons.play_arrow_outlined
                        : current != null
                        ? Icons.system_update_alt
                        : Icons.download_outlined,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class TierPicker extends StatelessWidget {
  const TierPicker(this.library, {super.key});
  final ModelLibrary library;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DropdownButton<ModelAsset>(
        isExpanded: true,
        value: library.tier,
        items: [
          for (final asset in ModelAsset.values)
            if (asset.stage == ReviewStage.text)
              DropdownMenuItem(
                value: asset,
                child: Text(
                  '${asset.tier} · ${modelSize(library.bundle(asset).bytes)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ],
        onChanged: library.busy || library.paused(.text) != null
            ? null
            : (asset) {
                if (asset != null) library.selectTier(asset);
              },
      ),
      Text(
        tr(switch (library.tier) {
          ModelAsset.neuralHigh ||
          ModelAsset.neuralMedium => 'reply.model.large',
          ModelAsset.linearLow ||
          ModelAsset.linearMedium ||
          ModelAsset.linearHigh => 'reply.model.linear',
          _ => 'reply.model.neural',
        }),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}
