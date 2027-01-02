import 'package:pilinarafuture/features/replies/domain/rules.dart';

typedef ReplyIdentity = (String, String);

final class FilteredReply {
  const FilteredReply(this.sample, this.decision, {this.intro});

  factory FilteredReply.byRule(
    ReplySample sample,
    ReplyRule rule,
    String? intro,
  ) => FilteredReply(sample, {
    'origin': 'rule',
    'filtered': true,
    'reason': rule.reason,
  }, intro: intro);

  final ReplySample sample;
  final Json decision;
  final String? intro;

  bool get automatic => decision['origin'] == 'ai';
  bool matches(int? replyType, String? rootId) =>
      (replyType == null ||
          sample.replyType == null ||
          sample.replyType == 0 ||
          sample.replyType == replyType) &&
      (rootId == null || sample.rootId == rootId || sample.id == rootId);
}

/// Keep the same global retention limit across subjects. Counts don't build
/// a reversed copy of the global history, and a sheet reads just its subject.
final class HiddenReplies {
  HiddenReplies({this.limit = 1000}) : assert(limit > 0);
  final int limit;
  final _recent = <ReplyIdentity, FilteredReply>{};
  final _subjects = <String, Map<String, FilteredReply>>{};

  FilteredReply? operator [](ReplyIdentity key) => _recent[key];

  int count(String oid, {int? replyType, String? rootId}) {
    final subject = _subjects[oid];
    if (subject == null) return 0;
    if (replyType == null && rootId == null) return subject.length;
    var total = 0;
    for (final item in subject.values) {
      if (item.matches(replyType, rootId)) total++;
    }
    return total;
  }

  List<FilteredReply> rows(String oid, {int? replyType, String? rootId}) {
    final subject = _subjects[oid];
    if (subject == null) return const [];
    final result = [
      for (final item in subject.values)
        if (item.matches(replyType, rootId)) item,
    ];
    for (var i = 0, j = result.length - 1; i < j; i++, j--) {
      final head = result[i];
      result[i] = result[j];
      result[j] = head;
    }
    return result;
  }

  bool remember(FilteredReply entry) {
    final sample = entry.sample;
    final key = (sample.oid, sample.id);
    final old = _recent[key];
    if (old != null &&
        old.automatic == entry.automatic &&
        old.decision['reason'] == entry.decision['reason'] &&
        old.intro == entry.intro &&
        old.sample == sample) {
      return false;
    }
    if (old != null) remove(key);
    if (_recent.length >= limit) remove(_recent.keys.first);
    _recent[key] = entry;
    (_subjects[key.$1] ??= {})[key.$2] = entry;
    return true;
  }

  bool remove(ReplyIdentity key) {
    if (_recent.remove(key) == null) return false;
    final subject = _subjects[key.$1]!..remove(key.$2);
    if (subject.isEmpty) _subjects.remove(key.$1);
    return true;
  }

  /// AI snapshots go stale after a policy or model change. When local
  /// rules changed too, preserve the original order of all surviving rows.
  bool invalidate({ReplyRules? rules}) {
    if (_recent.isEmpty) return false;
    var changed = false;
    for (final key in _recent.keys.toList(growable: false)) {
      final row = _recent[key]!;
      if (rules != null) {
        final rule = rules.match(row.sample, intro: row.intro);
        if (rule != null && rule.filtered) {
          if (row.automatic || row.decision['reason'] != rule.reason) {
            final revised = FilteredReply.byRule(row.sample, rule, row.intro);
            _recent[key] = revised;
            _subjects[key.$1]![key.$2] = revised;
            changed = true;
          }
          continue;
        }
      } else if (!row.automatic) {
        continue;
      }
      remove(key);
      changed = true;
    }
    return changed;
  }

  bool clear() {
    if (_recent.isEmpty) return false;
    _recent.clear();
    _subjects.clear();
    return true;
  }
}
