import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.setting,
  decode: _decode,
  encode: _encode,
);

RouteInput _decode(Fields params, Fields query) => RouteInput(
  contract.id,
  params: {if (query['node'] case final id?) 'node': id},
);

Uri? _encode(RouteInput input) => buildAddress(input.id.pattern, const {}, {
  if (input.params['node'] case final id?) 'node': id,
});
