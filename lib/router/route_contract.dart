import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

typedef Fields = Map<String, String>;

class RouteContract<R> {
  const RouteContract(
    this.id, {
    required this.decode,
    required this.encode,
    this.alias,
  });
  final RouteId id;
  final RouteInput Function(Fields, Fields) decode;
  final Uri? Function(RouteInput) encode;
  final RouteInput? Function(String, Fields)? alias;

  RouteTarget<R> bind({Fields params = const {}, Object? arguments}) =>
      RouteTarget<R>(RouteInput(id, params: params, arguments: arguments));
}

class RouteTarget<R> {
  const RouteTarget(this.input);
  final RouteInput input;
}

Uri? buildAddress(String pattern, Fields fields, [Fields query = const {}]) {
  final parts = <String>[''];
  for (final part in pattern.split('/').skip(1)) {
    if (!part.startsWith('[')) {
      parts.add(part);
      continue;
    }
    final key = part.substring(1, part.length - 1);
    final value = fields[key];
    if (value == null || !validField(key, value)) return null;
    parts.add(value);
  }
  return Uri(
    pathSegments: parts,
    queryParameters: query.isEmpty ? null : query,
  );
}

bool validField(String key, String value) {
  if (key == 'musicId' && value.startsWith('MA')) {
    return RegExp(r'^MA[0-9A-Za-z]+$').hasMatch(value);
  }
  if (key == 'bvid') {
    if (!IdUtils.bvRegexExact.hasMatch(value)) return false;
    try {
      return IdUtils.bv2av(value) > 0;
    } catch (_) {
      return false;
    }
  }
  return RegExp(r'^[1-9]\d*$').hasMatch(value) &&
      (key == 'id' || int.tryParse(value) != null);
}
