import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';
import 'package:web/web.dart' as web;

void registerMediaTests() {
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
