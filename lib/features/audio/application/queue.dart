import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/state/signals.dart';

/// The row can move when earlier items are fetched. Never persist its index.
final class AudioTrack {
  AudioTrack({
    required this.oid,
    required Iterable<Int64> subId,
    required this.itemType,
    this.row,
  }) : subId = List.unmodifiable(subId);
  final Int64 oid;
  final List<Int64> subId;
  final int itemType;
  final DetailItem? row;
  Int64 get part => subId.firstOrNull ?? oid;

  static AudioTrack _from(DetailItem row, Int64? part) {
    final item = row.item;
    final id =
        part ??
        item.subId.firstOrNull ??
        row.parts.firstOrNull?.subId ??
        item.oid;
    final chosen = part == null
        ? null
        : row.parts.where((p) => p.subId == id).firstOrNull;
    return AudioTrack(
      oid: chosen != null && chosen.oid != Int64.ZERO ? chosen.oid : item.oid,
      subId: part == null && item.subId.isNotEmpty ? item.subId : [id],
      itemType: item.itemType,
      row: row,
    );
  }

  /// Refreshed protobuf objects have a new identity. Prefer the matching
  /// part when a playlist contains more than one row for the same video.
  int? locate(List<DetailItem> rows) {
    final token = row;
    if (token != null) {
      final exact = rows.indexWhere((e) => identical(e, token));
      if (exact >= 0) return exact;
    }
    final parent = token?.item.oid ?? oid;
    int? first;
    for (final (index, entry) in rows.indexed) {
      if (entry.item.oid != parent) continue;
      first ??= index;
      if (entry.item.subId.contains(part) ||
          entry.parts.any((p) => p.subId == part)) {
        return index;
      }
    }
    return first;
  }
}

typedef PlaylistQuery = ({AudioTrack? anchor, String? cursor, ListOrder order});
typedef ReadPlaylist = Future<LoadingState<PlaylistResp>> Function(
  PlaylistQuery request,
);

typedef PlaylistWindow = ({
  List<DetailItem> items,
  int? current,
  Int64 part,
  int? pending,
  bool hasPrevious,
  bool hasNext,
  ListOrder order,
});

/// Selection is transactional. The UI, OS controls and progress handoff
/// stay on the playing item until its successor has opened successfully.
final class AudioQueue {
  AudioQueue({
    required AudioTrack initial,
    required this.read,
    required this.present,
    required this.failed,
  }) : _current = initial;

  final ReadPlaylist read;
  final void Function(DetailItem) present;
  final void Function(Failure) failed;

  final _reload = RequestSlot();
  final _before = RequestSlot();
  final _after = RequestSlot();
  bool _closed = false;
  String? _prev;
  String? _next;
  final _seenBefore = <String>{};
  final _seenAfter = <String>{};
  ListOrder _order = ListOrder.ORDER_NORMAL;
  ListOrder? _changingTo;
  List<DetailItem> _items = const [];
  AudioTrack _current;
  AudioTrack? _pending;
  AudioTrack get current => _current;
  bool get changing => _pending != null;

  late final _window = signal(_snapshot());
  ReadonlySignal<PlaylistWindow> get window => _window;
  PlaylistWindow _snapshot() => (
    items: _items,
    current: _current.locate(_items),
    pending: _pending?.locate(_items),
    part: _current.part,
    hasPrevious: _prev != null,
    hasNext: _next != null,
    order: _changingTo ?? _order,
  );
  void _publish({bool updateTrack = false}) {
    final view = _snapshot();
    _window.value = view;
    final index = view.current;
    if (updateTrack && index != null) present(_items[index]);
  }

  Future<void> reload([ListOrder? order]) {
    if (_closed) return Future.value();
    final selected = order ?? _order;
    if (_changingTo == selected) return _reload.pending ?? Future.value();
    _before.invalidate();
    _after.invalidate();
    return _reload.run((attempt) async {
      _changingTo = selected;
      _publish();
      try {
        final result = await read((
          anchor: _current,
          cursor: null,
          order: selected,
        ));
        if (!attempt.current) return;
        if (result case Failure error) {
          failed(error);
          return;
        }
        final page = result.dataOrNull;
        if (page == null ||
            _current.locate(page.list) == null ||
            _pending != null && _pending!.locate(page.list) == null) {
          return;
        }
        _items = List.unmodifiable(page.list);
        _order = selected;
        _seenBefore.clear();
        _seenAfter.clear();
        _prev = _cursor(page, previous: true);
        _next = _cursor(page, previous: false);
        _changingTo = null;
        _publish(updateTrack: true);
      } finally {
        if (attempt.current && _changingTo != null) {
          _changingTo = null;
          _publish();
        }
      }
    }, replace: true);
  }

  String? _cursor(PlaylistResp response, {required bool previous}) {
    if (previous ? response.reachStart : response.reachEnd) return null;
    final page = response.paginationReply;
    final value = previous ? page.prev : page.next;
    final seen = previous ? _seenBefore : _seenAfter;
    return value.isEmpty || seen.contains(value) ? null : value;
  }

  Future<void> loadPrevious() => _extend(previous: true);
  Future<void> loadNext() => _extend(previous: false);
  Future<void> _extend({required bool previous}) {
    final cursor = previous ? _prev : _next;
    if (_closed || _reload.busy || cursor == null) return Future.value();
    return (previous ? _before : _after).run((attempt) async {
      final result = await read((anchor: null, cursor: cursor, order: _order));
      if (!attempt.current) return;
      if (result case Failure error) {
        failed(error);
        return;
      }
      final page = result.dataOrNull;
      if (page == null) return;
      (previous ? _seenBefore : _seenAfter).add(cursor);
      final next = _cursor(page, previous: previous);
      if (previous) {
        _prev = next;
      } else {
        _next = next;
      }
      if (page.list.isNotEmpty) {
        _items = List.unmodifiable(
          previous ? [...page.list, ..._items] : [..._items, ...page.list],
        );
      }
      _publish();
    });
  }

  AudioTrack? choose(DetailItem row, {Int64? part}) {
    if (_closed) return null;
    final index = _items.indexWhere((e) => identical(e, row));
    if (index < 0) return null;
    final view = _window.peek();
    final target = _pending ?? _current;
    if (index == (view.pending ?? view.current) &&
        (part == null || target.part == part)) {
      return null;
    }
    final selection = _pending = AudioTrack._from(row, part);
    _publish();
    return selection;
  }

  AudioTrack? step({required bool forward}) {
    final view = _window.peek();
    final index = view.pending ?? view.current;
    if (_closed || index == null) return null;
    final entry = _items[index];
    if (forward && entry.parts.length > 1) {
      final part = (_pending ?? _current).part;
      final at = entry.parts.indexWhere((e) => e.subId == part);
      if (at >= 0 && at + 1 < entry.parts.length) {
        return choose(entry, part: entry.parts[at + 1].subId);
      }
    }
    final next = index + (forward ? 1 : -1);
    if (next < 0 || next >= _items.length) return null;
    return choose(_items[next]);
  }

  bool isPending(AudioTrack selection) =>
      !_closed && identical(_pending, selection);

  bool commit(AudioTrack selection) {
    if (!isPending(selection)) return false;
    _current = selection;
    _pending = null;
    _publish(updateTrack: true);
    return true;
  }

  void cancel(AudioTrack selection) {
    if (!isPending(selection)) return;
    _pending = null;
    _publish();
  }

  void remove(DetailItem row) {
    if (_closed) return;
    final index = _items.indexWhere((entry) => identical(entry, row));
    final view = _window.peek();
    if (index < 0 || view.current == index || view.pending == index) return;
    _items = List.unmodifiable([..._items]..removeAt(index));
    _publish();
  }

  void close() {
    _closed = true;
    _pending = null;
    _reload.close();
    _before.close();
    _after.close();
  }
}
