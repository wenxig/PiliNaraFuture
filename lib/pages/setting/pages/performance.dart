import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/export.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/report_job.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_summary.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_timeline.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';

enum PerformanceFormat { json, txt }

Future<void> _export(PerformanceReport report, PerformanceFormat format) async {
  final bytes = switch (format) {
    PerformanceFormat.json => await runReportJob(report, encodeReport),
    PerformanceFormat.txt => utf8.encode(report.readable),
  };
  await StorageUtils.saveBytes2File(
    name: 'PiliNara-performance.${format.name}',
    bytes: bytes,
    mimeType: format == PerformanceFormat.json
        ? 'application/json'
        : 'text/plain;charset=utf-8',
  );
}

class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key, this.monitor, this.save = _export});

  final PerformanceMonitor? monitor;
  final Future<void> Function(PerformanceReport, PerformanceFormat) save;

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage> {
  PerformanceMonitor get monitor => widget.monitor ?? appPerformance;

  bool _saving = false;

  Future<void> _save(PerformanceReport report, PerformanceFormat format) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.save(report, format);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('performance.exportFailed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: monitor,
    builder: (context, _) {
      final report = monitor.report;
      final active = monitor.recording;
      final finishing = monitor.finishing;
      final theme = Theme.of(context);
      final motion = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppMotion.feedback;
      return Scaffold(
        appBar: AppBar(
          title: Text(tr('settings.open.performance')),
          actions: [
            if (report != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: tr('performance.clear'),
                onPressed: _saving ? null : monitor.clear,
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Card.filled(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: AnimatedSwitcher(
                              duration: motion,
                              child: Text(
                                finishing
                                    ? tr('performance.finishing')
                                    : active
                                    ? tr('performance.active')
                                    : report == null
                                    ? tr('performance.idle')
                                    : tr('performance.ready', [
                                        (report.durationUs / 1000000)
                                            .toStringAsFixed(1),
                                      ]),
                                key: ValueKey((
                                  active,
                                  finishing,
                                  report != null,
                                )),
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            active || finishing
                                ? tr('performance.recordingHelp', [
                                    monitor.limit.inMinutes,
                                  ])
                                : tr('performance.privacy', [
                                    monitor.limit.inMinutes,
                                  ]),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (report != null)
                                FilledButton.icon(
                                  onPressed: _saving
                                      ? null
                                      : () => _save(
                                          report,
                                          PerformanceFormat.json,
                                        ),
                                  icon: const Icon(Icons.save_alt),
                                  label: Text(
                                    tr(
                                      _saving
                                          ? 'performance.saving'
                                          : 'performance.export',
                                    ),
                                  ),
                                ),
                              if (report != null)
                                FilledButton.tonalIcon(
                                  onPressed: _saving
                                      ? null
                                      : () => _save(
                                          report,
                                          PerformanceFormat.txt,
                                        ),
                                  icon: const Icon(Icons.notes_rounded),
                                  label: Text(tr('performance.exportText')),
                                ),
                              if (report != null)
                                OutlinedButton.icon(
                                  onPressed: _saving ? null : monitor.start,
                                  icon: const Icon(Icons.replay),
                                  label: Text(tr('performance.replace')),
                                )
                              else
                                FilledButton.icon(
                                  onPressed: finishing
                                      ? null
                                      : active
                                      ? monitor.stop
                                      : monitor.start,
                                  icon: Icon(
                                    active || finishing
                                        ? Icons.stop_rounded
                                        : Icons.fiber_manual_record,
                                  ),
                                  label: Text(
                                    tr(
                                      active || finishing
                                          ? 'performance.stop'
                                          : 'performance.start',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (report != null) ..._details(context, report),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Iterable<Widget> _details(
    BuildContext context,
    PerformanceReport report,
  ) sync* {
    final theme = Theme.of(context);
    Widget title(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 22, 8, 8),
      child: Text(tr(key), style: theme.textTheme.titleMedium),
    );
    final summary = report.summarize();
    final frames = summary.frames;
    yield title('performance.frames');
    if (frames.count == 0) {
      yield Text(tr('performance.noFrames'));
    } else {
      yield _Frames(frames);
      yield Text(
        tr('performance.budgetHelp'),
        style: theme.textTheme.bodySmall,
      );
    }
    if (report.lossNote case final note?) {
      yield Text(note, style: theme.textTheme.bodySmall);
    }
    Widget details(String key, Iterable<String> lines) => MorphExpansionTile(
      title: Text(tr(key)),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(line),
            ),
          ),
      ],
    );
    if (summary.slowFrames.isNotEmpty) {
      yield details('performance.slowFrames', report.frameLines);
    }
    if (report.resources.isNotEmpty) {
      yield details('performance.resources', report.resourceLines);
    }
    if (report.activity.isNotEmpty) {
      yield details('performance.activity', report.activityLines);
    }
    if (report.caches.isNotEmpty) {
      yield details('performance.caches', report.cacheLines);
    }
    if (summary.scenes.isNotEmpty) {
      yield title('performance.scenes');
      final scenes = summary.scenes.entries.toList()
        ..sort((a, b) => b.value.overBudget.compareTo(a.value.overBudget));
      for (final entry in scenes) {
        yield MorphExpansionTile(
          key: ValueKey(entry.key),
          title: Text(tr('performance.scene.${entry.key.name}')),
          trailing: Text(entry.value.ratio),
          childrenPadding: const EdgeInsets.symmetric(horizontal: 12),
          children: [_Frames(entry.value)],
        );
      }
    }
    if (summary.operations.isEmpty) return;
    yield ListTile(
      leading: const Icon(Icons.timeline),
      title: Text(tr('performance.timeline')),
      subtitle: Text(tr('performance.timelineCount', [report.spans.length])),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showOperationTimeline(context, report),
    );
    yield title('performance.operations');
    yield Text(
      tr('performance.operationHelp'),
      style: theme.textTheme.bodySmall,
    );
    if (summary.slowOperations.isNotEmpty) {
      yield details('performance.slowOperations', report.operationLines);
    }
    final operations = summary.operations.entries.toList()
      ..sort(
        (a, b) => (b.value.duration.percentile(95) ?? -1).compareTo(
          a.value.duration.percentile(95) ?? -1,
        ),
      );
    for (final entry in operations) {
      final stats = entry.value;
      yield MorphExpansionTile(
        key: ValueKey(entry.key),
        title: Text(tr('performance.op.${entry.key.name}')),
        trailing: Text(milliseconds(stats.duration.percentile(95))),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          _DistributionLine(tr('performance.success'), stats.duration),
          Text(stats.counts),
          TextButton.icon(
            onPressed: () =>
                showOperationTimeline(context, report, operation: entry.key),
            icon: const Icon(Icons.timeline),
            label: Text(tr('performance.timeline')),
          ),
        ],
      );
    }
  }
}

class _Frames extends StatelessWidget {
  const _Frames(this.stats);
  final FrameStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(stats.description),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: stats.overBudget / stats.count),
        if (stats.overBudget > 0) ...[
          const SizedBox(height: 8),
          Text(stats.breakdown, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 8),
        Text(stats.reference, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        for (final (label, data) in stats.stages)
          _DistributionLine(label, data),
      ],
    );
  }
}

class _DistributionLine extends StatelessWidget {
  const _DistributionLine(this.label, this.data);
  final String label;
  final Distribution data;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        for (final p in [50, 95, 99])
          Text('P$p ${milliseconds(data.percentile(p))}'),
      ],
    ),
  );
}
