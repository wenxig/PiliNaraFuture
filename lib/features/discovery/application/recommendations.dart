import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/domain/order.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef ReadRecommendations =
    Future<LoadingState<List<Recommendation>>> Function(
      RcmdSource source,
      int page,
      VideoRules rules,
      CancelToken token,
    );

/// One set of source cursors per account and filter snapshot. Losing one
/// source doesn't throw away another one's response or consume a failed page.
final class RecommendationPages {
  RecommendationPages({
    required List<RcmdSource> sources,
    required this.rules,
    required this.read,
  }) : sources = List.unmodifiable(sources);
  final List<RcmdSource> sources;
  final VideoRules rules;
  final ReadRecommendations read;
  final _cursors = <RcmdSource, int>{};
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  Future<LoadingState<List<Recommendation>>> _source(
    RcmdSource source,
    int index,
    CancelToken token,
  ) => observeLoad(
    switch (source) {
      RcmdSource.app => Operation.recommendationApp,
      RcmdSource.web => Operation.recommendationWeb,
      RcmdSource.desktop => Operation.recommendationDesktop,
    },
    () async {
      try {
        final result = await read(source, index, rules, token);
        return token.isCancelled ? _cancelled : result;
      } on Failure catch (e) {
        return e;
      } catch (_) {
        return token.isCancelled
            ? _cancelled
            : const Failure(null, kind: FailureKind.unavailable);
      }
    },
  );

  Future<LoadingState<List<Recommendation>>> fetch(
    CancelToken token, {
    required bool restart,
  }) async {
    if (token.isCancelled) return _cancelled;
    final cursors = restart ? <RcmdSource, int>{} : Map.of(_cursors);
    final responses = await Future.wait([
      for (final source in sources)
        _source(source, cursors[source] ?? 0, token),
    ]);
    if (token.isCancelled) return _cancelled;
    final lists = <List<Recommendation>>[];
    Failure? last;
    for (final (i, result) in responses.indexed) {
      if (result case Success(:final response)) {
        final source = sources[i];
        cursors[source] = (cursors[source] ?? 0) + 1;
        lists.add(response);
      } else if (result case Failure failure) {
        last = failure;
      }
    }
    if (lists.isEmpty) {
      return last ?? const Failure(null, kind: FailureKind.unavailable);
    }
    _cursors
      ..clear()
      ..addAll(cursors);
    return Success(
      appPerformance.measureSync(.recommendationMerge, () => mixSources(lists)),
    );
  }
}

/// Consume a response in display-sized slices without repeatedly copying or
/// shifting the remaining tail. Reuse is bounded by the original fetch time.
final class RecommendationBuffer {
  final DateTime Function() _now;
  RecommendationBuffer({this._now = DateTime.now});
  static const maxAge = Duration(minutes: 30);
  List<Recommendation> _queued = const [];
  int _offset = 0;
  DateTime? _fetched;
  RecommendationOrder _visible = RecommendationOrder();

  bool get available {
    final fetched = _fetched;
    if (fetched == null) return false;
    final age = _now().difference(fetched);
    return !age.isNegative && age < maxAge;
  }

  void store(List<Recommendation> batch) {
    _offset = 0;
    _queued = batch;
    _fetched = batch.isEmpty ? null : _now();
  }

  ({List<Recommendation> items, int? marker, int fresh}) take(
    int limit, {
    required bool refresh,
    List<Recommendation>? retain,
  }) {
    if (refresh) _visible = RecommendationOrder();
    final items = <Recommendation>[];
    while (_offset < _queued.length && (limit <= 0 || items.length < limit)) {
      final row = _queued[_offset++];
      if (_visible.accept(row)) items.add(row);
    }
    if (_offset == _queued.length) store(const []);
    final fresh = items.length;
    int? marker;
    if (refresh && retain != null && retain.isNotEmpty) {
      for (final item in retain.length > 200 ? retain.take(50) : retain) {
        if (_visible.accept(item)) items.add(item);
      }
      if (fresh > 0 && items.length > fresh) marker = fresh;
    }
    return (items: items, marker: marker, fresh: fresh);
  }
}
