import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/pages/danmaku/featured_overlay.dart';

GradeCue grade(int start, int length, GradeSender send) => GradeCue(start, {
  'grade_id': 88,
  'msg': 'rating',
  'count': 3,
  'avg_score': 6,
  'duration': length,
  'summary_duration': 1500,
}, send);

void main() {
  test('unsorted and overlapping commands preserve wire order across seeks and dismissals', () {
    final random = Random(72);
    final list = [
      for (var i = 0; i < 200; i++)
        grade(
          random.nextInt(60000),
          random.nextInt(3000) + 1,
          (_, _) async => const Success(null),
        ),
    ];
    final track = FeaturedTrack(list);
    for (var i = 0; i < 4000; i++) {
      if (i % 300 == 0) list[random.nextInt(list.length)].dismissed = true;
      final ms = i.isEven ? random.nextInt(65000) : i * 15;
      final expected = list
          .where((cue) => !cue.dismissed && cue.start <= ms && ms < cue.end)
          .firstOrNull;
      expect(track.at(ms), same(expected));
      expect(track.at(ms), same(expected));
    }
  });
  test('retry restores the old end, confirms ten points exactly once and extends the summary', () async {
    final gate = Completer<LoadingState<void>>();
    final calls = <int>[];
    final cue = grade(500, 1000, (_, score) async {
      calls.add(score);
      if (calls.length == 1) return gate.future;
      return const Success(null);
    });
    final track = FeaturedTrack([cue]);
    expect(track.at(600), same(cue));
    expect((await cue.rate(9)).isSuccess, false);
    final pending = cue.rate(10);
    expect((await cue.rate(4)).isSuccess, false);
    expect(track.at(1999), same(cue));
    gate.complete(const Failure('offline'));
    expect((await pending).isSuccess, false);
    expect(track.at(2000), isNull);
    expect(track.at(750), same(cue));
    expect((await cue.rate(10)).isSuccess, true);
    expect(calls, [10, 10]);
    expect(cue.count, 4);
    expect(cue.average, 7);
    expect(track.at(2999), same(cue));
    expect(track.at(3000), isNull);
  });
  test('invalid cards are ignored, vote requires an existing option and one confirmation', () async {
    expect(
      FeaturedDanmakuCue.parse(CommandDm(command: '#VOTE#', extra: 'bad')),
      isNull,
    );
    final seen = <int>[];
    final cue = VoteCue(
      0,
      {
        'vote_id': 1,
        'question': 'title',
        'cnt': 4,
        'options': [
          {'idx': 3, 'desc': 'A', 'cnt': 1},
        ],
      },
      (id, index) async {
        seen.add(index);
        return Success(VoteInfo(joinNum: 5));
      },
    );
    expect((await cue.vote(2)).isSuccess, false);
    final pending = cue.vote(3);
    expect((await cue.vote(3)).isSuccess, false);
    expect((await pending).isSuccess, true);
    expect(cue.total, 5);
    expect(cue.selected, 3);
    expect(seen, [3]);
  });
  testWidgets(
    'reduced motion presents the final rating without a moving number',
    (tester) async {
      final cue = grade(0, 5000, (_, _) async => const Success(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Center(child: cue.build(() {})),
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.star_outline_rounded).last);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('7.0'), findsOneWidget);
      expect(cue.score, 10);
      expect(tester.takeException(), isNull);
    },
  );
}
