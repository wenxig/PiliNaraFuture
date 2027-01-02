import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/features/player/presentation/first_frame.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a still remains behind the video only during the fade, reduced=$reduced',
      (t) async {
        final surface = GlobalKey();
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: EntryFade(
                placeholder: const Text('still'),
                child: Text('video', key: surface),
              ),
            ),
          ),
        );
        final initial = surface.currentContext;
        expect(initial, isNotNull);
        expect(find.text('still'), reduced ? findsNothing : findsOneWidget);
        await t.pumpAndSettle();
        expect(find.text('still'), findsNothing);
        expect(surface.currentContext, same(initial));
      },
    );

    testWidgets('cover fades over the first frame once, reduced=$reduced', (
      t,
    ) async {
      final frame = FirstFrame();
      addTearDown(frame.dispose);
      final key = GlobalKey();
      Widget scene(bool player) {
        final cover = FirstFrameCover(
          key: key,
          frame: frame,
          child: const Text('cover'),
        );
        return MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: player
                ? Stack(
                    children: [
                      const Text('video'),
                      Positioned.fill(child: cover),
                    ],
                  )
                : cover,
          ),
        );
      }

      await t.pumpWidget(scene(false));
      expect(find.text('cover'), findsOneWidget);
      frame.finish();
      await t.pumpWidget(scene(true));
      expect(find.text('video'), findsOneWidget);
      if (!reduced) {
        expect(
          t.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
          1,
        );
        await t.pump(const Duration(milliseconds: 80));
        expect(
          t.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
          inExclusiveRange(0, 1),
        );
        await t.pumpAndSettle();
      }
      expect(find.text('cover'), findsNothing);
      await t.pumpWidget(scene(true));
      expect(find.text('cover'), findsNothing);
    });
  }

  test(
    'a failed texture releases the cover without publishing a preview',
    () async {
      final gate = FirstFrame();
      final output = ChangeNotifier();
      addTearDown(output.dispose);
      addTearDown(gate.dispose);
      final terminal = Completer<bool>();
      gate.addListener(() => terminal.complete(gate.rendered));
      gate.watch(
        rendered: Future.error(StateError('decoder failed')),
        output: output,
        sizes: const Stream.empty(),
        hasPicture: () => true,
      );
      expect(await terminal.future, isFalse);
      expect(gate.value, isTrue);
    },
  );

  testWidgets('cover survives an idle texture and leaves only once', (t) async {
    final gate = FirstFrame();
    final output = ValueNotifier<double>(1);
    final sizes = StreamController<(int, int)>.broadcast();
    final rendered = Completer<void>();
    var width = 0;
    gate.watch(
      rendered: rendered.future,
      output: output,
      sizes: sizes.stream,
      hasPicture: () => output.value > 1 && width > 0,
    );
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder(
          valueListenable: gate,
          builder: (_, ready, _) => Text(ready ? 'picture' : 'cover'),
        ),
      ),
    );
    expect(find.text('cover'), findsOneWidget);
    rendered.complete();
    await t.pump();
    expect(find.text('cover'), findsOneWidget);
    output.value = 1280;
    await t.pump();
    expect(find.text('cover'), findsOneWidget);
    width = 1280;
    sizes.add((1280, 720));
    await t.pump(); // Deliver the async size event before painting the frame.
    expect(gate.value, isTrue);
    expect(gate.rendered, isTrue);
    gate.finish();
    expect(gate.rendered, isTrue);
    await t.pump();
    expect(find.text('picture'), findsOneWidget);
    expect(sizes.hasListener, isFalse);
    output.value = 1;
    await t.pump();
    expect(find.text('picture'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    gate.dispose();
    output.dispose();
    await sizes.close();
  });

  test(
    'late signals after replacement or disposal cannot hide the cover',
    () async {
      final gate = FirstFrame();
      final old = Completer<void>();
      final current = Completer<void>();
      final output = ChangeNotifier();
      for (final signal in [old, current]) {
        gate.watch(
          rendered: signal.future,
          output: output,
          sizes: const Stream.empty(),
          hasPicture: () => true,
        );
      }
      old.complete();
      await old.future;
      expect(gate.value, isFalse);
      gate.dispose();
      output.dispose();
      current.complete();
      await current.future;
    },
  );
}
