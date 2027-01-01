import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/router/play_fields.dart';
import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

RouteInput? _alias(String path, Fields q) {
  final episode = RegExp(r'^/(bangumi|cheese)/play/(ep|ss)([1-9]\d*)$')
      .firstMatch(path);
  if (episode != null) {
    return RouteInput(
      RouteId.videoV,
      arguments: {
        'videoType': episode[1] == 'bangumi' ? VideoType.pgc : VideoType.pugv,
        (episode[2] == 'ep' ? 'epId' : 'seasonId'): int.parse(episode[3]!),
        ...playFields(q),
      },
    );
  }
  return null;
}

const contract = RouteContract<void>(
  RouteId.videoV,
  decode: _decode,
  encode: _encode,
  alias: _alias,
);
RouteInput _decode(Fields params, Fields q) {
  if (q['p'] case final p?) {
    if (!validField('p', p)) throw const FormatException('分 P 无效');
    params['p'] = p;
  }
  if (q['cid'] case final cid? when !validField('cid', cid)) {
    throw const FormatException('CID 无效');
  }
  final args = {
    'bvid': params['bvid'],
    'aid': IdUtils.bv2av(params['bvid']!),
    'videoType': VideoType.ugc,
    'cid': ?int.tryParse(q['cid'] ?? ''),
    ...playFields(q),
  };
  return RouteInput(
    contract.id,
    params: params,
    arguments: args,
  );
}

Uri? videoAddress({required String bvid, int? cid}) => _encode(
  contract
      .bind(
        params: {'bvid': bvid},
        arguments: {'cid': ?cid},
      )
      .input,
);

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final args = input.arguments;
  final data = args is Map ? args : const <Object?, Object?>{};
  var pattern = input.id.pattern;
  if (data['sourceType'] == SourceType.file) return null;
  if (data['videoType'] == VideoType.pgc ||
      data['videoType'] == VideoType.pugv) {
    final prefix = data['videoType'] == VideoType.pgc ? 'bangumi' : 'cheese';
    final key = data['epId'] != null
        ? 'ep${data["epId"]}'
        : 'ss${data["seasonId"]}';
    if (!RegExp(r'^(ep|ss)[1-9]\d*$').hasMatch(key)) return null;
    pattern = '/$prefix/play/$key';
  } else {
    final aid = data['aid'];
    fields['bvid'] =
        data['bvid']?.toString() ??
        (aid is int ? IdUtils.av2bv(aid) : fields['bvid'] ?? '');
    if (fields['p'] case final p?) {
      if (!validField('p', p)) return null;
      query['p'] = p;
    } else if (data['cid'] case final int cid when cid > 0) {
      query['cid'] = '$cid';
    }
  }
  if (data['progress'] case final int ms when ms >= 0) {
    query['t'] = ms % 1000 == 0 ? '${ms ~/ 1000}' : '${ms / 1000}';
  }
  writeComments(data, query);
  return buildAddress(pattern, fields, query);
}
