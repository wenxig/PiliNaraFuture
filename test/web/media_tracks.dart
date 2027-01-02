import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'package:pilinarafuture/features/subtitles/presentation/surface.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video_web.dart'
    as output;

// A second of silence gives the browser a local, seekable media timeline.
String _emptyAudio() {
  const size = 8000;
  final data = Uint8List(44 + size)..fillRange(44, 44 + size, 128);
  void name(int offset, String name) => data.setAll(offset, name.codeUnits);
  name(0, 'RIFF');
  name(8, 'WAVEfmt ');
  name(36, 'data');
  ByteData.sublistView(data)
    ..setUint32(4, size + 36, Endian.little)
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, size, Endian.little)
    ..setUint32(28, size, Endian.little)
    ..setUint16(32, 1, Endian.little)
    ..setUint16(34, 8, Endian.little)
    ..setUint32(40, size, Endian.little);
  return Uri.dataFromBytes(data, mimeType: 'audio/wav').toString();
}

void registerMediaTests() {
  test(
    'a paused browser source reports its timeline, seeks and resets',
    () async {
      final player = await Player.create();
      addTearDown(player.dispose);
      final metadata = player.stream.duration.firstWhere(
        (d) => d > Duration.zero,
      );
      await player.open(Media(_emptyAudio()), play: false);
      expect(
        await metadata.timeout(const Duration(seconds: 8)),
        const Duration(seconds: 1),
      );
      expect(player.video.paused, isTrue);
      final tick = player.stream.position.firstWhere((p) => p > Duration.zero);
      await player.seek(const Duration(milliseconds: 450));
      expect(
        (await tick.timeout(const Duration(seconds: 8))).inMilliseconds,
        closeTo(450, 3),
      );
      await player.stop();
      expect(player.state.duration, Duration.zero);
      expect(player.state.position, Duration.zero);
      expect(player.state.width, 0);
      expect(player.state.height, 0);
    },
  );

  test('browser tracks preserve VTT and both streams share volume', () async {
    final player = await Player.create();
    addTearDown(player.dispose);
    await player.setVolume(35);
    expect(player.video.volume, 0.35);
    expect(player.audio.volume, 0.35);
    const text = 'WEBVTT\n\n00:00:00.000 --> 00:00:02.000\n字幕\n';
    const track = SubtitleTrack('memory://$text', null, null, uri: true);
    await player.setSubtitleTrack(track);
    await player.setSecondarySubtitleTrack(track);
    expect(player.video.children.length, 2);
    final src = (player.video.firstElementChild as web.HTMLTrackElement).src;
    expect(Uri.parse(src).data!.contentAsString(), text);
    await player.setSubtitleTrack(SubtitleTrack.no());
    expect(player.video.children.length, 1);
    await player.stop();
    expect(player.video.children, isEmpty);
    expect(player.state.subtitle.isEmpty, isTrue);
  });

  test('an overlapping browser open keeps only the last source and speed and clears the output on stop', () async {
    final player = await Player.create();
    addTearDown(player.dispose);
    player.state
      ..width = 720
      ..height = 405
      ..subtitle = const Subtitle.raw('old', 'stale')
      ..playing = true
      ..buffering = true;
    final screen = await output.VideoController.create(player);
    expect(screen.rect.value?.width, 720);
    await player.setRate(1.25);
    final source = _emptyAudio();
    final ready = player.stream.duration.firstWhere((d) => d > Duration.zero);
    await Future.wait([
      player.open(
        Media(source, start: const Duration(milliseconds: 310)),
        play: false,
      ),
      player.open(Media(source, extras: {'audio': source}), play: false),
    ]);
    await ready.timeout(const Duration(seconds: 8));
    expect(player.current, hasLength(1));
    expect(player.current.single.start, isNull);
    expect(player.current.single.extras?['audio'], source);
    expect(player.state.playlist.medias, hasLength(1));
    expect(screen.rect.value, isNull);
    expect(player.state.subtitle.isEmpty, isTrue);
    expect(player.state.playing, isFalse);
    expect(player.state.buffering, isFalse);
    for (final element in <web.HTMLMediaElement>[player.video, player.audio]) {
      expect(element.playbackRate, 1.25);
      expect(element.paused, isTrue);
    }
    await player.seek(const Duration(milliseconds: 610));
    expect(player.video.currentTime, closeTo(.61, .01));
    expect(player.audio.currentTime, closeTo(.61, .01));
    await player.stop();
    expect(player.state.playlist.medias, isEmpty);
    expect(player.current, isEmpty);
    await player.dispose();
    await expectLater(
      player.open(Media(source), play: false),
      throwsStateError,
    );
  });

  testWidgets(
    'browser captions follow the new player and the pointer, cancellation restores the padding',
    (tester) async {
      final old = await Player.create();
      final next = await Player.create();
      addTearDown(old.dispose);
      addTearDown(next.dispose);
      old.state.subtitle = const Subtitle.raw('previous');
      next.state.subtitle = const Subtitle.raw('primary', 'secondary');
      final first = await output.VideoController.create(old);
      final second = await output.VideoController.create(next);
      final saved = <EdgeInsets>[];
      Widget host(
        output.VideoController controller, {
        bool visible = true,
        bool reduced = false,
      }) => Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: SubtitleSurface(
            player: controller.player,
            configuration: CaptionStyle(visible: visible),
            enableDragSubtitle: true,
            onUpdatePadding: saved.add,
          ),
        ),
      );
      await tester.pumpWidget(host(first));
      expect(find.text('previous'), findsOneWidget);
      await tester.pumpWidget(host(second));
      await old.setSubtitleTrack(SubtitleTrack.no());
      await tester.pump();
      expect(find.text('previous'), findsNothing);
      expect(find.text('secondary'), findsOneWidget);

      final caption = find.text('primary');
      double y() => tester.getCenter(caption).dy;
      final origin = y();
      for (final cancel in [true, false]) {
        final gesture = await tester.startGesture(tester.getCenter(caption));
        await gesture.moveBy(const Offset(0, -32));
        await tester.pump();
        final from = y();
        await gesture.moveBy(const Offset(0, -40));
        await tester.pump();
        expect(y(), closeTo(from - 40, .1));
        if (cancel) {
          await gesture.cancel();
          await tester.pumpAndSettle();
          expect(saved, isEmpty);
          expect(y(), origin);
        } else {
          await gesture.up();
          await tester.pumpAndSettle();
          expect(saved.single.bottom, closeTo(24 + origin - y(), .1));
        }
      }
      await tester.pumpWidget(host(second, visible: false));
      expect(find.text('primary'), findsNothing);
      await next.setSecondarySubtitleTrack(SubtitleTrack.no());
      await tester.pumpWidget(host(second, reduced: true));
      expect(find.text('primary'), findsOneWidget);
      expect(find.text('secondary'), findsNothing);
      await next.stop();
      await tester.pump();
      expect(find.text('primary'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
