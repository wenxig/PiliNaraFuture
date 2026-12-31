import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/video/first_frame.dart';

void main() {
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
