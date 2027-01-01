import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/user/danmaku_block.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';

typedef FilterEntry = ({int type, String filter});
typedef FilterWrites = ({int added, int removed});

/// Plan the entire change against a snapshot. Imports use wire values (in
/// particular the sender identifier), while the editor prepares them once.
final class DanmakuRuleChanges {
  DanmakuRuleChanges._(this.additions, this.removals);
  final List<FilterEntry> additions;
  final List<SimpleRule> removals;
  bool get isEmpty => additions.isEmpty && removals.isEmpty;

  static FilterEntry _entry(int type, String filter) {
    if (type < 0 || type > 2 || filter.trim().isEmpty) {
      throw const FormatException('rule');
    }
    if (type == 1) RuleFilter.compile(filter);
    return (type: type, filter: filter);
  }

  factory DanmakuRuleChanges.restore(
    Iterable<SimpleRule> current,
    List<Object?> input,
  ) {
    final unique = <FilterEntry>{};
    for (final row in input) {
      if (row case {'type': final int type, 'filter': final String filter}) {
        unique.add(_entry(type, filter));
      } else {
        throw const FormatException('rule');
      }
    }
    final add = {...unique};
    final remove = <SimpleRule>[];
    for (final old in current) {
      final key = (type: old.type, filter: old.filter);
      if (!unique.contains(key)) remove.add(old);
      add.remove(key);
    }
    return DanmakuRuleChanges._(
      List.unmodifiable(add),
      List.unmodifiable(remove),
    );
  }

  factory DanmakuRuleChanges.save(
    Iterable<SimpleRule> current,
    int type,
    String value, {
    SimpleRule? original,
  }) {
    final entry = _entry(type, value);
    if (original != null &&
        (original.type != type || !current.contains(original))) {
      throw const FormatException('rule');
    }
    final duplicate = current.any((e) => e.type == type && e.filter == value);
    return DanmakuRuleChanges._(
      duplicate ? const [] : [entry],
      original == null || original.filter == value ? const [] : [original],
    );
  }
  factory DanmakuRuleChanges.remove(SimpleRule item) =>
      DanmakuRuleChanges._(const [], [item]);

  /// There is no atomic replace endpoint. Add first, stop at the first failure
  /// and publish only confirmed changes. A retry can diff the remaining work.
  Future<LoadingState<FilterWrites>> apply({
    required bool Function() current,
    required Future<LoadingState<SimpleRule>> Function(FilterEntry) add,
    required Future<LoadingState<void>> Function(int) remove,
    required void Function(SimpleRule) added,
    required void Function(SimpleRule) removed,
  }) async {
    const stale = Failure(null, kind: FailureKind.cancelled);
    var count = 0;
    final retained = <int>{};
    for (final entry in additions) {
      if (!current()) return stale;
      final result = await add(entry);
      if (!current()) return stale;
      if (result case Failure()) return result;
      if (result case Success(:final response)
          when response.type == entry.type) {
        retained.add(response.id);
        added(response);
        count++;
      } else {
        return const Failure(null, kind: FailureKind.malformed);
      }
    }
    var deleted = 0;
    for (final rule in removals) {
      if (!current()) return stale;
      if (retained.contains(rule.id)) continue;
      final result = await remove(rule.id);
      if (!current()) return stale;
      if (result case Failure()) return result;
      if (!result.isSuccess) {
        return const Failure(null, kind: FailureKind.malformed);
      }
      removed(rule);
      deleted++;
    }
    return Success((added: count, removed: deleted));
  }
}
