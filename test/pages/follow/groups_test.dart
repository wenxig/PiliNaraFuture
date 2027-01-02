import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/pages/follow/controller.dart';

void main() {
  testWidgets('a group keeps its identity across reorder and creation', (
    tester,
  ) async {
    final owner = FollowController(
      const TestVSync(),
      null,
      null,
      load: () async => Success([
        for (final id in [0, 1, 1, 2, null]) MemberTagItemModel(tagid: id),
      ]),
    )..start();
    await tester.pump();
    addTearDown(owner.dispose);
    final [all, zero, one, two] = owner.tabs;
    expect(owner.tabController!.length, 4);
    owner.tabController!.index = 2;
    owner
      ..updateTotal(45)
      ..onCreateFavTag((tagid: 3, tagName: 'new'))
      ..reorder([all, zero, two, one]);
    expect(owner.tabs.map((e) => e.tagid), [null, 0, 2, 1, 3]);
    expect(owner.tabs.first.count, 45);
    expect(owner.tabController!.index, 3);
    owner.onCreateFavTag((tagid: 3, tagName: 'new'));
    expect(owner.tabController!.length, 5);
    expect(owner.tabs.last.name, 'new');
  });

  testWidgets(
    'late reads cannot replace newer tags or reopen a disposed owner',
    (tester) async {
      final calls = <Completer<LoadingState<List<MemberTagItemModel>>>>[];
      final owner =
          FollowController(
              const TestVSync(),
              null,
              null,
              load: () {
                final outcome =
                    Completer<LoadingState<List<MemberTagItemModel>>>();
                calls.add(outcome);
                return outcome.future;
              },
            )
            ..start()
            ..onCreateFavTag((tagid: 3, tagName: 'new'));
      calls[1].complete(Success([MemberTagItemModel(tagid: 3)]));
      await tester.pump();
      calls.first.complete(const Failure('offline'));
      await tester.pump();
      expect(owner.tabs.last.tagid, 3);
      final pending = owner.queryFollowUpTags();
      owner.dispose();
      calls.last.complete(const Success([]));
      await pending;
      expect(owner.tabController, isNull);
      expect(owner.tabs.last.tagid, 3);
    },
  );
}
