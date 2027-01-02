import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/data/folders.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/features/favorites/presentation/folder_editor.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

void main() {
  test('privacy and capacity are independent of unrelated flags', () {
    for (var value = 0; value < 16; value++) {
      final folder = FolderAccess(value);
      expect(folder.isPublic, value.isEven);
      final limit = (value % 4) < 2 ? 50000 : 1000;
      expect(folder.isFull(limit - 1), isFalse);
      expect(folder.isFull(limit), isTrue);
    }
  });

  test(
    'a failed edit can be retried even when the returned title is empty',
    () async {
      var count = 0;
      final editor = FolderEditor(
        '17',
        load: (id) async {
          expect(id, '17');
          if (++count == 1) return const Failure('offline');
          return Success(FavFolderInfo(attr: 3, cover: 'first'));
        },
      )..start();
      addTearDown(editor.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(editor.state.value, isA<Failure>());
      expect(editor.editable, isFalse);
      await editor.load();
      expect(editor.editable, isTrue);
      expect(editor.title.text, isEmpty);
      expect(editor.isPublic.value, isFalse);
      expect(await editor.submit(), isNull);
      await editor.selectCover(() async => null);
      expect(editor.cover.value, 'first');
      await editor.selectCover(() async => const Success(''));
      expect(editor.cover.value, isEmpty);
      await editor.load();
      expect(count, 2);
    },
  );

  test('never changes the built-in cover or accepts stale results', () async {
    final editor = FolderEditor(
      '10',
      load: (_) async => Success(FavFolderInfo(attr: 0)),
    )..start();
    await Future<void>.delayed(Duration.zero);
    expect(editor.isDefault, isTrue);
    await editor.selectCover(() => throw StateError('unexpected'));
    editor.dispose();
    final pending = Completer<LoadingState<FavFolderInfo>>();
    final old = FolderEditor('20', load: (_) => pending.future)
      ..start()
      ..dispose();
    pending.complete(Success(FavFolderInfo(title: 'old', cover: 'old')));
    await Future<void>.delayed(Duration.zero);
    expect(old.cover.value, isEmpty);
  });

  test('one submission per draft with retry after a failed save', () async {
    final requests = <FolderDraft>[];
    final result = Completer<LoadingState<FavFolderInfo>>();
    final editor = FolderEditor(
      null,
      save: (draft) async {
        requests.add(draft);
        if (requests.length == 1) return const Failure('offline');
        return result.future;
      },
    )..start();
    addTearDown(editor.dispose);
    editor.title.text = 'A';
    final cover = Completer<LoadingState<String>>();
    final changing = editor.selectCover(() => cover.future);
    expect(await editor.submit(), isNull);
    await editor.selectCover(() => throw StateError('duplicate'));
    cover.complete(const Success('image'));
    await changing;
    expect(await editor.submit(), isA<Failure>());
    final saving = editor.submit();
    expect(await editor.submit(), isNull);
    editor.title.text = 'B';
    result.complete(Success(FavFolderInfo(id: 12)));
    expect((await saving)?.data.id, 12);
    expect(await editor.submit(), isNull);
    expect(requests, hasLength(2));
    expect(requests.last.title, 'A');
    expect(requests.last.cover, 'image');
    expect(requests.last.mediaId, isNull);
  });

  test('closing the page detaches pending upload and submit results', () async {
    final cover = Completer<LoadingState<String>>();
    final first = FolderEditor(null)..start();
    final changing = first.selectCover(() => cover.future);
    first.dispose();
    cover.complete(const Success('old'));
    expect(await changing, isNull);
    expect(first.cover.value, isEmpty);
    final second = FolderEditor(
      null,
      save: (_) async => Success(FavFolderInfo()),
    )..start();
    second.title.text = 'B';
    final posted = second.submit();
    second.dispose();
    expect(await posted, isNull);
  });
}
