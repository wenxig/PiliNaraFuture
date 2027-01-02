import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_rows.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

DynamicItemModel post(String id, {int mid = 1}) => DynamicItemModel.fromJson({
  'id_str': id,
  'modules': {
    'module_author': {'mid': mid},
  },
});

void main() {
  test('publication during fetch does not duplicate rows or shift a pending deletion', () async {
    final receipt = Completer<LoadingState<void>>();
    final calls = <String>[];
    final session = FeedSession(
      current: () => true,
      remove: (id) {
        calls.add(id);
        return receipt.future;
      },
      detail: (id) async => Success(post(id)),
    );
    final a = post('1'), b = post('2');
    final projection = FeedRows();
    final rows = [a, b];
    final listener = session.changes.listen(
      (change) => projection.apply(change, rows),
    );
    addTearDown(listener.cancel);
    final deletion = session.remove('2');
    expect((await session.remove('2')).isSuccess, isFalse);
    await session.published(3);
    receipt.complete(const Success(null));
    await deletion;
    expect(calls, ['2']);
    expect(rows.map((item) => item.idStr), ['3', '1']);
    expect(
      projection
          .merge([a, b, post('3')], refresh: true)
          .map((item) => item.idStr),
      ['3', '1'],
    );
    expect(
      projection.merge([post('4'), post('2')], refresh: false).single.idStr,
      '4',
    );
    session.hide(1, temporary: true);
    expect(rows, isEmpty);
    expect(session.temporary, {1});
    session.allow(1);
    expect(session.temporary, isEmpty);
    projection.begin();
    expect(projection.merge([a], refresh: true).single, a);
  });
  test(
    'delete and logout invalidate in-flight detail reads even for the same ID',
    () async {
      var active = true;
      final reads = <Completer<LoadingState<DynamicItemModel>>>[];
      final session = FeedSession(
        current: () => active,
        remove: (_) async => const Success(null),
        detail: (_) {
          final job = Completer<LoadingState<DynamicItemModel>>();
          reads.add(job);
          return job.future;
        },
      );
      final events = <FeedChange>[];
      final listener = session.changes.listen(events.add);
      addTearDown(listener.cancel);
      const id = '9007199254740993';
      final first = session.published(id);
      await session.remove(id);
      reads.single.complete(Success(post(id)));
      await first;
      final second = session.published(id);
      active = false;
      reads.last.complete(Success(post(id)));
      await second;
      expect((events.single as Removed).id, id);
    },
  );
  test('unfold matches actual IDs and tolerates filtered rows', () {
    final parent = post('1')
      ..modules.moduleFold = ModuleFold.fromJson({
        'ids': ['2', '3'],
      });
    final unrelated = post('8')..visible = false;
    final folded = post('3')..visible = false;
    expect(
      FeedRows.unfold([post('7'), parent, unrelated, folded], post('1')),
      isTrue,
    );
    expect(unrelated.visible, isFalse);
    expect(folded.visible, isTrue);
    expect(parent.modules.moduleFold, isNull);
    expect(FeedRows.unfold([], parent), isFalse);
  });
}
