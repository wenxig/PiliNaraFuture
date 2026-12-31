import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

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
    final int? ep = args['epId'];
    final int? season = args['seasonId'];
    switch (args['videoType']) {
      case VideoType.pgc:
        final result = await SearchHttp.pgcInfo(epId: ep, seasonId: season);
        if (result case Success(:final response)) {
          final (item, index) = response.findEpisode(ep);
          if (item != null && (ep == null || ep == item.epId)) {
            args.addAll({
              'pgcItem': response,
              'sectionIndex': index,
              'seasonId': response.seasonId,
              'epId': item.epId,
              'cid': item.cid,
              'bvid': item.bvid,
              'aid': IdUtils.bv2av(item.bvid!),
            });
          }
        }
      case VideoType.pugv:
        final result = await SearchHttp.pugvInfo(epId: ep, seasonId: season);
        if (result case Success(:final response)) {
          final item = response.episodes?.firstWhere(
            (e) => ep == null || e.id == ep,
          );
          if (item != null) {
            args.addAll({
              'pgcItem': response,
              'seasonId': response.seasonId,
              'epId': item.id,
              'cid': item.cid,
              'aid': item.aid,
              'bvid': IdUtils.av2bv(item.aid!),
            });
          }
        }
      default:
        final part = int.tryParse(input.params['p'] ?? '');
        final item = await resolveVideoPart(
          aid: args['aid'],
          bvid: args['bvid'],
          part: part,
          cid: args['cid'],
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
