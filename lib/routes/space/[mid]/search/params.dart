import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

const contract = RouteContract<void>(
  RouteId.memberSearch,
  decode: _decode,
  encode: _encode,
);

Fields _query(Fields values) {
  final text = values['q'];
  if (text == null || text.trim().isEmpty) return const {};
  return {'q': text, if (values['tab'] == 'dynamic') 'tab': 'dynamic'};
}

RouteInput _decode(Fields path, Fields query) =>
    RouteInput(contract.id, params: {...path, ..._query(query)});
Uri? _encode(RouteInput input) =>
    buildAddress(input.id.pattern, input.params, _query(input.params));

Uri memberSearchAddress(String mid, String keyword, {required bool dynamics}) =>
    buildAddress(contract.id.pattern, {
      'mid': mid,
    }, _query({'q': keyword, if (dynamics) 'tab': 'dynamic'}))!;
