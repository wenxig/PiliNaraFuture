import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/live/domain/variant.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/stream.dart';

void main() {
  Stream stream(
    String? protocol,
    String? format,
    String? codec, {
    int count = 2,
    String? file,
  }) => Stream.fromJson({
    'protocol_name': protocol,
    'format': [
      {
        'format_name': format,
        'codec': [
          {
            'codec_name': codec,
            'current_qn': 400,
            'accept_qn': [400, 250],
            'base_url': file ?? '/${codec ?? "other"}',
            'url_info': [
              for (var i = 0; i < count; i++)
                {'host': 'https://node$i', 'extra': '?i=$i'},
            ],
          },
        ],
      },
    ],
  }, null);

  final sources = [
    Stream(format: []),
    stream('http_stream', 'flv', 'avc', count: 0),
    stream('http_stream', 'flv', 'avc'),
    stream('http_hls', 'fmp4', 'av1'),
    stream('http_hls', 'ts', 'hevc'),
    stream('http_hls', 'ts', 'avc'),
  ];

  test('empty and partial responses have no selectable stream', () {
    expect(LiveVariant.select([]), isNull);
    expect(LiveVariant.select(sources.take(2).toList()), isNull);
  });
  test('keep the saved codec across stream reorder and node loss', () {
    final first = LiveVariant.select(
      sources,
      preference: ['http_hls', 'ts', 'avc'],
      node: 1,
    )!;
    expect(first.path, (stream: 5, format: 0, codec: 0, node: 1));
    expect(first.url(null), 'https://node1/avc?i=1');
    expect(first.url('https://mirror'), 'https://mirror/avc?i=1');
    final changed = LiveVariant.select(
      [sources[4], stream('http_hls', 'ts', 'avc', count: 1)],
      preference: first.preference,
      node: first.path.node,
    )!;
    expect(changed.path, (stream: 1, format: 0, codec: 0, node: 0));
    expect(changed.at(first.path), isNull);
    expect(first.at(changed.path), isNull);
  });
  test('bad preferences and unnamed metadata cannot break manual playback', () {
    final first = LiveVariant.select(sources, preference: [1])!;
    expect(first.path.stream, 2);
    final unnamed = LiveVariant.select([stream(null, null, null)])!;
    expect(unnamed.preference, isNull);
    expect(unnamed.url(null), 'https://node0/other?i=0');
    expect(unnamed.cast(null), isNull);
  });
  test('casting keeps usable HLS or prefers TS/AVC to AV1 without mutating playback', () {
    final hls = LiveVariant.select(
      sources,
      preference: ['http_hls', 'ts', 'hevc'],
      node: 1,
    )!;
    expect(hls.cast(null), 'https://node1/hevc?i=1');
    final av1 = hls.at((stream: 3, format: 0, codec: 0, node: 1))!;
    expect(av1.cast('https://cdn'), 'https://cdn/avc?i=1');
    expect(av1.url(null), 'https://node1/av1?i=1');
    final byUrl = LiveVariant.select([
      stream(null, 'video', 'avc', file: '/p.M3U8'),
    ])!;
    expect(byUrl.cast(null), 'https://node0/p.M3U8?i=0');
  });
}
