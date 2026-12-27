import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

const contract = RouteContract<void>(
  RouteId.shorts,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  if (q['bvid'] case final bv? when validField('bvid', bv)) params['bvid'] = bv;
  return RouteInput(
    contract.id,
    params: params,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  if (fields['bvid'] case final bv? when validField('bvid', bv)) {
    query['bvid'] = bv;
  }
  return buildAddress(pattern, fields, query);
}
