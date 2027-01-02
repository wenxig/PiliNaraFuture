import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/application/assignment.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

final class _Source implements AssignmentSource {
  @override
  bool current = true;
  final changes = <({List<int> add, List<int> remove})>[];
  int clears = 0;
  final first = FavFolderInfo(id: 18, favState: 1, mediaCount: 1, attr: 0);
  final second = FavFolderInfo(id: 9, favState: 0, mediaCount: 0, attr: 2);
  late List<FavFolderInfo> values = [first, second];
  Completer<LoadingState<void>>? ack;
  Completer<void>? read;
  @override
  Future<LoadingState<List<FavFolderInfo>>> folders() async {
    await read?.future;
    return Success(values);
  }

  @override
  Future<LoadingState<void>> removeAll() async {
    clears++;
    return const Success(null);
  }

  @override
  Future<LoadingState<void>> update({
    required List<int> add,
    required List<int> remove,
  }) {
    changes.add((add: add, remove: remove));
    return ack?.future ?? Future.value(const Success(null));
  }
}

void main() {
  late _Source source;
  late FavoriteAssignment edit;
  late List<bool> results;
  late bool active;
  setUp(() {
    source = _Source();
    results = [];
    active = true;
    edit = FavoriteAssignment(
      source,
      active: () => active,
      onSaved: results.add,
    );
  });

  test(
    'a cancelled sheet and toggling a full folder never mutate transport data',
    () async {
      source.first.mediaCount = 50000;
      source.second.mediaCount = 1000;
      final draft = (await edit.load()).data
        ..toggle(source.first)
        ..toggle(source.second);
      expect(draft.removed, [18]);
      expect(draft.added, isEmpty);
      expect(draft.count(source.first), 49999);
      expect(draft.count(source.second), 1000);
      expect(source.first.favState, 1);
      expect(source.first.mediaCount, 50000);
      expect((await edit.load()).data.selected(18), isTrue);
      draft.toggle(source.first);
      expect(draft.removed, isEmpty);
    },
  );

  test(
    'repeated creation, duplicate ids and an empty collection are safe',
    () async {
      source.values = [];
      final folder = FavFolderInfo(id: 44, attr: 2);
      final draft = (await edit.load()).data
        ..created(folder)
        ..created(folder);
      expect(draft.length, 1);
      expect(draft.count(folder), 1);
      expect(folder.mediaCount, 0);
      expect((await edit.apply(draft))?.data, true);
      expect(source.changes.single.add, [44]);
      source.values = [folder, folder];
      expect((await edit.load()).data.length, 1);
    },
  );

  test('an unchanged selection closes without a server mutation', () async {
    final draft = (await edit.load()).data;
    expect((await edit.apply(draft))?.data, true);
    expect(source.changes, isEmpty);
    expect(results, [true]);
  });

  test(
    'one acknowledgement freezes edits until failure, then permits a retry',
    () async {
      final draft = (await edit.load()).data
        ..toggle(source.first)
        ..toggle(source.second);
      source.ack = Completer();
      final pending = edit.apply(draft);
      draft.toggle(source.first);
      expect(await edit.apply(draft), isNull);
      expect(source.changes.single.add, [9]);
      expect(source.changes.single.remove, [18]);
      source.ack!.complete(const Failure('offline'));
      expect(await pending, isA<Failure>());
      expect(results, isEmpty);
      expect(edit.saving, isFalse);
      source.ack = null;
      draft.toggle(source.second);
      expect((await edit.apply(draft))?.data, false);
      expect(results, [false]);
    },
  );

  test('an obsolete account cannot act after reading, and changing video drops a late acknowledgement', () async {
    source.read = Completer();
    final pending = edit.quick(remove: true, forgetPreferred: () {});
    source.current = false;
    source.read!.complete();
    expect(await pending, isNull);
    expect(source.clears, 0);
    source
      ..current = true
      ..ack = Completer();
    final draft = (await edit.load()).data..toggle(source.first);
    final saving = edit.apply(draft);
    active = false;
    source.ack!.complete(const Success(null));
    expect(await saving, isNull);
    expect(results, isEmpty);
  });

  test('quick add honors folder preference or falls back to default and quick remove clears all', () async {
    var forgets = 0;
    for (final id in [9, 20]) {
      await edit.quick(
        remove: false,
        preferred: id,
        forgetPreferred: () => forgets++,
      );
    }
    expect(source.changes.first.add, [9]);
    expect(source.changes.last.add, [18]);
    expect(forgets, 1);
    await edit.quick(remove: true, forgetPreferred: () => forgets++);
    expect(source.clears, 1);
    expect(results, [true, true, false]);
    source.values = [];
    expect(
      await edit.quick(remove: false, forgetPreferred: () => forgets++),
      isA<Failure>(),
    );
    expect(source.changes.length, 2);
  });
}
