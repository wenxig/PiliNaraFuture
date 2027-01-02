import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/rule_changes.dart';
import 'package:pilinarafuture/models/user/danmaku_block.dart';

SimpleRule row(int id, String filter, {int type = 0}) =>
    SimpleRule.fromJson({'id': id, 'filter': filter, 'type': type});

void main() {
  final old = row(9, 'before');
  const fresh = {'type': 0, 'filter': 'next'};
  const sender = {'type': 2, 'filter': '1ed698a'};
  late List<String> calls;
  late List<int> published;
  bool current = true;
  setUp(() {
    calls = [];
    published = [];
    current = true;
  });
  Future<LoadingState<FilterWrites>> run(
    DanmakuRuleChanges changes, {
    Future<LoadingState<SimpleRule>> Function(FilterEntry)? add,
    bool failRemoval = false,
  }) => changes.apply(
    current: () => current,
    add: (entry) async {
      calls.add('add ${entry.filter}');
      if (add != null) return add(entry);
      return Success(row(10 + entry.type, entry.filter, type: entry.type));
    },
    remove: (id) async {
      calls.add('delete $id');
      return failRemoval ? const Failure('reject') : const Success(null);
    },
    added: (item) => published.add(item.id),
    removed: (item) => published.add(-item.id),
  );

  test('a malformed last entry cannot turn the rest into a destructive replacement', () {
    for (final invalid in [
      null,
      42,
      '',
      <String, Object>{},
      {'type': 0.5, 'filter': 'text'},
      {'type': -1, 'filter': 'x'},
      {'type': 3, 'filter': 'x'},
      {'type': 0, 'filter': '  '},
      {'type': 1, 'filter': '/[/'},
      {'type': 1, 'filter': '('},
    ]) {
      expect(
        () => DanmakuRuleChanges.restore([old], [fresh, invalid]),
        throwsFormatException,
      );
    }
    expect(calls, isEmpty);
  });
  test(
    'deduplicate incoming rules, preserve wire sender values and delete last',
    () async {
      final changes = DanmakuRuleChanges.restore([old], [fresh, sender, fresh]);
      expect(changes.additions, hasLength(2));
      expect(changes.removals, [old]);
      expect((await run(changes)).data, (added: 2, removed: 1));
      expect(calls, ['add next', 'add 1ed698a', 'delete 9']);
      expect(published, [10, 12, -9]);
    },
  );
  test(
    'empty import has explicit removals and matching rules do not churn',
    () async {
      expect(DanmakuRuleChanges.restore([old], []).removals, [old]);
      expect(
        DanmakuRuleChanges.restore(
          [old],
          [
            {'type': 0, 'filter': 'before'},
          ],
        ).isEmpty,
        isTrue,
      );
      expect((await run(DanmakuRuleChanges.remove(old))).data, (
        added: 0,
        removed: 1,
      ));
    },
  );
  test(
    'failed edit leaves the previous rule intact and stops deletion',
    () async {
      final edit = DanmakuRuleChanges.save([old], 0, 'next', original: old);
      expect(
        await run(edit, add: (_) async => const Failure('limit')),
        const Failure('limit'),
      );
      expect(calls, ['add next']);
      expect(published, isEmpty);
    },
  );
  test(
    'a partial import exposes only confirmed rows for a subsequent retry',
    () async {
      final changes = DanmakuRuleChanges.restore([old], [fresh, sender]);
      expect(
        await run(
          changes,
          add: (e) async =>
              e.type == 0 ? Success(row(10, 'next')) : const Failure('limit'),
        ),
        const Failure('limit'),
      );
      expect(calls, ['add next', 'add 1ed698a']);
      expect(published, [10]);
      final retry = DanmakuRuleChanges.restore(
        [old, row(10, 'next')],
        [fresh, sender],
      );
      expect(retry.additions.single.filter, '1ed698a');
      expect(await run(retry, failRemoval: true), const Failure('reject'));
      expect(published, [10, 12]);
    },
  );
  test(
    'a server-side replacement reusing the old id must never delete that id',
    () async {
      final edit = DanmakuRuleChanges.save([old], 0, 'next', original: old);
      final receipt = await run(
        edit,
        add: (_) async => Success(row(9, 'next')),
      );
      expect(receipt.data, (added: 1, removed: 0));
      expect(calls, ['add next']);
    },
  );
  test('account switch or disposal suppresses pending publication and all subsequent writes', () async {
    final gate = Completer<LoadingState<SimpleRule>>();
    final pending = run(
      DanmakuRuleChanges.restore([old], [fresh, sender]),
      add: (_) => gate.future,
    );
    current = false;
    gate.complete(Success(row(10, 'next')));
    expect(await pending, const Failure(null, kind: FailureKind.cancelled));
    expect(calls, ['add next']);
    expect(published, isEmpty);
  });
}
