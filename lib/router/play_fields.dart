import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';

void writeComments(Map<Object?, Object?> data, Fields query) {
  for (final key in [rootRpIdKey, secondRpIdKey]) {
    final id = data[key];
    if ((id is Int64 || id is int) && commentId('$id') != null) {
      query[key] = '$id';
    }
  }
}

Map<String, dynamic> playFields(Map<String, String> q) {
  final t = double.tryParse(q['t'] ?? '');
  final start = int.tryParse(q['start_progress'] ?? '');
  final dm = int.tryParse(q['dm_progress'] ?? '');
  final (root, second) = parseCommentId(q);
  return {
    if (start != null && start >= 0)
      'progress': start
    else if (dm != null && dm >= 0)
      'progress': dm > 3000 ? dm - 3000 : 0
    else if (t != null && t.isFinite && t >= 0 && t < 1e10)
      'progress': (t * 1000).round(),
    rootRpIdKey: ?root,
    secondRpIdKey: ?second,
  };
}
