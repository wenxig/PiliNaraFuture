import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/application/tuning.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';

void main() {
  late RoomTuning tuning;
  late Completer<LiveQuality> checking;
  late Object? owner;
  final waiting = <int, Completer<LoadingState<RoomPlayInfoData>>>{};
  final applied = <int?>[];
  Future<void> refresh([LiveQuality? quality]) => tuning.refresh(
    choose: quality,
    apply: (res, current) async {
      if (res.dataOrNull case final response?) {
        applied.add(response.uid);
        tuning.confirm(LiveQuality.fromCode(response.uid!));
      }
    },
  );
  void respond(LiveQuality quality) => waiting[quality.code]!.complete(
    Success(RoomPlayInfoData.fromJson({'uid': quality.code})),
  );
  setUp(() {
    checking = Completer<LiveQuality>();
    owner = (1, 1);
    waiting.clear();
    applied.clear();
    tuning = RoomTuning(
      owner: () => owner,
      defaultQuality: () => checking.future,
      load: (qn) =>
          (waiting[qn] = Completer<LoadingState<RoomPlayInfoData>>()).future,
    );
  });
  test(
    'a manual quality selection wins before network detection finishes',
    () async {
      final initial = refresh();
      final selected = refresh(LiveQuality.bluRay);
      checking.complete(LiveQuality.origin);
      await initial;
      expect(waiting.keys, [400]);
      expect(tuning.quality.peek(), LiveQuality.bluRay);
      respond(LiveQuality.bluRay);
      await selected;
      expect(applied, [400]);
    },
  );
  test('only the last room request can open media and a failed switch restores the confirmed quality', () async {
    final previous = refresh(LiveQuality.origin);
    final selected = refresh(LiveQuality.bluRay);
    respond(LiveQuality.bluRay);
    await selected;
    respond(LiveQuality.origin);
    await previous;
    expect(applied, [400]);
    final failed = refresh(LiveQuality.superHD);
    waiting[250]!.complete(const Failure('offline'));
    await failed;
    expect(tuning.quality.peek(), LiveQuality.bluRay);
    expect(applied, [400]);
  });
  test('handoff, account replacement and an explicit route change retire all in-flight results', () async {
    for (final replacement in [(2, 1), (2, 2), null]) {
      final pending = refresh(LiveQuality.origin);
      owner = replacement;
      respond(LiveQuality.origin);
      await pending;
    }
    await refresh(LiveQuality.smooth);
    expect(waiting, hasLength(1));
    owner = (3, 2);
    final pending = refresh(LiveQuality.origin);
    tuning.cancel();
    respond(LiveQuality.origin);
    await pending;
    expect(applied, isEmpty);
  });
  test('the owner can change during decoder initialization', () async {
    final started = Completer<void>();
    final loading = Completer<void>();
    final pending = tuning.refresh(
      choose: LiveQuality.origin,
      apply: (res, current) async {
        expect(current(), isTrue);
        started.complete();
        await loading.future;
        expect(current(), isFalse);
      },
    );
    respond(LiveQuality.origin);
    await started.future;
    owner = null;
    loading.complete();
    await pending;
  });
}
