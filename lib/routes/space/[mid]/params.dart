import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.member,
  decode: _decode,
  encode: _encode,
);

RouteTarget<void> memberTarget(int mid, {int? fromViewAid}) => contract.bind(
  params: {'mid': '$mid', 'from_view_aid': ?fromViewAid?.toString()},
);

RouteInput _decode(Fields path, Fields query) =>
    RouteInput(contract.id, params: path);
Uri? _encode(RouteInput input) => buildAddress(input.id.pattern, input.params);
