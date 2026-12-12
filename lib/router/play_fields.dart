import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/router/route_contract.dart';

void writeComments(Map data, Fields query) {
  for (final key in [rootRpIdKey, secondRpIdKey]) {
    if (data['_commentIds'] case final Fields raw when raw.containsKey(key)) {
      query[key] = raw[key]!;
    } else if (data[key] case final int v when v > 0)
      query[key] = '$v';
  }
}

Map<String, dynamic> playFields(Map<String, String> q) {
  final t = double.tryParse(q['t'] ?? '');
  final start = int.tryParse(q['start_progress'] ?? '');
  final dm = int.tryParse(q['dm_progress'] ?? '');
  final (root, second) = parseCommentId(q);
  // The JS number representation cannot round-trip every decimal comment ID.
  final ids = <String, String>{
    for (final key in [rootRpIdKey, secondRpIdKey])
      if (q[key] case final value? when validField('id', value)) key: value,
  };
  return {
    if (ids.isNotEmpty) '_commentIds': ids,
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
