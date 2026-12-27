import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.follow,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  final mid = q['mid'];
  if (mid != null && !validField('mid', mid)) {
    throw const FormatException('用户 ID 无效');
  }
  return RouteInput(
    contract.id,
    arguments: mid == null ? null : {'mid': int.parse(mid)},
  );
}

Uri? _encode(RouteInput input) {
  final args = input.arguments;
  final mid = args is Map ? args['mid'] : null;
  if (mid != null && !validField('mid', '$mid')) return null;
  return buildAddress(input.id.pattern, input.params, {
    if (mid != null) 'mid': '$mid',
  });
}
