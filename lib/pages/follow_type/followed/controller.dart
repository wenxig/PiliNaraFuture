import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/pages/follow_type/controller.dart';

class FollowedController extends FollowTypeController {
  FollowedController(super.userId, super.userName);
  @override
  Future<LoadingState<FollowData>> customGetData() =>
      UserHttp.followedUp(mid: mid, pn: page);
}
