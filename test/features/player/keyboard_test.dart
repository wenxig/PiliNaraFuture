import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/application/key_hold.dart';
import 'package:pilinarafuture/features/player/presentation/keyboard.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Decoder extends Fake implements Player {}

class _Player extends Fake implements PlPlayerController {
  @override
  final keyHold = PlayerKeyHold();
  @override
  bool isLive = false;
  @override
  bool editingFullscreenLayout = false;
  @override
  final videoPlayerController = _Decoder();
  @override
  final position = signal(50);
  @override
  final seekPosition = signal(0);
  @override
  final isSeeking = signal(false);
  @override
  final Signal<double> volume = signal(.5);
  @override
  double get maxVolume => 1;
  @override
  final longPressStatus = signal(false);
  @override
  Duration get fastForwardDuration => const Duration(seconds: 9);
  final actions = <String>[];

  @override
  Future<void> setVolume(double value, {bool showIndicator = true}) async {
    volume.value = value;
    actions.add('volume');
  }

  @override
  void hidePreviewIfNeeded() {}

  @override
  void multiBackwardStart() {
    isSeeking.value = true;
    seekPosition.value -= 5;
  }

  @override
  void multiBackwardEnd() {
    isSeeking.value = false;
    actions.add('seek');
  }

  @override
  Future<void> setLongPressStatus(bool val, {bool isCancel = false}) async {
    longPressStatus.value = val;
    actions.add(
      val
          ? 'speed'
          : isCancel
          ? 'cancel'
          : 'release',
    );
  }

  @override
  void onForward(Duration duration) => actions.add('forward');
}

class _Reaction extends Fake implements TripleInput {
  bool active = false;
  int likes = 0;
  @override
  void start() => active = true;
  @override
  void end([bool tap = false]) {
    if (tap && active) likes++;
    active = false;
  }
}

void main() {
  const wait = Duration(milliseconds: 220);
  late _Player player;
  late _Reaction reaction;
  late FocusNode other;

  setUp(() {
    player = _Player();
    reaction = _Reaction();
    other = FocusNode();
  });
  tearDown(() => other.dispose());

  Widget content() => Directionality(
    textDirection: TextDirection.ltr,
    child: FeatureScope<TripleInput>(
      value: reaction,
      child: Column(
        children: [
          PlayerFocus(
            plPlayerController: player,
            onSendDanmaku: () => player.actions.add('send'),
            onRefresh: () => player.actions.add('refresh'),
            shortcuts: (
              coin: (_) => player.actions.add('coin'),
              favorite: () => player.actions.add('favorite'),
              watchLater: () => player.actions.add('later'),
              follow: (_) => player.actions.add('follow'),
              previous: () {
                player.actions.add('previous');
                return true;
              },
              next: () {
                player.actions.add('next');
                return true;
              },
            ),
            child: const SizedBox(),
          ),
          Focus(focusNode: other, child: const SizedBox()),
        ],
      ),
    ),
  );

  testWidgets(
    'a tap advances once, a hold restores speed, losing focus cancels it',
    (tester) async {
      await tester.pumpWidget(content());
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(wait);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(wait);
      other.requestFocus();
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      expect(player.actions, [
        'forward',
        'speed',
        'release',
        'speed',
        'cancel',
      ]);
      expect(player.longPressStatus.value, isFalse);
    },
  );

  testWidgets(
    'a delayed release cannot stop a later key or commit interrupted rewind',
    (tester) async {
      await tester.pumpWidget(content());
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(wait);
      expect(player.seekPosition.value, 45);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
      expect(player.isSeeking.value, isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(wait);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump(wait);
      expect(player.actions, ['volume', 'volume']);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(player.actions.last, 'seek');
    },
  );

  testWidgets(
    'source reset, controller replacement and disposal retire key timers',
    (tester) async {
      await tester.pumpWidget(content());
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      player.keyHold.reset();
      await tester.pump(wait);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      expect(player.actions, isEmpty);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
      final old = player;
      player = _Player();
      await tester.pumpWidget(content());
      await tester.pump(wait);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
      expect(old.actions, ['volume']);
      expect(player.actions, isEmpty);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(wait);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
      expect(player.actions, ['volume']);
    },
  );

  testWidgets('interruption cancels a reaction and does not commit a like', (
    tester,
  ) async {
    await tester.pumpWidget(content());
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(reaction.likes, 1);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
    expect(reaction.active, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(wait);
    expect(reaction.active, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
    expect(reaction.likes, 1);
  });

  testWidgets(
    'video commands stay optional and do not run in live rooms or the editor',
    (tester) async {
      await tester.pumpWidget(content());
      for (final key in <LogicalKeyboardKey>[
        .keyW,
        .keyE,
        .keyV,
        .keyT,
        .keyG,
        .bracketLeft,
        .bracketRight,
        .enter,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(player.actions, [
        'coin',
        'favorite',
        'later',
        'later',
        'follow',
        'previous',
        'next',
        'send',
      ]);
      player.actions.clear();
      player.isLive = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      player.editingFullscreenLayout = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      expect(player.actions, ['refresh']);
    },
  );

  test('a previous focus owner cannot cancel or release its replacement', () {
    final hold = PlayerKeyHold();
    final a = Object();
    final b = Object();
    final ends = <KeyEnd>[];
    hold
      ..begin(a, .keyQ, end: ends.add)
      ..begin(b, .keyQ, end: ends.add)
      ..cancel(a)
      ..release(a, .keyQ);
    expect(ends, [KeyEnd.interrupted]);
    hold.release(b, .keyQ);
    expect(ends, [KeyEnd.interrupted, KeyEnd.released]);
  });
}
