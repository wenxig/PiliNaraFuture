import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/features/live/data/medals.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/data.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class FansMedalController extends ListPageModel<FansMedalData, FansMedalItem> {
  FansMedalController({
    int? roomId,
    int? targetId,
    MedalSession? session,
    Future<LoadingState<FansMedalData>> Function(int)? load,
  }) : _session = session ?? activeMedals,
       _load =
           load ??
           ((page) => LiveHttp.fansMedalPanel(
             page: page,
             roomId: roomId,
             targetId: targetId,
           ));

  final MedalSession _session;
  final Future<LoadingState<FansMedalData>> Function(int) _load;
  final count = Signal<int?>(null);
  late final EffectCleanup _unsubscribe;
  int? _readRevision;
  bool _sending = false;

  @override
  void initialize() {
    super.initialize();
    _unsubscribe = _session.changes.listenChanges((change) {
      if (disposed || change == null) return;
      final rows = loadingState.peek().dataOrNull;
      if (rows == null) return;
      _apply(rows, change);
      loadingState.notifyMutation();
    });
    queryData();
  }

  @override
  void release() {
    _unsubscribe();
    super.release();
  }

  static void _apply(List<FansMedalItem> rows, MedalChange change) {
    for (final row in rows) {
      row.medal.wearingStatus =
          change.id != null && row.uinfoMedal.id == change.id ? 1 : 0;
    }
  }

  @override
  void checkIsEnd(int length) {
    final count = this.count.value;
    if (count != null && length >= count) isEnd = true;
  }

  @override
  List<FansMedalItem>? getDataList(FansMedalData response) {
    count.value = response.totalNumber;
    if (response.hasMore == false) isEnd = true;
    final change = _session.changes.peek();
    final list = response.list;
    if (change != null && list != null && change.revision != _readRevision) {
      _apply(list, change);
    }
    return list;
  }

  @override
  Future<LoadingState<FansMedalData>> customGetData() async {
    const stale = Failure(null, kind: FailureKind.cancelled);
    if (!_session.current) return stale;
    if (page == 1) _readRevision = _session.changes.peek()?.revision;
    final result = await _load(page);
    return _session.current ? result : stale;
  }

  Future<bool> toggle(FansMedalItem item) async {
    if (disposed || _sending || !_session.current) return false;
    final id = item.uinfoMedal.id;
    final wearing = item.medal.wearingStatus == 1;
    if (!wearing && (id == null || id <= 0)) return false;
    _sending = true;
    try {
      final res = await _session.choose(wearing ? null : id);
      if (!res.isSuccess && !disposed) res.toast();
      return res.isSuccess;
    } finally {
      _sending = false;
    }
  }

  void onDel(FansMedalItem item) {
    // No documented delete endpoint. Keep the existing debug-only local preview.
    if (kDebugMode) removeRows((row) => identical(row, item));
  }
}
