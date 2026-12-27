import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/contracts.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

Uri? locationOf(RouteInput input) {
  if (input.id.sessionOnly) return null;
  final contract = contracts[input.id];
  if (contract != null) return contract.encode(input);
  return buildAddress(input.id.pattern, input.params);
}

final _publicRoutes =
    RouteId.values.where((id) => !id.sessionOnly && id != RouteId.root).toList()
      ..sort((a, b) {
        final aParts = a.pattern.split('/');
        final bParts = b.pattern.split('/');
        for (var i = 1; i < aParts.length && i < bParts.length; i++) {
          final aDynamic = aParts[i].startsWith('[');
          if (aDynamic != bParts[i].startsWith('[')) return aDynamic ? 1 : -1;
        }
        return a.pattern.compareTo(b.pattern);
      });

RouteInput parseLocation(Uri uri) {
  if (uri.hasScheme ||
      uri.hasAuthority ||
      uri.queryParametersAll.values.any((v) => v.length != 1)) {
    throw const FormatException('地址无效');
  }
  final q = uri.queryParameters;
  final parts = uri.pathSegments.toList();
  if (parts.isNotEmpty && parts.last.isEmpty) parts.removeLast();
  if (parts.isEmpty) return const RouteInput(RouteId.root);
  final path = '/${parts.join('/')}';

  if (parts.any((part) => part.contains('/'))) {
    throw const FormatException('地址无效');
  }
  for (final contract in contracts.values) {
    final match = contract.alias?.call(path, q);
    if (match != null) return match;
  }
  final candidates = _publicRoutes;
  for (final id in candidates) {
    final template = id.pattern.substring(1).split('/');
    final legacy = path == id.legacy && id.legacy != id.pattern;
    final params = <String, String>{};
    if (!legacy && template.length != parts.length) continue;
    var matches = true;
    for (var i = 0; i < template.length; i++) {
      final segment = template[i];
      if (segment.startsWith('[')) {
        final key = segment.substring(1, segment.length - 1);
        var value = legacy ? q[key] : parts[i];
        if (key == 'bvid' &&
            value != null &&
            IdUtils.avRegexExact.hasMatch(value)) {
          final aid = int.tryParse(value.substring(2));
          if (aid == null || aid <= 0 || aid >= IdUtils.MAX_AID) {
            throw const FormatException('视频编号无效');
          }
          value = IdUtils.av2bv(aid);
        }
        if (value == null || !validField(key, value)) {
          matches = false;
          break;
        }
        params[key] = value;
      } else if (!legacy && segment != parts[i]) {
        matches = false;
        break;
      }
    }
    if (!matches) continue;

    return contracts[id]?.decode(params, q) ?? RouteInput(id, params: params);
  }
  throw const FormatException('找不到页面');
}
