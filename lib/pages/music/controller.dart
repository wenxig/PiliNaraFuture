import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/music.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MusicDetailController extends CommonDynController {
  @override
  int oid = 0;
  @override
  int replyType = 0;
  bool get hasSubject => oid > 0 && replyType > 0;
  final _details = RequestSlot();

  final infoState = signal(LoadingState<MusicDetail>.loading());

  MusicDetailController(this.musicId);
  final String musicId;

  String get shareUrl =>
      'https://music.bilibili.com/h5/music-detail?music_id=$musicId';

  @override
  void initialize() {
    super.initialize();
    getMusicDetail();
  }

  Future<void> getMusicDetail() => _details.run((attempt) async {
    final owner = activeAccounts.captureMain();
    if (infoState.peek() is Failure) {
      infoState.value = LoadingState<MusicDetail>.loading();
    }
    final res = await MusicHttp.bgmDetail(musicId, cancelToken: attempt.token);
    if (!attempt.current || !owner.current) return;
    if (res case Success(:final response)) {
      final comment = response.musicComment;
      oid = comment?.oid ?? 0;
      replyType = comment?.pageType ?? 47;
      count.value = comment?.nums ?? -1;
      if (hasSubject) {
        queryData();
      } else {
        loadingState.value = malformedResponse();
      }
    }
    infoState.value = res;
  });

  @override
  Future<void> queryData([bool isRefresh = true]) =>
      hasSubject ? super.queryData(isRefresh) : getMusicDetail();

  @override
  void release() {
    _details.close();
    super.release();
  }
}
