import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/observability/timeline.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_summary.dart';

Future<void> showOperationTimeline(
  BuildContext context,
  PerformanceReport report, {
  Operation? operation,
}) => showAppSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .88,
    child: _Timeline(report: report, operation: operation),
  ),
);

class _Timeline extends StatefulWidget {
  const _Timeline({required this.report, required this.operation});
  final PerformanceReport report;
  final Operation? operation;
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  late final _index = OperationTimeline(
    widget.report.spans,
    operation: widget.operation,
  );
  Outcome? _outcome;

  void _showGroup(SpanSample selected) {
    final group = _index.group(selected.id);
    showAppDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
          child: Column(
            children: [
              _Header(tr('performance.trace')),
              Expanded(
                child: ListView.builder(
                  itemCount: group.items.length + 1,
                  padding: const EdgeInsets.only(bottom: 16),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text(
                          tr('performance.traceHelp', [
                            group.items.length,
                            milliseconds(group.durationUs),
                          ]),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      );
                    }
                    final (:sample, :depth) = group.items[index - 1];
                    final current = sample.id == selected.id;
                    return Semantics(
                      selected: current,
                      child: ColoredBox(
                        color: current
                            ? ColorScheme.of(context).secondaryContainer
                            : Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: .stretch,
                            children: [
                              _Operation(sample, depth: depth),
                              const SizedBox(height: 8),
                              _DurationBar(group: group, sample: sample),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = _outcome;
    final operation = widget.operation;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          _Header(
            operation == null
                ? tr('performance.timeline')
                : tr('performance.op.${operation.name}'),
          ),
          SingleChildScrollView(
            padding: const .symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final choice in <Outcome?>[null, ...Outcome.values])
                  if (choice == null || _index.count(choice) > 0)
                    ChoiceChip(
                      label: Text(
                        '${_outcomeLabel(choice)} · ${_index.count(choice)}',
                      ),
                      selected: choice == filter,
                      onSelected: (_) => setState(() => _outcome = choice),
                    ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: EntryFade(
              key: ValueKey(filter),
              child: ListView.builder(
                key: PageStorageKey(('timeline', filter)),
                itemCount: _index.count(filter),
                itemBuilder: (context, index) {
                  final sample = _index.sample(filter, index);
                  return ListTile(
                    key: ValueKey(sample.id),
                    title: _Operation(sample),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showGroup(sample),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        CloseButton(onPressed: () => dismissRoute(context)),
      ],
    ),
  );
}

String _outcomeLabel(Outcome? value) => value == null
    ? tr('performance.all')
    : tr('performance.outcome.${value.name}');

Color _accent(ColorScheme palette, Outcome outcome) => switch (outcome) {
  Outcome.success => palette.primary,
  Outcome.failed => palette.error,
  Outcome.cancelled => palette.secondary,
  Outcome.incomplete => palette.tertiary,
};

class _Operation extends StatelessWidget {
  const _Operation(this.sample, {this.depth});
  final SpanSample sample;
  final int? depth;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final parent = sample.parent;
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (depth != null && parent != null)
          Text(
            tr('performance.traceParent', [parent, depth]),
            style: text.labelSmall,
          ),
        Text(
          '#${sample.id}  ${tr('performance.op.${sample.operation.name}')}',
          style: text.titleSmall,
        ),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              tr('performance.scene.${sample.scene.name}'),
              style: text.bodySmall,
            ),
            Text(
              tr('performance.traceStart', [milliseconds(sample.startUs)]),
              style: text.bodySmall,
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              milliseconds(sample.durationUs),
              style: text.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              _outcomeLabel(sample.outcome),
              style: text.labelMedium?.copyWith(
                color: _accent(ColorScheme.of(context), sample.outcome),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DurationBar extends StatelessWidget {
  const _DurationBar({required this.group, required this.sample});
  final TraceGroup group;
  final SpanSample sample;

  @override
  Widget build(BuildContext context) {
    final palette = ColorScheme.of(context);
    final (:start, :length) = group.position(sample);
    return LayoutBuilder(
      builder: (context, box) {
        final full = box.maxWidth;
        final width = (full * length)
            .clamp(2.0, double.infinity)
            .clamp(0.0, full);
        final x = (full * start).clamp(0.0, full - width);
        return SizedBox(
          height: 6,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: palette.surfaceContainerHighest,
                  ),
                ),
              ),
              PositionedDirectional(
                start: x,
                width: width,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: _accent(palette, sample.outcome),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
