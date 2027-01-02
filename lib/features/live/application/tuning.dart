import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Address lookup belongs to one configuration, account and decoder owner.
/// In particular a late connectivity check cannot overwrite a manual choice.
final class RoomTuning {
  RoomTuning({
    required this.owner,
    required this.defaultQuality,
    required this.load,
    LiveQuality? initial,
  }) : _confirmed = initial,
       _quality = Signal(initial);

  final Object? Function() owner;
  final Future<LiveQuality> Function() defaultQuality;
  final Future<LoadingState<RoomPlayInfoData>> Function(int qn) load;
  LiveQuality? _confirmed;
  final Signal<LiveQuality?> _quality;
  ReadonlySignal<LiveQuality?> get quality => _quality;
  final _requests = LatestIntent();

  void confirm(LiveQuality selected) {
    _confirmed = selected;
    _quality.value = selected;
  }

  void cancel() {
    _requests.cancel();
    _quality.value = _confirmed;
  }

  Future<void> refresh({
    LiveQuality? choose,
    required Future<void> Function(
      LoadingState<RoomPlayInfoData> result,
      bool Function() current,
    )
    apply,
  }) async {
    final origin = owner();
    if (origin == null) return;
    final active = _requests.begin();
    bool current() => active() && origin == owner();
    final selected = choose ?? quality.peek() ?? await defaultQuality();
    if (!current()) return;
    _quality.value = selected;
    if (!current()) return;
    try {
      final response = await observeLoad(
        Operation.playUrl,
        () => load(selected.code),
      );
      if (current()) await apply(response, current);
    } finally {
      if (active()) _quality.value = _confirmed;
    }
  }
}
