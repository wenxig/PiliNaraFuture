import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

const contract = RouteContract<void>(
  RouteId.articlePage,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  params['type'] = q['type'] == 'opus' ? 'opus' : 'read';
  return RouteInput(
    contract.id,
    params: params,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  if (fields['type'] == 'opus') query['type'] = 'opus';
  return buildAddress(pattern, fields, query);
}
