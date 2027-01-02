import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/live_emote/controller.dart';

void main() {
  test(
    'a second composer in the same room owns its own emote read and retry',
    () async {
      final calls = <Completer<LoadingState<EmotePacks>>>[];
      Future<LoadingState<EmotePacks>> load({required int roomId}) {
        expect(roomId, 42);
        calls.add(Completer<LoadingState<EmotePacks>>());
        return calls.last.future;
      }

      final first = LiveEmotePanelController(42, load: load)..start();
      final other = LiveEmotePanelController(42, load: load)..start();
      addTearDown(other.dispose);
      final initial = first.queryData();
      final retry = other.onReload();
      first.dispose();
      expect(calls, hasLength(3));
      calls.first.complete(const Failure('closed'));
      calls[1].complete(const Failure('stale'));
      calls.last.complete(const Success([]));
      await Future.wait([initial, retry]);
      expect(first.loadingState.peek(), isA<Loading>());
      expect(other.loadingState.peek().data, isEmpty);
    },
  );
}
