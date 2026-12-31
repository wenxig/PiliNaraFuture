import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/video/end_screen_state.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/video_end_screen.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  test('fullscreen exit consumes completion until playback restarts', () async {
    final state = EndScreenState();
    final fullscreen = signal(true);
    void finish() => state.complete(
      fullscreen: fullscreen,
      repeat: .pause,
      stayedPaused: true,
    );
    finish();
    expect(state.visible.value, isTrue);
    fullscreen.value = false;
    await Future<void>.delayed(Duration.zero);
    expect(state.visible.value, isFalse);
    fullscreen.value = true;
    finish();
    expect(state.visible.value, isFalse);
    state.reset();
    finish();
    expect(state.visible.value, isTrue);
    state.reset();
    expect(state.visible.value, isFalse);
  });

  test('only fullscreen pause and exhausted sequential playback qualify', () {
    for (final mode in PlayRepeat.values) {
      for (final fullscreen in [false, true]) {
        for (final paused in [false, true]) {
          final state = EndScreenState()
            ..complete(
              fullscreen: signal(fullscreen),
              repeat: mode,
              stayedPaused: paused,
            );
          expect(
            state.visible.value,
            fullscreen &&
                paused &&
                (mode == PlayRepeat.pause || mode == PlayRepeat.listOrder),
          );
          state.dismiss();
        }
      }
    }
  });

  for (final size in [const Size(780, 360), const Size(360, 780)]) {
    testWidgets('end screen selection and exit at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var exited = false;
      var dismissed = false;
      HotVideoItemModel? selected;
      final items = List.generate(
        8,
        (i) => HotVideoItemModel.fromJson({
          'title': '视频 $i',
          'duration': 90,
          'owner': {'name': '作者 $i'},
          'stat': {'view': 135, 'danmaku': 10},
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EndScreenLayout(
              onExit: () => exited = true,
              onDismiss: () => dismissed = true,
              author: const Text('UP'),
              actions: const Text('重播'),
              items: items,
              onSelect: (item) => selected = item,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('作者 0'), findsOneWidget);
      await tester.tap(find.text('视频 0'));
      expect(selected, same(items.first));
      await tester.drag(find.byType(ListView), const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(dismissed, isTrue);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      expect(exited, isTrue);
    });
  }
}
