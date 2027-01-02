import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:pilinarafuture/features/subtitles/presentation/surface.dart';

class _Events extends Fake implements PlayerStream {
  final captions = StreamController<Subtitle>.broadcast(sync: true);
  @override
  Stream<Subtitle> get subtitle => captions.stream;
}

class _Decoder extends Fake implements PlatformPlayer {
  _Decoder(String initial) {
    state.subtitle = Subtitle.raw(initial);
    addTearDown(stream.captions.close);
  }
  @override
  final state = PlayerState();
  @override
  final _Events stream = _Events();
  void emit([String first = '', String second = '']) {
    stream.captions.add(state.subtitle = Subtitle.raw(first, second));
  }
}

void main() {
  late _Decoder player;
  late List<EdgeInsets> saved;
  setUp(() {
    player = _Decoder('Primary');
    saved = [];
  });

  Widget host({
    bool reduced = false,
    bool drag = true,
    bool visible = true,
    bool stroke = false,
    double bottom = 24,
    double height = 200,
    double width = 390,
    double side = 8,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(
        child: SizedBox(
          width: width,
          height: height,
          child: SubtitleSurface(
            player: player,
            configuration: CaptionStyle(
              visible: visible,
              padding: EdgeInsets.only(bottom: bottom, left: side, right: side),
              style: const TextStyle(fontSize: 18, height: 1.5),
              strokeStyle: stroke
                  ? const TextStyle(fontSize: 18, height: 1.5)
                  : null,
              secondaryStyle: const TextStyle(fontSize: 16, height: 1.5),
            ),
            enableDragSubtitle: drag,
            onUpdatePadding: saved.add,
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'a drag interrupts clearance and cancellation follows the latest control position',
    (t) async {
      await t.pumpWidget(host());
      final label = find.text('Primary');
      double y() => t.getCenter(label).dy;
      final normal = y();
      await t.pumpWidget(host(bottom: 70));
      await t.pump(const Duration(milliseconds: 20));
      final mid = y();
      expect(mid, inExclusiveRange(normal - 46, normal));
      final pointer = await t.startGesture(t.getCenter(label));
      await pointer.moveBy(const Offset(0, -25));
      await t.pump();
      expect(y(), closeTo(mid - 25, .01));
      await t.pumpWidget(host());
      await pointer.moveBy(const Offset(0, -10));
      await t.pump(const Duration(milliseconds: 120));
      expect(y(), closeTo(mid - 35, .01));
      await pointer.cancel();
      await t.pumpAndSettle();
      expect(saved, isEmpty);
      expect(y(), normal);
      await t.pumpWidget(host(bottom: 70, reduced: true));
      expect(y(), normal - 46);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'cancel on a second finger, text disappearing, source handoff, or disabled dragging',
    (t) async {
      await t.pumpWidget(host());
      final label = find.text('Primary');
      final normal = t.getCenter(label);
      for (final reason in ['finger', 'empty', 'handoff', 'disabled']) {
        final pointer = await t.startGesture(t.getCenter(label));
        await pointer.moveBy(const Offset(0, -33));
        await t.pump();
        expect(t.getCenter(label).dy, normal.dy - 33);
        switch (reason) {
          case 'finger':
            final other = await t.startGesture(t.getCenter(label));
            await other.up();
          case 'empty':
            player.emit();
            await t.pump();
            expect(label, findsNothing);
            player.emit('Primary');
          case 'handoff':
            final old = player;
            player = _Decoder('Primary');
            await t.pumpWidget(host());
            expect(old.stream.captions.hasListener, isFalse);
            old.emit('old');
          case 'disabled':
            await t.pumpWidget(host(drag: false));
        }
        await t.pump();
        await pointer.up();
        await t.pumpAndSettle();
        expect(saved, isEmpty, reason: reason);
        expect(t.getCenter(label), normal, reason: reason);
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(host(visible: false));
      expect(player.stream.captions.hasListener, isFalse);
      player.emit('Later');
      await t.pumpWidget(host());
      expect(find.text('Later'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      expect(player.stream.captions.hasListener, isFalse);
    },
  );

  testWidgets(
    'stroke does not double the spoken text and a completed drag commits once',
    (t) async {
      player.emit('Primary', 'Secondary');
      await t.pumpWidget(host(stroke: true));
      expect(find.text('Primary'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Primary'), findsOneWidget);
      expect(find.bySemanticsLabel('Secondary'), findsOneWidget);
      final second = find.text('Secondary');
      final pointer = await t.startGesture(t.getCenter(second));
      await pointer.moveBy(const Offset(0, -34));
      await t.pump();
      await pointer.moveBy(const Offset(0, -12));
      await t.pump();
      await pointer.up();
      expect(saved.single.bottom, 70);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'narrow windows constrain margins and let a drag start at the visible position',
    (t) async {
      final label = find.text('Primary');
      await t.pumpWidget(host(bottom: 200, side: 100, height: 100, width: 160));
      final frame = t.getRect(find.byType(SubtitleSurface));
      expect(t.getSize(label).width, greaterThan(0));
      expect(t.getTopLeft(label).dy, frame.top);
      final blocked = await t.startGesture(t.getCenter(label));
      await blocked.moveBy(const Offset(0, -25));
      await blocked.up();
      await t.pumpAndSettle();
      expect(saved, isEmpty);
      final pointer = await t.startGesture(t.getCenter(label));
      await pointer.moveBy(const Offset(0, 25));
      await t.pump();
      expect(t.getTopLeft(label).dy, closeTo(frame.top + 25, .01));
      await pointer.up();
      expect(
        saved.single.bottom,
        closeTo(frame.bottom - t.getBottomLeft(label).dy, .01),
      );
      expect(saved.single.left, 100);
      expect(saved.single.right, 100);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a short player fits long bilingual text without changing the saved offset',
    (t) async {
      const first =
          'A very long caption that wraps across several lines in a small view.';
      const second = '在狭窄的窗口里仍然要显示第二行字幕，不能超出边界。';
      player.emit(first, second);
      await t.pumpWidget(host(bottom: 200, height: 84, width: 200));
      final bounds = t.getRect(find.byType(SubtitleSurface));
      expect(
        t.getTopLeft(find.text(first)).dy,
        greaterThanOrEqualTo(bounds.top - .01),
      );
      expect(
        t.getBottomRight(find.text(second)).dy,
        lessThanOrEqualTo(bounds.bottom + .01),
      );
      expect(saved, isEmpty);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );
}
