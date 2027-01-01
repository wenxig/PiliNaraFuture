import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/data/merge/client.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

import 'media_tracks_stub.dart'
    if (dart.library.js_interop) 'media_tracks.dart';

void main() {
  registerMediaTests();
  test('worker merges duplicates without changing cached elements', () async {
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
