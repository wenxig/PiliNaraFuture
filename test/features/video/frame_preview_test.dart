import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/png.dart';
import 'package:pilinarafuture/features/video/presentation/frame_preview.dart';

ui.Image frame() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const Color(0xffcc00ff), .src);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(40, 20);
  picture.dispose();
  return image;
}

void main() {
  late FramePreview preview;
  late BuildContext host;
  late List<({ui.Image frame, bool disposed})> files;
  late List<String> messages;
  final player = Object();

  Future<void> mount(WidgetTester tester) async {
    preview = FramePreview();
    files = [];
    messages = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            host = context;
            return const Scaffold(body: Text('player'));
          },
        ),
      ),
    );
  }

  Future<void> show(
    Future<ui.Image?> Function() getFrame, {
    bool Function()? active,
  }) => preview.show(
    host,
    owner: player,
    current: active ?? () => true,
    capture: getFrame,
    save: (image) async {
      files.add((frame: image, disposed: image.debugDisposed));
    },
    notify: messages.add,
  );

  testWidgets(
    'a failed or cancelled capture unlocks the button and disposes native frames',
    (tester) async {
      await mount(tester);
      await show(() => throw StateError('failed'));
      expect(messages.length, 2);
      final image = frame();
      final pending = show(() async => image);
      await tester.pumpAndSettle();
      expect(find.byType(RawImage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(image.debugDisposed, isFalse);
      await tester.pumpAndSettle();
      await pending;
      expect(files, isEmpty);
      expect(image.debugDisposed, isTrue);
    },
  );

  testWidgets('the active source and active route both own the preview', (
    tester,
  ) async {
    await mount(tester);
    final pending = Completer<ui.Image?>();
    var active = true;
    final work = show(() => pending.future, active: () => active);
    expect(show(() => throw StateError('duplicate')), same(work));
    final image = frame();
    active = false;
    pending.complete(image);
    await work;
    expect(image.debugDisposed, isTrue);
    final next = Completer<ui.Image?>();
    final shot = show(() => next.future);
    Navigator.of(host)
        .push(MaterialPageRoute<void>(builder: (_) => const Text('other')));
    await tester.pumpAndSettle();
    final second = frame();
    next.complete(second);
    await shot;
    expect(second.debugDisposed, isTrue);
    expect(find.text('other'), findsOneWidget);
    expect(files, isEmpty);
  });

  test(
    'native encoder returns PNG bytes without releasing its caller’s frame',
    () async {
      final image = frame();
      addTearDown(image.dispose);
      final data = await encodePng(image);
      expect(data!.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(image.debugDisposed, isFalse);
    },
  );

  test(
    'one-shot captures transfer ownership, absent frames need no encode',
    () async {
      final image = frame();
      expect(await encodePng(image, dispose: true), isNotEmpty);
      expect(image.debugDisposed, isTrue);
      expect(await encodePng(null, dispose: true), isNull);
    },
  );
  testWidgets(
    'a failed save releases only its own preview and allows a retry',
    (tester) async {
      await mount(tester);
      final image = frame();
      final work = preview.show(
        host,
        owner: player,
        current: () => true,
        capture: () async => image,
        save: (_) => throw StateError('Test failure'),
        notify: messages.add,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(RawImage));
      await tester.pumpAndSettle();
      await work;
      expect(image.debugDisposed, isTrue);
      expect(messages.length, 3);
      expect(find.text('player'), findsOneWidget);
      final second = show(() async => frame());
      await tester.pumpAndSettle();
      await tester.tap(find.byType(RawImage));
      await tester.pumpAndSettle();
      await second;
      expect(files.single.disposed, isFalse);
      expect(files.single.frame.debugDisposed, isTrue);
    },
  );

  for (final keyboard in [true, false]) {
    testWidgets(
      'one frame per confirmation even on repeated input, keyboard=$keyboard',
      (tester) async {
        await mount(tester);
        final image = frame();
        final work = show(() async => image);
        await tester.pumpAndSettle();
        if (keyboard) {
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
        } else {
          await tester.tap(find.byType(RawImage));
        }
        await tester.pumpAndSettle();
        await work;
        expect(files.single.frame, same(image));
        expect(files.single.disposed, isFalse);
        expect(messages.length, 2);
        expect(image.debugDisposed, isTrue);
        expect(find.text('player'), findsOneWidget);
      },
    );
  }
}
