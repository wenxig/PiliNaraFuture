import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/chat/application/transcripts.dart';
import 'package:pilinarafuture/features/subtitles/data/source.dart';
import 'package:pilinarafuture/grpc/dm.dart';
import 'package:pilinarafuture/http/video.dart';

final chatTranscripts = ChatTranscripts(
  revision: () => activeAccounts.revision,
  lookup: (clip, cid, token) async {
    final revision = activeAccounts.revision;
    final result = await VideoHttp.playInfo(
      bvid: clip.bvid,
      cid: cid,
      cancelToken: token,
    );
    final tracks = result.data.subtitle?.subtitles;
    if (tracks != null && tracks.isNotEmpty) return tracks.first.subtitleUrl;
    if (token.isCancelled ||
        activeAccounts.revision != revision ||
        activeAccounts.heartbeat.isLogin) {
      return null;
    }
    final fallback = await DmGrpc.dmView(clip.aid, cid);
    return DmGrpc.dmViewToSubtitle(fallback.data)?.firstOrNull?.subtitleUrl;
  },
  body: (url, token) => subtitleSource.body(url, cancelToken: token),
);
