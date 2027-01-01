import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/player/application/seek_preview.dart';
import 'package:pilinarafuture/features/player/domain/speed_lock_hint.dart';
import 'package:pilinarafuture/features/player/presentation/hints.dart';
import 'package:pilinarafuture/features/player/presentation/seek_hint.dart';
import 'package:pilinarafuture/models_new/video/video_shot/data.dart';
import 'package:pilinarafuture/state/signals.dart';

VideoShotData _sheet({String url = 'one', int columns = 3}) =>
    VideoShotData.fromJson({
      'image': ['https://fixture/$url', 'https://fixture/two'],
      'img_x_len': columns,
      'img_y_len': 2,
      'index': [0, 10, 30, 20, 40, 50, 60, 70, 80],
    });

Future<void> _settle() => Future<void>.delayed(Duration.zero);

Future<MemoryImage> _image() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var i = 0; i < 6; i++) {
    canvas.drawRect(
      Rect.fromLTWH(40.0 * (i % 3), 20.0 * (i ~/ 3), 40, 20),
      Paint()..color = Color.fromARGB(255, 40 * i, 50, 80),
    );
  }
  final picture = recorder.endRecording();
  final source = await picture.toImage(120, 40);
  picture.dispose();
  final bytes = await source.toByteData(format: ui.ImageByteFormat.png);
  source.dispose();
  return MemoryImage(bytes!.buffer.asUint8List());
}

void main() {
  const first = (bvid: 'a', cid: 1);
  const second = (bvid: 'b', cid: 2);
  test(
    'rectangular sheets use columns for row stride and roll over at capacity',
    () {
      final sheet = _sheet();
      for (final (second, page, x, y) in [
        (-1, 'one', 0, 0),
        (19, 'one', 0, 0),
        (20, 'one', 1, 0),
        (39, 'one', 2, 0),
        (40, 'one', 0, 1),
        (60, 'one', 2, 1),
        (70, 'two', 0, 0),
        (999, 'two', 1, 0),
      ]) {
        final tile = sheet.at(second);
        expect(
          (tile.url, tile.column, tile.row),
          ('https://fixture/$page', x, y),
        );
      }
      expect(() => _sheet(columns: 0), throwsFormatException);
    },
  );

  test('prefetch shares one read, follows the latest seek and hides without refetching', () async {
    final pending = Completer<LoadingState<VideoShotData>>();
    var reads = 0;
    final preview =
        SeekPreview((_) {
            reads++;
            return pending.future;
          })
          ..prepare(first)
          ..show(first, 7)
          ..show(first, 60);
    expect(preview.frame.value, isA<Loading>());
    pending.complete(Success(_sheet()));
    await _settle();
    expect(preview.frame.value!.data, _sheet().at(60));
    preview.hide();
    expect(preview.frame.value, isNull);
    preview.show(first, 20);
    expect(preview.frame.value!.data, _sheet().at(20));
    expect(reads, 1);
  });

  test('returning to the same source cannot revive an earlier read', () async {
    final reads = <Completer<LoadingState<VideoShotData>>>[];
    final preview =
        SeekPreview((_) {
            final request = Completer<LoadingState<VideoShotData>>();
            reads.add(request);
            return request.future;
          })
          ..show(first, 0)
          ..show(second, 0)
          ..show(first, 0);
    reads[2].complete(Success(_sheet(url: 'latest')));
    reads[0].complete(Success(_sheet(url: 'old')));
    reads[1].completeError(StateError('stale'));
    await _settle();
    expect(preview.frame.value!.data.url, endsWith('/latest'));
    preview
      ..show(second, 20)
      ..clear();
    reads.last.complete(Success(_sheet()));
    await _settle();
    expect(preview.frame.value, isNull);
  });

  test('an unavailable preview only retries on another gesture', () async {
    var count = 0;
    final preview = SeekPreview((_) async {
      count++;
      return count == 1 ? const Failure(null) : Success(_sheet());
    })..show(first, 0);
    await _settle();
    for (var i = 1; i < 200; i++) {
      preview.show(first, i);
    }
    expect(count, 1);
    expect(preview.frame.value, isNull);
    preview
      ..hide()
      ..show(first, 20);
    await _settle();
    expect(preview.frame.value!.data, _sheet().at(20));
  });

  testWidgets(
    'a 3 by 2 sheet paints the selected tile, including the last row',
    (tester) async {
      final provider = (await tester.runAsync(_image))!;
      final surface = GlobalKey();
      final tile = _sheet();
      Future<void> render(int seconds) => tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: surface,
              child: PreviewImage(
                tile: tile.at(seconds),
                image: provider,
                height: 60,
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(MaterialApp(home: SizedBox(key: surface)));
      await tester.runAsync(
        () => precacheImage(provider, surface.currentContext!),
      );
      for (var cell = 0; cell < 6; cell++) {
        await render((cell + 1) * 10);
        await tester.pump();
        final boundary =
            surface.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        expect(boundary.size, const Size(120, 60));
        final red = await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = (await image.toByteData())!;
          image.dispose();
          const pixel = (120 * 30 + 60) * 4;
          expect(bytes.getUint8(pixel + 3), 255);
          return bytes.getUint8(pixel);
        });
        expect(red, closeTo(40 * cell, 1));
      }
    },
  );

  testWidgets('decoded desktop tiles and the time share a clamped anchor', (
    tester,
  ) async {
    final provider = (await tester.runAsync(_image))!;
    final surface = GlobalKey();
    await tester.pumpWidget(MaterialApp(home: SizedBox(key: surface)));
    await tester.runAsync(
      () => precacheImage(provider, surface.currentContext!),
    );
    final preview = signal<LoadingState<PreviewTile>?>(
      Success(_sheet().at(50)),
    );
    final time = signal<SeekTime?>((seconds: 50, total: 90, anchor: 0));
    const key = ValueKey('container');
    Future<void> size(double width, double height) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              key: key,
              width: width,
              height: height,
              child: SeekHint(
                fullscreen: true,
                largePreview: true,
                readTime: () => time.value,
                preview: preview,
                image: (_) => provider,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await size(520, 305);
    final box = tester.getRect(find.byKey(key));
    for (final anchor in [0.0, .5, 1.0]) {
      time.value = (seconds: 50, total: 90, anchor: anchor);
      await tester.pump();
      final tile = tester.getRect(find.byType(PreviewImage));
      final label = tester.getRect(find.byType(HintPill));
      expect(tile.size, const Size(216, 108));
      expect(tile.center.dx, closeTo(label.center.dx, .01));
      expect(
        tile.left,
        closeTo(box.left + 12 + anchor * (box.width - 24 - tile.width), .01),
      );
      expect(tile.bottom, lessThan(label.top));
    }
    time.value = (seconds: 50, total: 90, anchor: null);
    await size(270, 148);
    final small = tester.getRect(find.byKey(key));
    final tile = tester.getRect(find.byType(PreviewImage));
    expect(tile.top, greaterThan(tester.getRect(find.byType(HintPill)).bottom));
    expect(tile.bottom, lessThanOrEqualTo(small.bottom));
    expect(tile.center.dx, closeTo(small.center.dx, .01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('volume shows mute and amplification without clipping', (
    tester,
  ) async {
    final visible = signal(true);
    final level = signal(0.0);
    await tester.pumpWidget(
      MaterialApp(
        home: LevelHint(visible: visible, level: level),
      ),
    );
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    level.value = 1.45;
    await tester.pump();
    expect(find.byIcon(Icons.volume_up), findsOneWidget);
    expect(find.text('145%'), findsOneWidget);
    visible.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(HintPill), findsNothing);
  });

  testWidgets(
    'hidden hints drop subscriptions, freeze exits and reverse without jumps',
    (tester) async {
      final visible = signal(false);
      final level = signal(.4);
      var reads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: PlayerHint(
              read: () {
                if (!visible.value) return null;
                reads++;
                return Text('${level.value}');
              },
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        level.value = i / 10;
        await tester.pump();
      }
      expect(reads, 0);
      visible.value = true;
      await tester.pumpAndSettle();
      expect(find.text('0.9'), findsOneWidget);
      visible.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      level.value = .6;
      await tester.pump();
      expect(find.text('0.9'), findsOneWidget);
      expect(reads, 1);
      visible.value = true;
      await tester.pump();
      expect(find.text('0.6'), findsOneWidget);
      await tester.pumpAndSettle();
      visible.value = false;
      await tester.pumpAndSettle();
      expect(find.text('0.6'), findsNothing);
      final count = reads;
      level.value = .3;
      await tester.pump();
      expect(reads, count);
    },
  );

  testWidgets('reduced motion stops the hint and preview tickers immediately', (
    tester,
  ) async {
    final hint = signal(SpeedLockHint.swipeUpToLock);
    final preview = signal<LoadingState<PreviewTile>?>(LoadingState.loading());
    final time = signal<SeekTime?>((seconds: 1, total: 62, anchor: 0));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: SizedBox(
              width: 350,
              height: 190,
              child: Stack(
                children: [
                  SpeedHint(hint: hint, speed: () => 2, fullscreen: false),
                  Positioned.fill(
                    child: SeekHint(
                      fullscreen: true,
                      largePreview: true,
                      readTime: () => time.value,
                      preview: preview,
                      image: (_) => throw StateError('no data'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('上滑锁定2.0x播放'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
    hint.value = SpeedLockHint.none;
    time.value = null;
    preview.value = null;
    await tester.pump();
    expect(find.byType(HintPill), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
