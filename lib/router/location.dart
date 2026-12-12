import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

// Stable URL values, independent of the order of tabs in user preferences.
const searchTabs = [
  'all',
  'media_bangumi',
  'media_ft',
  'live_room',
  'bili_user',
  'article',
  'taiwanBangumi',
  'hongKongBangumi',
];
const favoriteTabs = [
  'video',
  'bangumi',
  'cinema',
  'article',
  'note',
  'topic',
  'cheese',
];

Uri? locationOf(RouteInput input) {
  final id = input.id;
  if (id.sessionOnly) return null;
  final args = input.arguments;
  final data = args is Map ? args : const {};
  final fields = {...input.params};
  final query = <String, String>{};
  var pattern = id.pattern;
  switch (id) {
    case RouteId.articlePage:
      if (fields['type'] == 'opus') query['type'] = 'opus';
    case RouteId.danmakuArchive:
      if (fields['cid'] case final cid? when _valid('cid', cid))
        query['cid'] = cid;
    case RouteId.searchResult:
      final keyword = fields['keyword'];
      if (keyword == null || keyword.trim().isEmpty) return null;
      query['q'] = keyword;
      if (input.tab > 0 && input.tab < searchTabs.length)
        query['tab'] = searchTabs[input.tab];
    case RouteId.search:
      if (fields['text'] case final text?) query['text'] = text;
    case RouteId.fav:
      if (args is int && args > 0 && args < favoriteTabs.length)
        query['tab'] = favoriteTabs[args];
    case RouteId.liveRoom:
      fields['roomId'] = '${args is int ? args : data["roomId"] ?? data["id"]}';
    case RouteId.dynamicDetail:
      if (data['item'] case DynamicItemModel item)
        fields['id'] = item.idStr.toString();
    case RouteId.shorts:
      if (fields['bvid'] case final bv?) query['bvid'] = bv;
    case RouteId.videoV:
      if (data['sourceType'] == SourceType.file) return null;
      if (data['videoType'] == VideoType.pgc ||
          data['videoType'] == VideoType.pugv) {
        final prefix = data['videoType'] == VideoType.pgc
            ? 'bangumi'
            : 'cheese';
        final key = data['epId'] != null
            ? 'ep${data["epId"]}'
            : 'ss${data["seasonId"]}';
        if (!RegExp(r'^(ep|ss)[1-9]\d*$').hasMatch(key)) return null;
        pattern = '/$prefix/play/$key';
      } else {
        fields['bvid'] =
            data['bvid']?.toString() ??
            (data['aid'] is int
                ? IdUtils.av2bv(data['aid'])
                : fields['bvid'] ?? '');
        if (fields['p'] case final p?) {
          query['p'] = p;
        } else if (data['cid'] case final int cid when cid > 0) {
          query['cid'] = '$cid';
        }
      }
      if (data['progress'] case final int ms when ms >= 0)
        query['t'] = ms % 1000 == 0 ? '${ms ~/ 1000}' : '${ms / 1000}';
    default:
      break;
  }
  if (id == RouteId.videoV || id == RouteId.dynamicDetail) {
    for (final key in [rootRpIdKey, secondRpIdKey]) {
      if (data[key] case final int v when v > 0) query[key] = '$v';
    }
  }
  final parts = <String>[''];
  for (final part in pattern.split('/').skip(1)) {
    if (!part.startsWith('[')) {
      parts.add(part);
      continue;
    }
    final key = part.substring(1, part.length - 1);
    final value = fields[key];
    if (value == null || !_valid(key, value)) return null;
    parts.add(value);
  }
  return Uri(
    pathSegments: parts,
    queryParameters: query.isEmpty ? null : query,
  );
}

bool _valid(String key, String value) {
  if (key == 'bvid') {
    if (!IdUtils.bvRegexExact.hasMatch(value)) return false;
    try {
      return IdUtils.bv2av(value) > 0;
    } catch (_) {
      return false;
    }
  }
  return RegExp(r'^[1-9]\d*$').hasMatch(value) &&
      (key == 'id' || int.tryParse(value) != null);
}

final _publicRoutes =
    RouteId.values.where((id) => !id.sessionOnly && id != RouteId.root).toList()
      ..sort((a, b) {
        final aParts = a.pattern.split('/');
        final bParts = b.pattern.split('/');
        for (var i = 1; i < aParts.length && i < bParts.length; i++) {
          final aDynamic = aParts[i].startsWith('[');
          if (aDynamic != bParts[i].startsWith('[')) return aDynamic ? 1 : -1;
        }
        return a.pattern.compareTo(b.pattern);
      });

RouteInput parseLocation(Uri uri) {
  if (uri.hasScheme ||
      uri.hasAuthority ||
      uri.queryParametersAll.values.any((v) => v.length != 1))
    throw const FormatException('地址无效');
  final q = uri.queryParameters;
  final parts = uri.pathSegments.toList();
  if (parts.isNotEmpty && parts.last.isEmpty) parts.removeLast();
  if (parts.isEmpty) return const RouteInput(RouteId.root);
  final path = '/${parts.join('/')}';
  final episode = RegExp(r'^/(bangumi|cheese)/play/(ep|ss)([1-9]\d*)$')
      .firstMatch(path);
  if (episode != null) {
    return RouteInput(
      RouteId.videoV,
      arguments: {
        'videoType': episode[1] == 'bangumi' ? VideoType.pgc : VideoType.pugv,
        (episode[2] == 'ep' ? 'epId' : 'seasonId'): int.parse(episode[3]!),
        ..._playFields(q),
      },
    );
  }
  final candidates = _publicRoutes;
  for (final id in candidates) {
    final template = id.pattern.substring(1).split('/');
    final legacy = path == id.legacy && id.legacy != id.pattern;
    final params = <String, String>{};
    if (!legacy && template.length != parts.length) continue;
    var matches = true;
    for (var i = 0; i < template.length; i++) {
      final segment = template[i];
      if (segment.startsWith('[')) {
        final key = segment.substring(1, segment.length - 1);
        var value = legacy ? q[key] : parts[i];
        if (key == 'bvid' &&
            value != null &&
            IdUtils.avRegexExact.hasMatch(value)) {
          value = IdUtils.av2bv(int.parse(value.substring(2)));
        }
        if (value == null || !_valid(key, value)) {
          matches = false;
          break;
        }
        params[key] = value;
      } else if (!legacy && segment != parts[i]) {
        matches = false;
        break;
      }
    }
    if (!matches) continue;
    Object? args;
    switch (id) {
      case RouteId.articlePage:
        params['type'] = q['type'] == 'opus' ? 'opus' : 'read';
      case RouteId.danmakuArchive:
        if (q['cid'] case final cid? when _valid('cid', cid))
          params['cid'] = cid;
      case RouteId.searchResult:
        final text = q['q'] ?? q['keyword'];
        if (text == null || text.trim().isEmpty)
          throw const FormatException('缺少搜索词');
        params['keyword'] = text;
        args = {
          'initIndex': searchTabs
              .indexOf(q['tab'] ?? '')
              .clamp(0, searchTabs.length - 1),
        };
      case RouteId.search:
        if (q['text'] case final text?) params['text'] = text;
      case RouteId.fav:
        args = favoriteTabs
            .indexOf(q['tab'] ?? '')
            .clamp(0, favoriteTabs.length - 1);
      case RouteId.favDetail:
        params['heroTag'] = Utils.makeHeroTag(params['mediaId']);
      case RouteId.liveRoom:
        args = int.parse(params['roomId']!);
      case RouteId.shorts:
        if (q['bvid'] case final bv? when _valid('bvid', bv))
          params['bvid'] = bv;
      case RouteId.videoV:
        if (q['p'] case final p?) {
          if (!_valid('p', p)) throw const FormatException('分 P 无效');
          params['p'] = p;
        }
        if (q['cid'] case final cid? when !_valid('cid', cid))
          throw const FormatException('CID 无效');
        args = {
          'bvid': params['bvid'],
          'aid': IdUtils.bv2av(params['bvid']!),
          'videoType': VideoType.ugc,
          'cid': ?int.tryParse(q['cid'] ?? ''),
          ..._playFields(q),
        };
      case RouteId.dynamicDetail:
        args = _playFields(q);
      default:
        break;
    }
    return RouteInput(id, params: params, arguments: args);
  }
  throw const FormatException('找不到页面');
}

Map<String, dynamic> _playFields(Map<String, String> q) {
  final t = double.tryParse(q['t'] ?? '');
  final (root, second) = parseCommentId(q);
  return {
    if (t != null && t.isFinite && t >= 0 && t < 1e10)
      'progress': (t * 1000).round(),
    rootRpIdKey: ?root,
    secondRpIdKey: ?second,
  };
}
