import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';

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
  });
}
