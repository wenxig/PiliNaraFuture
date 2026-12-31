import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/history/application/session.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/history.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/history/controller.dart';
import 'package:pilinarafuture/pages/history_search/controller.dart';

HistoryItemModel row(String? business, int? id) => HistoryItemModel(
  history: History(business: business),
  kid: id,
);
HistoryData _rows() =>
    HistoryData.fromJson({})..list = [row('archive', 1), row('live', 1)];

void main() {
  late bool current;
  late List<bool> writes;
  late List<String> removed;
  late Completer<LoadingState<bool>> read;
  late HistorySession session;
  const ok = Success<void>(null);
  setUp(() {
    current = true;
    writes = [];
    removed = [];
    read = Completer();
    session = HistorySession(
      initial: false,
      current: () => current,
      read: () => read.future,
      pause: (_) async => ok,
      persist: (value) async => writes.add(value),
      erase: () async => ok,
      remove: (ids) async {
        removed.add(ids);
        return ids == 'archive_7' ? const Failure('rejected') : ok;
      },
    );
  });

  test('a shared startup read cannot undo a later pause', () async {
    final old = session.synchronize();
    expect(session.synchronize(), same(old));
    await session.setPaused(true);
    read.complete(const Success(false));
    expect(await old, isA<Failure>());
    expect(writes, [true]);
    expect(session.paused.value, isTrue);
  });

  test(
    'expired login loses access to new commands and pending status',
    () async {
      final old = session.synchronize();
      current = false;
      await session.setPaused(true);
      await session.delete([row('archive', 1)]);
      read.complete(const Success(true));
      await old;
      expect(removed, isEmpty);
      expect(writes, isEmpty);
      expect(session.paused.value, isFalse);
    },
  );

  test('only valid distinct (business,kid) keys are sent; only confirmed commands publish', () async {
    final changes = <Set<String>?>[];
    final watch = session.deletions.listen(changes.add);
    addTearDown(watch.cancel);
    await session.delete([row(null, 3), row('archive', null)]);
    await session.delete([row('archive', 7)]);
    final first = session.delete([
      row('archive', 1),
      row('archive', 1),
      row('live', 1),
    ]);
    await session.delete([row('archive', 1), row('live', 1)]);
    await first;
    expect(removed, ['archive_7', 'archive_1,live_1']);
    expect(changes, [
      {'archive_1', 'live_1'},
    ]);
  });

  test('deletion removes independent copies and selection; clear invalidates in-flight results', () async {
    final pending = Completer<LoadingState<HistoryData>>();
    final source = HistorySource(
      session: session,
      browse: (_, _, _) async => Success(_rows()),
      search: (_, query) async =>
          query == 'slow' ? pending.future : Success(_rows()),
    );
    final history = HistoryController(source, 'all', () async => true)..start();
    final search = HistorySearchController(source, () async => true)..start();
    addTearDown(history.dispose);
    addTearDown(search.dispose);
    await history.queryData();
    await search.search('first');
    history.enableMultiSelect.value = true;
    history.onSelect(history.list.first);
    await session.delete([search.list.first]);
    expect(history.list.single.history.business, 'live');
    expect(search.list.single.history.business, 'live');
    expect(history.checkedCount, 0);
    expect(history.enableMultiSelect.value, isFalse);
    final late = search.search('slow');
    await session.clear();
    pending.complete(Success(_rows()));
    await late;
    expect(history.list, isEmpty);
    expect(search.list, isEmpty);
    expect(search.isEnd, isTrue);
  });
}
