import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/data.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/item.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';

void main() {
  FansMedalItem item(int id) => FansMedalItem.fromJson({
    'uinfo_medal': {'id': id},
    'medal': {'wearing_status': id == 1 ? 1 : 0},
    'anchor_info': {'nick_name': 'member'},
  });
  test(
    'a refresh and another page both resolve a confirmed selection by ID',
    () async {
      final receipt = Completer<LoadingState<void>>();
      final writes = <int?>[];
      final session = MedalSession(
        current: () => true,
        wear: (id) {
          writes.add(id);
          return receipt.future;
        },
      );
      final delayed = Completer<LoadingState<FansMedalData>>();
      final first = FansMedalController(
        session: session,
        load: (_) async => Success(FansMedalData(list: [item(1), item(2)])),
      )..start();
      final second = FansMedalController(
        session: session,
        load: (_) => delayed.future,
      )..start();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await first.queryData();
      final target = first.loadingState.value.data!.last;
      final write = first.toggle(target);
      expect(await first.toggle(target), isFalse);
      await first.onRefresh();
      receipt.complete(const Success(null));
      expect(await write, isTrue);
      delayed.complete(Success(FansMedalData(list: [item(1), item(2)])));
      await second.queryData();
      expect(writes, [2]);
      expect(target.medal.wearingStatus, 0);
      for (final panel in [first, second]) {
        expect(
          panel.loadingState.value.data!.map(
            (item) => item.medal.wearingStatus,
          ),
          [0, 1],
        );
      }
      first.dispose();
      expect(await second.toggle(second.loadingState.value.data!.last), isTrue);
      expect(first.loadingState.value.data!.last.medal.wearingStatus, 1);
      expect(second.loadingState.value.data!.last.medal.wearingStatus, 0);
      expect(writes, [2, null]);
    },
  );
}
