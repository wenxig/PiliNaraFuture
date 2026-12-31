import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/pages/follow_type/controller.dart';

class FollowSameController extends FollowTypeController {
  FollowSameController(super.userId, super.userName);
  @override
  Future<LoadingState<FollowData>> customGetData() =>
      UserHttp.sameFollowing(mid: mid, pn: page);
}
