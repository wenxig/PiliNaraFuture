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
  params: {'node': ?query['node']},
);

Uri? _encode(RouteInput input) => buildAddress(input.id.pattern, const {}, {
  'node': ?input.params['node'],
});
