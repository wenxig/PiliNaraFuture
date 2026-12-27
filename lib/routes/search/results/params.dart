import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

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

RouteTarget<bool> searchResults(
  String keyword, {
  int tab = 0,
  String? sourceTag,
}) => contract.bind(
  params: {'keyword': keyword, 'tag': ?sourceTag},
  arguments: {'initIndex': tab},
);
String legacyTab(String? value) {
  final index = int.tryParse(value ?? '') ?? 0;
  return index >= 0 && index < searchTabs.length
      ? searchTabs[index]
      : searchTabs.first;
}

const contract = RouteContract<bool>(
  RouteId.searchResult,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  final text = q['q'] ?? q['keyword'];
  if (text == null || text.trim().isEmpty) throw const FormatException('缺少搜索词');
  params['keyword'] = text;
  final args = {
    'initIndex': searchTabs
        .indexOf(q['tab'] ?? legacyTab(q['initIndex']))
        .clamp(0, searchTabs.length - 1),
  };
  return RouteInput(
    contract.id,
    params: params,
    arguments: args,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  final keyword = fields['keyword'];
  if (keyword == null || keyword.trim().isEmpty) return null;
  query['q'] = keyword;
  if (input.tab > 0 && input.tab < searchTabs.length) {
    query['tab'] = searchTabs[input.tab];
  }
  return buildAddress(pattern, fields, query);
}
