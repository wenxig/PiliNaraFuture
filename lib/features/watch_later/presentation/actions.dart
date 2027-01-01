import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<LoadingState<void>> addToWatchLater({
  String? bvid,
  Object? aid,
  bool Function()? active,
}) => _notify(
  UserHttp.toViewLater(bvid: bvid, aid: aid),
  'http.user.showtoast_9899573b',
  active,
);

Future<LoadingState<void>> removeFromWatchLater({
  required Object aids,
  bool Function()? active,
}) => _notify(
  UserHttp.toViewDel(aids: aids),
  'http.user.showtoast_36387706',
  active,
);

Future<LoadingState<void>> _notify(
  Future<LoadingState<void>> operation,
  String confirmation,
  bool Function()? active,
) async {
  final result = await operation;
  if (active?.call() == false) return result;
  if (result.isSuccess) {
    SmartDialog.showToast(tr(confirmation));
  } else {
    result.toast();
  }
  return result;
}
