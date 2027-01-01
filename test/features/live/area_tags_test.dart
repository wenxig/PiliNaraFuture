import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/application/area_tags.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';

const games = AreaItem(id: 4, name: 'games', parentId: 8);
const music = AreaItem(id: '6', name: 'music');
const dance = AreaItem(id: 9);
void main() {
  test(
    'different parent and numeric encodings still identify one saved tag',
    () async {
      final tags = AreaTags(
        current: () => true,
        read: (_) async =>
            const Success([games, AreaItem(id: '4'), music, AreaItem()]),
        write: (_) async => fail('no save'),
      );
      addTearDown(tags.close);
      await tags.refresh();
      final start = tags.order.peek().data;
      expect(start.ids, '4,6');
      expect(start.items, [games, music]);
      tags
        ..edit()
        ..toggle(const AreaItem(id: '4', parentId: 90))
        ..toggle(dance)
        ..toggle(const AreaItem(id: 0))
        ..toggle(const AreaItem());
      expect(tags.order.peek().data.ids, '6,9');
      expect(start.ids, '4,6');
      expect(() => start.items.add(dance), throwsUnsupportedError);
    },
  );
  test('pending refresh cannot overwrite the draft or its order', () async {
    final requests = <Completer<LoadingState<List<AreaItem>>>>[];
    final tokens = <CancelToken>[];
    final tags = AreaTags(
      current: () => true,
      read: (token) {
        tokens.add(token);
        final reader = Completer<LoadingState<List<AreaItem>>>();
        requests.add(reader);
        return reader.future;
      },
      write: (_) async => fail('no save'),
    );
    addTearDown(tags.close);
    final first = tags.refresh();
    expect(tags.canChange, isFalse);
    requests.single.complete(const Success([games, music, dance]));
    await first;
    final refresh = tags.refresh();
    tags
      ..edit()
      ..move(games, dance);
    expect(tokens.last.isCancelled, true);
    requests.last.complete(const Success([games]));
    await refresh;
    await tags.refresh();
    expect(requests, hasLength(2));
    expect(tags.order.peek().data.ids, '6,9,4');
    tags.move(const AreaItem(id: 4), music);
    expect(tags.order.peek().data.ids, '6,9,4');
  });
  test(
    'freeze submitted order until save, then retry with the draft',
    () async {
      final requests = <String>[];
      final pending = Completer<LoadingState<void>>();
      final tags = AreaTags(
        current: () => true,
        read: (_) async => const Success([games, music]),
        write: (ids) {
          requests.add(ids);
          return requests.length == 1
              ? pending.future
              : Future.value(const Success(null));
        },
      );
      addTearDown(tags.close);
      await tags.refresh();
      tags
        ..edit()
        ..move(music, games);
      final saving = tags.save();
      tags
        ..toggle(dance)
        ..move(music, games);
      expect(tags.saving, true);
      expect(await tags.save(), isNull);
      pending.complete(const Failure('offline'));
      expect(await saving, const Failure('offline'));
      expect(tags.editing, true);
      expect(tags.saving, false);
      tags.toggle(dance);
      expect((await tags.save())?.isSuccess, true);
      expect(requests, ['6,4', '6,4,9']);
      expect(tags.editing, false);
    },
  );
  test('account changes and disposal drop pending reads and writes', () async {
    final pending = Completer<LoadingState<void>>();
    var owner = true;
    final tags = AreaTags(
      current: () => owner,
      read: (_) async => const Success([music]),
      write: (_) => pending.future,
    );
    await tags.refresh();
    tags.edit();
    final saving = tags.save();
    owner = false;
    pending.complete(const Success(null));
    expect(await saving, isNull);
    expect(tags.canChange, false);
    tags.close();
    final read = Completer<LoadingState<List<AreaItem>>>();
    final other = AreaTags(
      current: () => true,
      read: (_) => read.future,
      write: (_) async => fail('closed'),
    );
    final load = other.refresh();
    other.close();
    read.complete(const Success([games]));
    await load;
    expect(other.order.peek().dataOrNull, isNull);
  });
  test('retry restores editing only after tags are loaded', () async {
    var reads = 0;
    final tags = AreaTags(
      current: () => true,
      read: (_) async =>
          ++reads == 1 ? const Failure('offline') : const Success([]),
      write: (_) async => const Success(null),
    );
    addTearDown(tags.close);
    await tags.refresh();
    tags.edit();
    expect(tags.editing, false);
    await tags.refresh();
    tags
      ..edit()
      ..toggle(games);
    expect(tags.order.peek().data.ids, '4');
  });
}
