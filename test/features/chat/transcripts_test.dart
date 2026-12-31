import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/features/chat/application/transcripts.dart';
import 'package:pilinarafuture/features/subtitles/application/transcript.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/observability/performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);
  const clip = (
    aid: 11,
    bvid: 'private-id',
    cid: 3,
    subtitleUrl: 'private-url',
  );
  final requests = List<PartRequest>.generate(
    6,
    (i) => (cid: i + 1, page: i + 1, title: 'private-title', duration: 30),
  );
  const cues = [
    {'from': 1, 'content': 'private-content'},
  ];

  test('the selection snapshot is sorted, independent of later catalog edits and deduplicated', () {
    final parts = [
      Part(cid: 13, page: 6, part: '  P6  '),
      Part(cid: 12, page: 4),
      Part(),
      Part(cid: 14, page: 3),
    ];
    final index = ChatParts(parts);
    final selected = index.select([...parts, ...parts], {12});
    parts.first
      ..part = 'changed'
      ..cid = 1;
    expect(selected.map((part) => part.cid), [14, 13]);
    expect(selected.last.title, 'P6');
    expect(selected.first.title, '第3分P');
  });

  test('at most three in flight, ordered results, failed parts remain retryable and reports contain no content', () async {
    final gate = Completer<void>();
    final reached = Completer<void>();
    final calls = <int>[];
    var active = 0;
    var peak = 0;
    final reader = ChatTranscripts(
      revision: () => 1,
      lookup: (_, id, _) async {
        calls.add(id);
        if (id == 1) return null;
        if (id == 6) throw const FormatException('private-failure');
        return 'track$id';
      },
      body: (url, _) async {
        active++;
        if (active > peak) peak = active;
        if (active == 3 && !reached.isCompleted) reached.complete();
        await gate.future;
        active--;
        if (url == 'track5') return [];
        return cues;
      },
    );
    appPerformance.start();
    final work = reader.load(clip, requests, CancelToken());
    await reached.future;
    expect(calls, [1, 2, 4]);
    gate.complete();
    final result = await work;
    expect(peak, 3);
    expect(result.map((p) => p.page), [1, 2, 3, 4]);
    expect(result.first.hasSubtitle, isFalse);
    expect(result.last.subtitleText, '[00:01] private-content');
    expect(calls, [1, 2, 4, 5, 6]);
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(
      report.operations[Operation.chatParts]!.outcomes[Outcome.incomplete],
      1,
    );
    expect(report.operations[Operation.subtitle]!.outcomes[Outcome.failed], 1);
    expect(jsonEncode(report.toJson()), isNot(contains('private-')));
  });

  for (final account in [false, true]) {
    test(
      'cancel stops scheduling and discards all pending results, account=$account',
      () async {
        var revision = 1;
        final gate = Completer<String?>();
        final calls = <int>[];
        final read = <String>[];
        final reader = ChatTranscripts(
          revision: () => revision,
          lookup: (_, cid, _) {
            calls.add(cid);
            return gate.future;
          },
          body: (url, _) async {
            read.add(url);
            return cues;
          },
        );
        final token = CancelToken();
        final work = reader.load(
          clip,
          requests.where((p) => p.cid != 3).toList(),
          token,
        );
        if (account) {
          revision++;
        } else {
          token.cancel();
        }
        gate.complete('never used');
        expect(await work, isEmpty);
        expect(calls, [1, 2, 4]);
        expect(read, isEmpty);
      },
    );
  }

  test(
    'long and short tracks preserve the same transcript and warning rules',
    () async {
      for (final count in [1, 999, 1000, 1500]) {
        final source = List.filled(count, cues.single);
        final reader = ChatTranscripts(
          revision: () => 0,
          lookup: (_, _, _) async => null,
          body: (_, _) async => source,
        );
        expect(
          await reader.read('url', CancelToken()),
          Transcript.forAnalysis(source),
        );
      }
    },
  );
}
