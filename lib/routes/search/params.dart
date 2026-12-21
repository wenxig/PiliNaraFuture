import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

const contract = RouteContract<void>(
  RouteId.search,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  if (q['text'] case final text?) params['text'] = text;
  return RouteInput(
    contract.id,
    params: params,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  if (fields['text'] case final text?) query['text'] = text;
  return buildAddress(pattern, fields, query);
}
