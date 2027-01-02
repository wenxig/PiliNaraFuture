import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/followed/input.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

enum MemberList { fans, following, followed }

/// A link may carry a decimal string, while a member card supplies an integer.
/// Reject an invalid target instead of inadvertently opening the signed-in user.
void openMemberList(MemberList list, {required Object? mid, String? name}) {
  final id = safeToInt(mid);
  if (id == null || id <= 0) return;
  if (list == MemberList.followed) {
    nav.push(followedTarget((mid: id, name: name)));
    return;
  }
  nav.open<void>(
    list == MemberList.fans ? RouteId.fan : RouteId.follow,
    arguments: {'mid': id, 'name': name},
  );
}
