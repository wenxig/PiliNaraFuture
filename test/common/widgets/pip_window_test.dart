import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Player extends Fake implements PlPlayerController {
  final status = signal(PlayerStatus.paused);
  @override
  final position = signal(40);
  @override
  PlayerStatus get playerStatus => status.value;
  @override
  Future<void> seekTo(Duration target, {bool userInitiated = true}) async =>
      position.value = target.inSeconds;
  @override
  Future<void> play({
    bool userInitiated = false,
    bool repeat = false,
    bool hideControls = true,
  }) async => status.value = PlayerStatus.playing;
  @override
  Future<void> pause({bool notify = true, bool isInterrupt = false}) async =>
      status.value = PlayerStatus.paused;
}

void main() {
  for (final live in [false, true]) {
    testWidgets(
      '${live ? "live" : "video"} mini-player controls and native transition',
      (tester) async {
        final transition = PipTransitionCoordinator()..beginEnter();
        final player = _Player();
        final native = signal(false);
        final refresh = Completer<void>();
        var refreshCount = 0;
        var closed = false;
        var restored = false;
        var disposed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Stack(
                children: [
                  PipWindow(
                    transition: transition,
                    isVertical: false,
                    nativePip: native,
                    player: () => player,
                    onClose: () => closed = true,
                    onTapToReturn: () => restored = true,
                    onDispose: () => disposed = true,
                    onRefresh: live
                        ? () {
                            refreshCount++;
                            return refresh.future;
                          }
                        : null,
                    videoPlayerBuilder: (native, _, _) =>
                        SizedBox.expand(key: ValueKey(native)),
                  ),
                ],
              ),
            ),
          ),
        );
        final surface = find.byKey(const ValueKey(false));
        final initialSize = tester.getSize(surface);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(surface));
        await tester.pump();
        await tester.tap(find.byIcon(Icons.play_arrow));
        await tester.pump();
        expect(player.playerStatus, PlayerStatus.playing);
        await tester.tap(find.byIcon(Icons.pause));
        await tester.pump();
        expect(player.playerStatus, PlayerStatus.paused);
        if (live) {
          expect(find.byIcon(Icons.replay_10), findsNothing);
          await tester.tap(find.byIcon(Icons.refresh));
          await tester.tap(find.byIcon(Icons.refresh));
          expect(refreshCount, 1);
          refresh.complete();
        } else {
          await tester.tap(find.byIcon(Icons.replay_10));
          expect(player.position.value, 30);
          await tester.tap(find.byIcon(Icons.forward_10));
          expect(player.position.value, 40);
        }
        native.value = true;
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byKey(const ValueKey(true))).width,
          greaterThan(initialSize.width),
        );
        native.value = false;
        await tester.pumpAndSettle();
        expect(tester.getSize(surface), initialSize);
        await tester.tap(find.byIcon(Icons.open_in_full));
        expect(restored, isTrue);
        await tester.tap(find.byIcon(Icons.close));
        expect(closed, isFalse);
        await tester.pumpAndSettle();
        expect(closed, isTrue);
        await tester.pumpWidget(const SizedBox());
        expect(disposed, isTrue);
        await mouse.removePointer();
        transition.dispose();
      },
    );
  }
}
