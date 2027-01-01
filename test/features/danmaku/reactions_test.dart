import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/danmaku_badge.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/reactions.dart';
import 'package:pilinarafuture/features/danmaku/presentation/like_control.dart';

void main() {
  late DanmakuBadge item;
  late DanmakuReactions actions;
  late Completer<LoadingState<void>> like;
  late Completer<LoadingState<void>> recall;
  late List<(int, int, bool?)> calls;
  late List<bool?> notices;
  int? account;
  setUp(() {
    account = 4;
    item = DanmakuBadge(cid: 15, account: 4, id: 89, mid: 'x', like: 8);
    like = Completer();
    recall = Completer();
    calls = [];
    notices = [];
    actions = DanmakuReactions(
      account: () => account,
      like: ({required isLike, required cid, required id}) {
        calls.add((cid, id, isLike));
        return like.future;
      },
      recall: ({required cid, required id}) {
        calls.add((cid, id, null));
        return recall.future;
      },
      feedback: (_, liked) => notices.add(liked),
    );
  });
  test(
    'two surfaces share a pending vote; initial read already included it',
    () async {
      final vote = actions.toggle(item);
      expect(actions.toggle(item), same(vote));
      item.setLike(true, 9);
      like.complete(const Success(null));
      expect(await vote, isTrue);
      expect(item.like, 9);
      expect(calls, [(15, 89, true)]);
      expect(notices, [true]);
    },
  );
  test(
    'business duplicates reconcile the icon without inventing a count',
    () async {
      like.complete(const Failure('existing', code: 65006));
      expect(await actions.toggle(item), true);
      expect(item.isLike, true);
      expect(item.like, 8);
      like = Completer()..complete(const Failure('absent', code: 65004));
      expect(await actions.toggle(item), true);
      expect(item.isLike, false);
      expect(item.like, 8);
      expect(calls.last, (15, 89, false));
    },
  );
  test(
    'failed recall keeps the row; success hides it and rejects late votes',
    () async {
      recall.complete(const Failure('expired'));
      expect(await actions.remove(item), false);
      expect(item.recalled, false);
      recall = Completer();
      final vote = actions.toggle(item);
      final removal = actions.remove(item);
      expect(actions.remove(item), same(removal));
      recall.complete(const Success(null));
      expect(await removal, true);
      expect(item.recalled, true);
      like.complete(const Success(null));
      expect(await vote, false);
      expect(notices, [null, null]);
    },
  );
  test(
    'signed-out and replacement sessions reject stale commands and receipts',
    () async {
      final vote = actions.toggle(item);
      account = null;
      expect(await actions.remove(item), false);
      account = 5;
      like.complete(const Success(null));
      expect(await vote, false);
      expect(await actions.toggle(item), false);
      expect(calls, hasLength(1));
      expect(notices, isEmpty);
    },
  );
  test('transient exceptions release the pending slot', () async {
    final vote = actions.toggle(item);
    like.completeError(StateError('offline'));
    expect(await vote, false);
    like = Completer()..complete(const Success(null));
    expect(await actions.toggle(item), true);
    expect(item.like, 9);
    expect(calls, hasLength(2));
  });
  testWidgets(
    'only a change of glyph repaints the canvas, both menus read counts',
    (tester) async {
      var glyphs = 0;
      item.addListener(() => glyphs++);
      Widget control() => DanmakuLikeControl(
        item: item,
        offset: Offset.zero,
        button: (icon, tap) => Icon(icon),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Row(children: [control(), control()])),
        ),
      );
      expect(find.text('8'), findsNWidgets(2));
      item.setLike(false, 12);
      await tester.pump();
      expect(find.text('12'), findsNWidgets(2));
      expect(glyphs, 0);
      item.setLike(true, 13);
      await tester.pump();
      expect(
        find.byIcon(CustomIcons.player_dm_tip_like_solid),
        findsNWidgets(2),
      );
      expect(glyphs, 1);
    },
  );
}
