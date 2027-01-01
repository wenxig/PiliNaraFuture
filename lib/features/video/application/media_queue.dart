import 'dart:math';

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/domain/episode_path.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef MediaPage = ({
  Object? anchor,
  int? type,
  int? number,
  bool earlier,
  bool descending,
  bool withCurrent,
});
typedef MediaRows = List<MediaListItemModel>;
typedef ReadMediaPage = Future<LoadingState<MediaRows>> Function(MediaPage);
typedef MediaWindow = ({
  MediaRows items,
  ListOrder order,
  bool hasNext,
  bool hasPrevious,
});
typedef _Key = (Object, int?, int?);

_Key _key(MediaListItemModel item) =>
    (item.aid ?? item.bvid ?? item, item.type, item.cid);

/// Cursor reads start at the actual edge. Numbered shuffle reads advance
/// only on success. A stale ordering operation cannot replace items or
/// start a different episode after a newer action.
final class MediaQueue {
  MediaQueue({
    required this.read,
    required this.current,
    required this.failed,
    required this.account,
    required ListOrder initial,
    this.count,
    this.continueAt,
    this.withCurrent = false,
    Random? random,
  }) : _order = initial,
       _random = random ?? Random();
  static const pageSize = 20;
  final Object? continueAt;
  final bool withCurrent;
  final int? count;
  final String Function() current;
  final Object Function() account;
  final ReadMediaPage read;
  final void Function(Failure error) failed;
  final Random _random;
  final _reload = RequestSlot();
  final _before = RequestSlot();
  final _after = RequestSlot();
  final _deleting = InFlight<(Object, _Key), void>();
  final _deleted = <_Key>{};
  ListOrder _order;
  ListOrder? _pending;
  List<int> _pages = const [];
  int _page = 0;
  bool _end = false;
  bool _start = false;
  bool _closed = false;
  int _revision = 0;
  bool _anchored = true;
  MediaRows _items = const [];
  late final _window = signal(_snapshot());
  ReadonlySignal<MediaWindow> get window => _window;
  bool get _known => (count ?? 0) > 0;
  bool get _full => _known && _items.length + _deleted.length >= count!;
  bool get _hasNext =>
      !_end &&
      !_full &&
      (!_order.isShuffle || !_known || _page < _pages.length);
  bool get _hasPrevious =>
      _anchored &&
      withCurrent &&
      !_start &&
      !_full &&
      _items.isNotEmpty &&
      !_order.isShuffle;
  MediaWindow _snapshot() => (
    items: _items,
    order: _pending ?? _order,
    hasNext: _hasNext,
    hasPrevious: _hasPrevious,
  );

  void _publish() => _window.value = _snapshot();

  Future<void> next() => _load(earlier: false);
  Future<void> previous() => _load(earlier: true);

  /// Join a prefetch, then re-evaluate against the published window.
  /// Only committed page advances can lead to another read. A failed
  /// request, stalled cursor or superseded selection must never spin.
  Future<EpisodeMove> atEdge({
    required bool forward,
    required bool Function() active,
    required EpisodeMove Function() select,
  }) async {
    final revision = _revision;
    final session = account();
    bool valid() =>
        !_closed &&
        revision == _revision &&
        identical(session, account()) &&
        active();
    while (valid() && !_reload.busy) {
      final page = _page;
      final edge = forward ? _items.lastOrNull : _items.firstOrNull;
      await _load(earlier: !forward);
      if (!valid()) break;
      final move = select();
      if (move != EpisodeEdge.readPage) return move;
      if (page == _page &&
          identical(edge, forward ? _items.lastOrNull : _items.firstOrNull)) {
        break;
      }
    }
    return EpisodeEdge.stop;
  }

  Future<void> _load({required bool earlier}) {
    if (_closed || _reload.busy || !(earlier ? _hasPrevious : _hasNext)) {
      return Future.value();
    }
    final owner = account();
    return (earlier ? _before : _after).run((attempt) async {
      final numbered = _order.isShuffle;
      final edge = numbered || _items.isEmpty
          ? null
          : (earlier ? _items.first : _items.last);
      final resume = _items.isEmpty && _anchored && withCurrent;
      final response = await read((
        anchor: resume ? continueAt : edge?.aid,
        type: edge?.type,
        number: numbered ? (_known ? _pages[_page] : _page + 1) : null,
        earlier: earlier,
        descending: _order.isDesc,
        withCurrent: resume,
      ));
      if (!attempt.current || !identical(owner, account())) return;
      if (response case Failure error) {
        failed(error);
        return;
      }
      final page = response.dataOrNull;
      if (page == null) return;
      final occupied = {..._deleted, for (final row in _items) _key(row)};
      final fresh = page
          .where((item) => !occupied.contains(_key(item)))
          .toList();
      if (numbered) {
        _page++;
        // Shuffle numbers can refer to an empty/deleted page; keep
        // known later pages reachable. A stalled cursor cannot advance.
        if (!_known && (fresh.isEmpty || page.length < pageSize)) _end = true;
      } else if (fresh.isEmpty) {
        if (earlier) {
          _start = true;
        } else {
          _end = true;
        }
      }
      if (fresh.isNotEmpty) {
        _items = List.unmodifiable(
          earlier
              ? [...fresh, ..._items]
              : numbered
              ? _mix(fresh)
              : [..._items, ...fresh],
        );
      }
      _publish();
    });
  }

  /// Uniformly interleave *all* new items after the current video. The
  /// already played prefix and relative order of the existing tail are stable.
  MediaRows _mix(MediaRows fresh) {
    final id = current();
    final first = _items.indexWhere((item) => item.bvid == id) + 1;
    final output = _items.take(first).toList();
    fresh.shuffle(_random);
    var pos = first;
    while (fresh.isNotEmpty && pos < _items.length) {
      if (_random.nextInt(fresh.length + _items.length - pos) < fresh.length) {
        output.add(fresh.removeLast());
      } else {
        output.add(_items[pos++]);
      }
    }
    return output
      ..addAll(_items.skip(pos))
      ..addAll(fresh);
  }

  List<int> _numbers() {
    if (!_known) return [1];
    final total = (count! + pageSize - 1) ~/ pageSize;
    final pages = List.generate(total, (i) => i + 1)..shuffle(_random);
    if (total > 1 && pages.first == total && count! % pageSize == 1) {
      final swap = 1 + _random.nextInt(total - 1);
      pages[0] = pages[swap];
      pages[swap] = total;
    }
    return pages;
  }

  Future<void> rotate({
    required bool Function() active,
    required void Function(MediaListItemModel) play,
  }) {
    if (_closed) return Future.value();
    final owner = account();
    _revision++;
    final order = (_pending ?? _order).next;
    final numbers = order.isShuffle ? _numbers() : <int>[];
    _before.invalidate();
    _after.invalidate();
    return _reload.run((attempt) async {
      _pending = order;
      _publish();
      try {
        final response = await read((
          anchor: null,
          type: null,
          number: numbers.firstOrNull,
          earlier: false,
          descending: order.isDesc,
          withCurrent: false,
        ));
        if (!attempt.current || !identical(owner, account()) || !active()) {
          return;
        }
        if (response case Failure error) {
          failed(error);
          return;
        }
        final accepted = response.dataOrNull
            ?.where((item) => !_deleted.contains(_key(item)))
            .toList();
        if (accepted == null || accepted.isEmpty) return;
        if (order.isShuffle) accepted.shuffle(_random);
        _items = List.unmodifiable(accepted);
        _pages = numbers;
        _page = order.isShuffle ? 1 : 0;
        _anchored = false;
        _end = order.isShuffle && !_known && accepted.length < pageSize;
        _order = order;
        _pending = null;
        _publish();
        final first = _items.where((item) => item.playable).firstOrNull;
        if (first != null && attempt.current && active()) play(first);
      } finally {
        if (attempt.current && _pending != null) {
          _pending = null;
          _publish();
        }
      }
    }, replace: true);
  }

  Future<void> remove(MediaListItemModel item, Future<bool> Function() send) {
    if (_closed ||
        _items.length <= 1 ||
        item.bvid == current() ||
        !_items.contains(item)) {
      return Future.value();
    }
    final owner = account();
    final id = _key(item);
    return _deleting.run((owner, id), () async {
      if (!await send() || _closed || !identical(owner, account())) return;
      _deleted.add(id);
      _items = List.unmodifiable(_items.where((row) => _key(row) != id));
      _publish();
    });
  }

  void close() {
    _closed = true;
    _before.close();
    _after.close();
    _reload.close();
    _deleting.clear();
  }
}
