import 'package:pilinarafuture/observability/report.dart';
export 'package:pilinarafuture/observability/report.dart' show ResourceKind;

/// Isolate-local totals have constant space. An inactive monitor holds no
/// listeners, samples, timers or references to the resources being counted.
/// Snapshot differences are independent for concurrent recording windows.
final class ResourceWindow {
  ResourceWindow() : _baseline = [for (final entry in _totals) entry.snapshot];

  static final _totals = [for (final _ in ResourceKind.values) _Count()];
  final List<({int opened, int released})> _baseline;

  static void opened(ResourceKind kind) {
    _totals[kind.index].opened++;
  }

  static void released(ResourceKind kind) {
    final count = _totals[kind.index];
    assert(count.opened > count.released);
    count.released++;
  }

  Map<ResourceKind, ResourceActivity> delta() {
    final changes = <ResourceKind, ResourceActivity>{};
    for (final kind in ResourceKind.values) {
      final start = _baseline[kind.index];
      final total = _totals[kind.index];
      final item = ResourceActivity(
        initial: start.opened - start.released,
        opened: total.opened - start.opened,
        released: total.released - start.released,
      );
      if (!item.empty) changes[kind] = item;
    }
    return changes;
  }
}

final class _Count {
  int opened = 0, released = 0;
  ({int opened, int released}) get snapshot =>
      (opened: opened, released: released);
}
