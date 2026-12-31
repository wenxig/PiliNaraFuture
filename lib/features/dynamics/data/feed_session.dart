import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/msg.dart';

final _sessions = Expando<FeedSession>();

FeedSession get activeFeed {
  final actor = activeAccounts.main;
  return _sessions[actor] ??= FeedSession(
    current: () => identical(actor, activeAccounts.main),
    remove: (id) => MsgHttp.removeDynamic(dynIdStr: id),
    detail: (id) async {
      // Allow the existing publication endpoint to propagate to the detail API.
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!identical(actor, activeAccounts.main)) {
        return const Failure(null, kind: FailureKind.cancelled);
      }
      return DynamicsHttp.dynamicDetail(id: id);
    },
  );
}
