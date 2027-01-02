import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/check_label.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/ballot.dart';
import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';

VoteInfo sample({List<int>? votes, int? until, String? title}) => VoteInfo(
  title: title ?? 'A question',
  choiceCnt: 2,
  endTime:
      until ??
      DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
          1000,
  myVotes: votes,
  options: [
    for (final i in [1, 2, 3])
      Option.fromJson({
        'opt_idx': i,
        'opt_desc': 'Choice $i',
        'cnt': [3, 1, -1][i - 1],
      }),
  ],
);
void main() {
  test('bounded choices evict oldest first and ignore invalid ids', () {
    final ballot =
        Ballot(
            sample(),
            current: () => true,
            submit: (_, _) => fail('no send'),
          )
          ..toggle(1)
          ..toggle(2)
          ..toggle(4)
          ..toggle(3);
    expect(ballot.selected.toList(), [2, 3]);
    ballot.toggle(2);
    expect(ballot.selected, {3});
    expect(() => ballot.selected.add(2), throwsUnsupportedError);
    expect(ballot.fractions, [.75, .25, 0]);
  });
  test('exact deadline and already-voted ballots cannot submit', () async {
    int calls = 0;
    var seconds = 99;
    Ballot open(VoteInfo vote) => Ballot(
      vote,
      current: () => true,
      clock: () => DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
      submit: (_, _) {
        calls++;
        return const Failure('unexpected');
      },
    );
    final prior = open(sample(votes: [1]));
    expect(prior.enabled, false);
    prior.toggle(1);
    expect(prior.selected, {1});
    final ballot = open(sample(until: 100))..toggle(2);
    expect(ballot.enabled, true);
    seconds++;
    expect(ballot.enabled, false);
    await ballot.send(anonymous: false);
    expect(calls, 0);
  });
  test('submit once, freeze choices and preserve them when retrying', () async {
    final requests = <Completer<LoadingState<VoteInfo>>>[];
    final ballot = Ballot(
      sample(),
      current: () => true,
      submit: (choices, anonymous) {
        expect(choices, {2});
        expect(anonymous, true);
        final pending = Completer<LoadingState<VoteInfo>>();
        requests.add(pending);
        return pending.future;
      },
    );
    await ballot.send(anonymous: true);
    expect(requests, isEmpty);
    ballot.toggle(2);
    final first = ballot.send(anonymous: true);
    expect(ballot.busy, true);
    ballot.toggle(3);
    await ballot.send(anonymous: false);
    expect(requests, hasLength(1));
    requests.single.complete(const Failure('offline'));
    expect(await first, const Failure('offline'));
    expect(ballot.busy, false);
    expect(ballot.selected, {2});
    final second = ballot.send(anonymous: true);
    requests.last.complete(Success(sample(votes: [2])));
    expect(await second, isNull);
    expect(ballot.enabled, false);
    await ballot.send(anonymous: true);
    expect(requests, hasLength(2));
  });
  test('binding changes ignore late responses including empty data', () async {
    var active = true;
    final info = sample();
    for (final option in info.options) {
      option.cnt = 0;
    }
    final delayed = Completer<LoadingState<VoteInfo>>();
    final ballot = Ballot(
      info,
      current: () => active,
      submit: (_, _) => delayed.future,
    );
    expect(ballot.fractions, [0, 0, 0]);
    ballot.toggle(1);
    final pending = ballot.send(anonymous: false);
    active = false;
    delayed.complete(Success(sample(votes: [2])));
    await pending;
    expect(ballot.info, same(info));
    expect(ballot.selected, {1});
    expect(ballot.enabled, false);
  });
  testWidgets('a tall poll remains scrollable at large type on a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 540);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final info = sample(title: 'A long question ' * 15);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 540),
              textScaler: TextScaler.linear(1.7),
              disableAnimations: true,
            ),
            child: Dialog(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: VotePanel(
                  voteInfo: info,
                  onVote: (votes, private) {
                    calls++;
                    expect(votes, {1});
                    expect(private, true);
                    return Success(sample(votes: [1]));
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Choice 1'), 160);
    await tester.tap(find.text('Choice 1'));
    await tester.pump();
    await tester.scrollUntilVisible(find.byType(OutlinedButton), 150);
    await tester.ensureVisible(find.byType(CheckLabel).last);
    await tester.tap(find.byType(CheckLabel).last);
    await tester.pump();
    await tester.ensureVisible(find.byType(OutlinedButton));
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.takeException(), isNull);
    expect(find.byType(OutlinedButton), findsNothing);
  });
  testWidgets('changing the display fraction respects reduced motion', (
    tester,
  ) async {
    Widget bar(double fill, bool reduced) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(
          body: PercentageChip(
            label: 'Choice',
            selected: true,
            percentage: fill,
            onSelected: () {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(bar(0, false));
    await tester.pumpWidget(bar(.75, false));
    final finder = find.byType(AnimatedFractionallySizedBox);
    expect(
      tester.widget<AnimatedFractionallySizedBox>(finder).duration,
      greaterThan(Duration.zero),
    );
    await tester.pump(const Duration(milliseconds: 35));
    await tester.pumpWidget(bar(.25, true));
    await tester.pump();
    expect(
      tester.widget<AnimatedFractionallySizedBox>(finder).duration,
      Duration.zero,
    );
    expect(find.text('25%'), findsOneWidget);
  });
}
