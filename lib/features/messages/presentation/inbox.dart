import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show PbMap;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Patches are scoped to one cursor chain. They keep pre-existing requests
/// from undoing acknowledged changes while a newer refresh resets the chain.
class _Patch {
  bool removed = false;
  bool? pinned;
  bool? muted;
  Int64? readThrough;
  void apply(Session row) {
    if (pinned case final pin?) row.isPinned = pin;
    if (muted case final mute?) row.isMuted = mute;
    if (readThrough case final seq? when row.sequenceNumber <= seq) {
      row.clearUnread();
    }
  }
}

class InboxController extends ListPageModel<InboxPage, Session> {
  InboxController(this.type, {InboxSource? source})
    : source = source ?? InboxRequests();
  final SessionPageType type;
  final InboxSource source;
  final threeDotItems = Signal<List<ThreeDotItem>?>(null);
  final outsideItem = Signal<List<ThreeDotItem>?>(null);
  final _pending = <(SessionId, InboxAction)>{};
  int _revision = 0;
  final _edits = <SessionId, _Patch>{};
  PbMap<int, Offset>? _offset;
  bool _bulk = false;
  bool get current => !disposed && source.current;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    _edits.clear();
    _offset = null;
    return super.onRefresh();
  }

  @override
  Future<LoadingState<InboxPage>> customGetData() async {
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    final result = await source.load(type, _offset);
    return current ? result : const Failure(null, kind: FailureKind.cancelled);
  }

  @override
  List<Session> getDataList(InboxPage response) {
    if (page == 1) {
      threeDotItems.value = response.menu;
      outsideItem.value = response.outside;
    }
    _offset = response.pagination.offsets;
    isEnd = !response.pagination.hasMore;
    final seen = <SessionId>{};
    if (page > 1) {
      seen.addAll(_rows.where((e) => e.hasId()).map((e) => e.id));
    }
    final list = <Session>[];
    for (final row in response.sessions) {
      final patch = _edits[row.id];
      if (patch?.removed == true || (row.hasId() && !seen.add(row.id))) {
        continue;
      }
      patch?.apply(row);
      if (patch?.pinned == true && page == 1) {
        list.insert(0, row);
      } else {
        list.add(row);
      }
    }
    return list;
  }

  List<Session> get _rows => loadingState.peek().dataOrNull ?? const [];

  void opened(Session item) {
    if (!current || !item.hasUnread()) return;
    _rememberRead(item);
    if (item.hasId()) _edits[item.id]?.apply(item);
    loadingState.notifyMutation();
  }

  void _rememberRead(Session item) {
    if (item.hasId()) {
      final patch = _edits.putIfAbsent(item.id, _Patch.new);
      final seq = item.sequenceNumber;
      if (patch.readThrough == null || patch.readThrough! < seq) {
        patch.readThrough = seq;
      }
    } else {
      item.clearUnread();
    }
  }

  Future<LoadingState<void>?> change(Session item, InboxAction action) async {
    final id = item.id;
    final key = (
      id,
      switch (action) {
        .unpin => InboxAction.pin,
        .unmute => InboxAction.mute,
        _ => action,
      },
    );
    final revision = _revision;
    if (!current ||
        !item.hasId() ||
        _edits[id]?.removed == true ||
        !_pending.add(key)) {
      return null;
    }
    try {
      final result = await source.change(id, action);
      if (!current || revision != _revision || _edits[id]?.removed == true) {
        return null;
      }
      if (!result.isSuccess) return result;
      final patch = _edits.putIfAbsent(id, _Patch.new);
      switch (action) {
        case .remove:
          patch.removed = true;
          removeRows((row) => row.id == id);
          return result;
        case .pin || .unpin:
          patch.pinned = action == InboxAction.pin;
        case .mute || .unmute:
          patch.muted = action == InboxAction.mute;
        case .acknowledge:
          _rememberRead(item);
      }
      final rows = _rows;
      final index = rows.indexWhere((row) => row.id == id);
      if (index >= 0) {
        patch.apply(rows[index]);
        if (action == InboxAction.pin && index > 0) {
          rows.insert(0, rows.removeAt(index));
        }
        loadingState.notifyMutation();
      }
      return result;
    } finally {
      _pending.remove(key);
    }
  }

  Future<LoadingState<void>?> bulk(InboxBulk action) async {
    if (_bulk || !current) return null;
    _bulk = true;
    final before = action == InboxBulk.read
        ? _rows.where((row) => row.hasUnread()).toList()
        : const <Session>[];
    try {
      final res = await source.bulk(type, action);
      if (!current) return null;
      if (res.isSuccess) {
        if (action == InboxBulk.delete) {
          _revision++;
          pageRead.invalidate();
          _edits.clear();
          isEnd = true;
          loadingState.value = const Success(null);
        } else {
          for (final item in before) {
            _rememberRead(item);
          }
          for (final row in _rows) {
            _edits[row.id]?.apply(row);
          }
          loadingState.notifyMutation();
        }
      }
      return res;
    } finally {
      _bulk = false;
    }
  }
}
