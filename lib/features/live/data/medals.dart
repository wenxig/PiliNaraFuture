import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/http/live.dart';

final _sessions = Expando<MedalSession>();

MedalSession get activeMedals {
  final actor = activeAccounts.main;
  return _sessions[actor] ??= MedalSession(
    current: () => identical(actor, activeAccounts.main),
    wear: (id) => id == null
        ? LiveHttp.takeOffFansMedal()
        : LiveHttp.wearFansMedal(medalId: id),
  );
}
