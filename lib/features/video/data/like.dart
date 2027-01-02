import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<LoadingState<ReactionReceipt>> sendVideoLike(
  String bvid,
  bool next,
) async {
  final result = await VideoHttp.likeVideo(bvid: bvid, type: next);
  return result.mapSuccess(
    (value) => ReactionReceipt(
      like: next,
      message: next
          ? value
          : tr('pages.video.introduction.ugc.controller.showtoast_341f41d6'),
    ),
  );
}
