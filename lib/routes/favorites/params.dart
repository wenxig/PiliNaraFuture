import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

const favoriteTabs = [
  'video',
  'bangumi',
  'cinema',
  'article',
  'note',
  'topic',
  'cheese',
];

const contract = RouteContract<void>(
  RouteId.fav,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  final args = favoriteTabs
      .indexOf(q['tab'] ?? '')
      .clamp(0, favoriteTabs.length - 1);
  return RouteInput(
    contract.id,
    params: params,
    arguments: args,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final args = input.arguments;
  final pattern = input.id.pattern;
  if (args is int && args > 0 && args < favoriteTabs.length) {
    query['tab'] = favoriteTabs[args];
  }
  return buildAddress(pattern, fields, query);
}
