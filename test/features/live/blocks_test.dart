import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/features/live/presentation/blocks.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/data.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_info.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';

void main() {
  test(
    'same-room account changes invalidate open editors and outstanding reads',
    () {
      final rules = RoomRules();
      rules.beginRead(3)(['old'], [9]);
      final editor = rules.beginEdit(3);
      final load = rules.beginRead(3);
      rules.reset();
      rules.beginRead(3)(['new'], [2]);
      load(['late'], [8]);
      editor(['old'], [9]);
      expect(rules.blocks('old late', 9), isFalse);
      expect(rules.blocks('new', 0), isTrue);
    },
  );

  test('a previous room, a replaced editor and a late read cannot overwrite current rules', () {
    final rules = RoomRules();
    final oldRead = rules.beginRead(1);
    final oldEditor = rules.beginEdit(1);
    final active = rules.beginEdit(1);
    final terms = ['current'];
    active(terms, [4]);
    terms.clear();
    oldRead(['old'], [1]);
    oldEditor(['closed'], [2]);
    expect(rules.blocks('current item', 0), isTrue);
    expect(rules.blocks('', 4), isTrue);
    rules.beginRead(2)(['other'], [3]);
    active(['left'], [4]);
    expect(rules.blocks('left', 4), isFalse);
    expect(rules.blocks('', 3), isTrue);
  });

  test('inserting while a removal is in flight preserves neighbors and only removes once', () async {
    final removed = Completer<LoadingState<void>>();
    final started = Completer<void>();
    final rules = RoomRules();
    var deletes = 0;
    final editor = RoomBlocks(
      '32',
      read: (room) async {
        expect(room, '32');
        return Success(
          LiveInfoByUserData(
            shieldInfo: ShieldInfo(keywordList: ['a', 'b', 'c']),
          ),
        );
      },
      addWord: ({required keyword}) async => const Success(null),
      deleteWord: ({required keyword}) {
        deletes++;
        expect(keyword, 'b');
        started.complete();
        return removed.future;
      },
      apply: rules.beginEdit(32),
    )..start();
    final first = editor.keyword('b', add: false);
    await started.future;
    await editor.keyword('b', add: false);
    await editor.keyword('new', add: true);
    removed.complete(const Success(null));
    await first;
    expect(editor.terms, ['new', 'a', 'c']);
    expect(deletes, 1);
    editor.dispose();
    expect(rules.blocks('b', 0), isFalse);
    expect(rules.blocks('new', 0), isTrue);
  });

  test('a previously submitted change can finish after closing without touching another room', () async {
    final removed = Completer<LoadingState<ShieldUserList>>();
    final started = Completer<void>();
    final one = ShieldUserList(uid: 1, uname: 'one');
    final two = ShieldUserList(uid: 2, uname: 'two');
    final rules = RoomRules();
    final editor = RoomBlocks(
      '32',
      read: (_) async => Success(
        LiveInfoByUserData(shieldInfo: ShieldInfo(shieldUserList: [one, two])),
      ),
      changeUser: ({required uid, required roomid, required type}) {
        expect((uid, roomid, type), (2, '32', 0));
        started.complete();
        return removed.future;
      },
      apply: rules.beginEdit(32),
    )..start();
    final pending = editor.user(2, add: false);
    await started.future;
    editor.dispose();
    expect(rules.blocks('', 2), isTrue);
    removed.complete(Success(two));
    await pending;
    expect(rules.blocks('', 1), isTrue);
    expect(rules.blocks('', 2), isFalse);
  });

  test(
    'failed loading cannot replace existing rules with an empty set',
    () async {
      final rules = RoomRules()..beginRead(32)(['x'], [3]);
      final editor = RoomBlocks(
        '32',
        read: (_) async => const Failure('offline'),
        apply: rules.beginEdit(32),
      )..start();
      expect(await editor.ready, const Failure('offline'));
      editor.dispose();
      expect(rules.blocks('x', 0), isTrue);
    },
  );
}
