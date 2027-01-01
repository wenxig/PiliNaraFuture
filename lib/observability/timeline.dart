import 'package:pilinarafuture/observability/report.dart';

/// Index only a finished recording, on demand. IDs are local to the recording.
/// Append order is chronological. A parent always begins before its children,
/// so no tree walks or sorting are needed, even for long asynchronous chains.
final class OperationTimeline {
  OperationTimeline(List<SpanSample> samples, {Operation? operation}) {
    for (final sample in samples) {
      final parent = _indices[sample.parent];
      final root = parent?.root ?? sample.id;
      final depth = parent == null ? 0 : parent.depth + 1;
      _indices[sample.id] = (root: root, depth: depth);
      if (operation == null || operation == sample.operation) {
        _all.add(sample);
        (_byOutcome[sample.outcome] ??= []).add(sample);
      }
    }
    _samples = samples;
  }

  late final List<SpanSample> _samples;
  final _indices = <int, ({int root, int depth})>{};
  final _all = <SpanSample>[];
  final _byOutcome = <Outcome, List<SpanSample>>{};
  int count(Outcome? outcome) => _filter(outcome).length;
  SpanSample sample(Outcome? outcome, int index) => _filter(outcome)[index];
  List<SpanSample> _filter(Outcome? outcome) =>
      outcome == null ? _all : (_byOutcome[outcome] ?? const []);

  /// Include unfiltered siblings when inspecting an error or cancellation.
  /// A child can outlive the operation that scheduled it.
  TraceGroup group(int id) {
    final root = _indices[id]!.root;
    final items = <TraceItem>[];
    int? first;
    var last = 0;
    for (final sample in _samples) {
      final path = _indices[sample.id]!;
      if (path.root != root) continue;
      first ??= sample.startUs;
      final end = sample.startUs + sample.durationUs;
      if (end > last) last = end;
      items.add((sample: sample, depth: path.depth));
    }
    return TraceGroup._(List.unmodifiable(items), first!, last);
  }
}

typedef TraceItem = ({SpanSample sample, int depth});

final class TraceGroup {
  const TraceGroup._(this.items, this.startUs, this.endUs);
  final List<TraceItem> items;
  final int startUs, endUs;
  int get durationUs => endUs - startUs;

  ({double start, double length}) position(SpanSample sample) {
    final duration = durationUs;
    if (duration == 0) return (start: 0.0, length: 0.0);
    return (
      start: (sample.startUs - startUs) / duration,
      length: sample.durationUs / duration,
    );
  }
}
