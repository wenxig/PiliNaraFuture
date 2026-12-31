import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/music.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MusicDetailController extends CommonDynController {
  @override
  late final int oid;
  @override
  late final int replyType;

  @override
  dynamic get sourceId => oid.toString();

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

  Future<void> getMusicDetail() async {
    final res = await MusicHttp.bgmDetail(musicId);
    if (res case Success(:final response)) {
      final comment = response.musicComment!;
      oid = comment.oid!;
      replyType = comment.pageType ?? 47;
      count.value = comment.nums ?? -1;
      queryData();
    }
    infoState.value = res;
  }
}
