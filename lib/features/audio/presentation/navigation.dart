import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/utils/utils.dart';

Future<void>? openAudio({
  int? id,
  required int oid,
  List<int>? subId,
  required int itemType,
  required PlaylistSource from,
  String? heroTag,
  Duration? start,
  String? audioUrl,
  int? extraId,
  AudioOrigin? origin,
}) {
  return nav.push(
    audioTarget(
      AudioRequest(
        id: id,
        oid: oid,
        subId: subId,
        from: from,
        itemType: itemType,
        heroTag: heroTag ?? Utils.makeHeroTag(oid),
        start: start,
        audioUrl: audioUrl,
        extraId: extraId,
        origin: origin,
      ),
    ),
  );
}
