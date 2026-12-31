import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';

const contract = RouteContract<void>(
  RouteId.danmakuArchive,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  if (q['cid'] case final cid? when validField('cid', cid)) params['cid'] = cid;
  return RouteInput(
    contract.id,
    params: params,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  if (fields['cid'] case final cid? when validField('cid', cid)) {
    query['cid'] = cid;
  }
  return buildAddress(pattern, fields, query);
}
