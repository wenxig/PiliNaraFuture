import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/utils/utils.dart';

Future<RouteInput> resolveLocation(RouteInput input) async {
  if (input.id != RouteId.videoV && input.id != RouteId.dynamicDetail) {
    return input;
  }
  final args = Map<String, dynamic>.from(input.arguments as Map);
  if (input.id == RouteId.dynamicDetail) {
    final result = await DynamicsHttp.dynamicDetail(id: input.params['id']);
    if (result case Success(:final response)) {
      args['item'] = response;
    } else {
      throw const FormatException('动态加载失败');
    }
  } else {
    final int? ep = args['epId'] as int?;
    final int? season = args['seasonId'] as int?;
    switch (args['videoType']) {
      case VideoType.pgc || VideoType.pugv:
        final request = EpisodeRequest(
          seasonId: season,
          epId: ep,
          course: args['videoType'] == VideoType.pugv,
        );
        final result = await request.load(restoring: true);
        if (result case Success(:final response)) {
          args.addAll({
            'pgcItem': response.info,
            'sectionIndex': ?response.section,
            'seasonId': response.season,
            'epId': response.id,
            'cid': response.cid,
            'bvid': response.bvid,
            'aid': response.aid,
          });
        } else {
          throw const FormatException('剧集不存在');
        }
      default:
        final part = int.tryParse(input.params['p'] ?? '');
        final item = await resolveVideoPart(
          aid: args['aid'],
          bvid: args['bvid'],
          part: part,
          cid: args['cid'] as int?,
        );
        if (item == null) throw const FormatException('视频分 P 不存在');
        args['cid'] = item.cid;
        args['isVertical'] = item.dimension?.isVertical ?? false;
    }
    if (args['cid'] == null) throw const FormatException('剧集不存在');
    args['heroTag'] = Utils.makeHeroTag(args['cid']);
  }
  return RouteInput(input.id, params: input.params, arguments: args);
}
