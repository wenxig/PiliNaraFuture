import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef ReminderStatus = ({bool booked, int total, bool pending});

final class SpaceReminder {
  SpaceReminder(this.card, {required this.current, required this.update})
    : _status = signal((
        booked: card.isFollow,
        total: card.total,
        pending: false,
      ));

  final ReservationCardItem card;
  final bool Function() current;
  final Future<LoadingState<void>> Function({
    required int sid,
    required bool isFollow,
  })
  update;
  final Signal<ReminderStatus> _status;
  ReadonlySignal<ReminderStatus> get status => _status;

  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  Future<LoadingState<void>> toggle() async {
    final sid = card.sid;
    final before = _status.peek();
    if (sid == null || before.pending || !current()) return _cancelled;
    _status.value = (booked: before.booked, total: before.total, pending: true);
    try {
      final result = await update(sid: sid, isFollow: before.booked);
      if (!current()) return _cancelled;
      if (result.isSuccess) {
        final count = before.total + (before.booked ? -1 : 1);
        _status.value = (
          booked: !before.booked,
          total: count < 0 ? 0 : count,
          pending: false,
        );
      }
      return result;
    } finally {
      if (_status.peek().pending) _status.value = before;
    }
  }
}
