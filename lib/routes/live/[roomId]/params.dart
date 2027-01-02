import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.liveRoom,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  final args = int.parse(params['roomId']!);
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
  final data = args is Map ? args : const <Object?, Object?>{};
  final pattern = input.id.pattern;
  fields['roomId'] =
      '${args is int ? args : data["roomId"] ?? data["id"] ?? fields["roomId"]}';
  return buildAddress(pattern, fields, query);
}
