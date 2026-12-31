import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/data.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

/// One editor per room. A removal refers to the wire identity of the rule,
/// even if an earlier row disappears while awaiting the acknowledgement.
final class RoomBlocks extends ViewModel {
  RoomBlocks(
    this.roomId, {
    this.apply,
    this.read = LiveHttp.getLiveInfoByUser,
    this.addWord = LiveHttp.addShieldKeyword,
    this.deleteWord = LiveHttp.delShieldKeyword,
    this.changeUser = LiveHttp.liveShieldUser,
  });

  final String roomId;
  final ApplyRoomBlocks? apply;
  final Future<LoadingState<LiveInfoByUserData>> Function(Object) read;
  final Future<LoadingState<void>> Function({required String keyword}) addWord;
  final Future<LoadingState<void>> Function({required String keyword})
  deleteWord;
  final Future<LoadingState<ShieldUserList>> Function({
    required Object uid,
    required Object roomid,
    required int type,
  })
  changeUser;

  final terms = ListSignal(<String>[]);
  final users = ListSignal(<ShieldUserList>[]);
  final _pending = <(bool, String)>{};
  late final Future<Failure?> ready;
  bool _loaded = false;

  @override
  void initialize() {
    super.initialize();
    ready = _load();
  }

  Future<Failure?> _load() async {
    final result = await read(roomId);
    if (disposed) return null;
    if (result case Failure failure) return failure;
    if (result case Success(:final response)) {
      final rules = response.shieldInfo;
      terms.value = [...?rules?.keywordList];
      users.value = [...?rules?.shieldUserList];
      _loaded = true;
    }
    return null;
  }

  void _publish() {
    if (!_loaded) return;
    apply?.call(
      List.unmodifiable(terms.peek()),
      List.unmodifiable(users.peek().map((user) => user.uid)),
    );
  }

  Future<Failure?> _change<T>(
    (bool, String) key,
    Future<LoadingState<T>> Function() request,
    void Function(T) commit,
  ) async {
    if (disposed || !_pending.add(key)) return null;
    try {
      await ready;
      if (disposed) return null;
      final result = await request();
      if (result case Success(:final response)) {
        commit(response);
        // A confirmed change can outlive the editor, but belongs only to
        // the originating room, never the new route on top.
        if (disposed) _publish();
      } else if (!disposed && result is Failure) {
        return result;
      }
      return null;
    } finally {
      _pending.remove(key);
    }
  }

  Future<Failure?> keyword(String word, {required bool add}) => _change(
    (true, word),
    () => (add ? addWord : deleteWord)(keyword: word),
    (_) {
      if (add) {
        if (!terms.contains(word)) terms.insert(0, word);
      } else {
        terms.remove(word);
      }
    },
  );

  Future<Failure?> user(Object uid, {required bool add}) => _change(
    (false, uid.toString()),
    () => changeUser(uid: uid, roomid: roomId, type: add ? 1 : 0),
    (record) {
      if (add) {
        if (!users.any((item) => item.uid == record.uid)) {
          users.insert(0, record);
        }
      } else {
        final id = uid is int ? uid : int.tryParse(uid.toString());
        users.removeWhere((item) => item.uid == id);
      }
    },
  );

  @override
  void release() {
    _publish();
    super.release();
  }
}
