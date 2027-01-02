import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/application/source.dart';
import 'package:pilinarafuture/features/audio/data/stream.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/app/playurl/v1.pb.dart'
    show VolumeInfo;

void main() {
  final selection = AudioTrack(oid: Int64(1), subId: [Int64(8)], itemType: 1);
  PlayInfo file(String value) => PlayInfo(
    playUrl: PlayURL(durl: [ResponseUrl(url: value)]),
  );
  LoadingState<ListenSource> resolve(
    Map<int, PlayInfo> data, {
    int quality = 25,
  }) => audioSource(
    PlayURLResp(
      playerInfo: data.entries.map((e) => MapEntry(Int64(e.key), e.value)),
    ),
    selection,
    quality,
    choose: (urls) => urls.first,
  );
  test('the selected part has priority over the first result and retains measured volume', () {
    final dash = PlayInfo(
      playDash: PlayDASH(
        audio: [
          DashItem(id: 10, baseUrl: 'low'),
          DashItem(id: 20, baseUrl: 'mid'),
          DashItem(id: 25, baseUrl: '', backupUrl: ['']),
          DashItem(id: 30, baseUrl: 'hi'),
        ],
      ),
      volume: VolumeInfo(measuredI: -12.25, targetTp: -1.5),
    );
    final tracks = {3: file('wrong'), 8: dash};
    final result = resolve(tracks).data;
    expect(result.url, 'mid');
    expect(result.volume?.measuredI, -12.25);
    expect(result.volume?.targetTp, -1.5);
    expect(resolve(tracks, quality: 1).data.url, 'low');
    expect(resolve(tracks, quality: 30).data.url, 'hi');
  });
  test('single legacy entries and backup URLs work without accidentally playing a different part', () {
    expect(resolve({7: file('legacy')}).data.url, 'legacy');
    expect(resolve({2: file('earlier'), 1: file('main')}).data.url, 'main');
    expect(resolve({2: file('earlier'), 4: file('later')}), isA<Failure>());
    final backup = PlayInfo(
      playUrl: PlayURL(
        durl: [
          ResponseUrl(url: '', backupUrl: ['', 'backup']),
        ],
      ),
    );
    expect(resolve({8: backup}).data.url, 'backup');
    expect(
      resolve({8: PlayInfo(message: 'not available')}),
      const Failure('not available', kind: FailureKind.unavailable),
    );
    expect(resolve({8: file('')}), isA<Failure>());
  });
}
