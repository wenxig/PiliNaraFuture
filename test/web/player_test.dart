@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';
import 'package:pilinarafuture/utils/danmaku_merge/models.dart';
import 'package:pilinarafuture/utils/danmaku_merge/worker_client.dart';
import 'package:web/web.dart' as web;

void main() {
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

  test('browser merges duplicates without changing cached elements', () async {
    final worker = DanmakuMergeWorkerClient(dictionaryLoader: (_) async => '');
    addTearDown(worker.dispose);
    final raw = [
      for (var i = 1; i <= 2; i++)
        DanmakuElem(content: '测试', mode: 1, progress: i, idStr: '$i'),
    ];
    final merged = await worker.mergeSegment(
      segmentIndex: 0,
      config: const DanmakuMergeConfig(
        enabled: true,
        windowMs: 3000,
        maxDistance: 1,
        maxCosine: 80,
        representativePercent: 50,
        usePinyin: false,
        crossMode: false,
        skipSubtitle: true,
        skipAdvanced: true,
        skipBottom: true,
      ),
      currentSegment: raw,
      nextSegmentPrefix: [],
    );
    expect(merged.single.count, 2);
    expect(raw.first.count, 0);
  });
}
