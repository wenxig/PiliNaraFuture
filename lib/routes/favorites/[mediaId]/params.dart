import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/utils/utils.dart';

const contract = RouteContract<void>(
  RouteId.favDetail,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  params['heroTag'] = Utils.makeHeroTag(params['mediaId']);
  return RouteInput(
    contract.id,
    params: params,
  );
}

Uri? _encode(RouteInput input) {
  final fields = {...input.params};
  final query = <String, String>{};
  final pattern = input.id.pattern;
  return buildAddress(pattern, fields, query);
}
