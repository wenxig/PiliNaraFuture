import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/router/play_fields.dart';
import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.dynamicDetail,
  decode: _decode,
  encode: _encode,
);
RouteInput _decode(Fields params, Fields q) {
  final args = playFields(q);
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
  if (data['item'] case DynamicItemModel item) {
    fields['id'] = item.idStr.toString();
  }
  writeComments(data, query);
  return buildAddress(pattern, fields, query);
}
