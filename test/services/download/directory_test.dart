import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'download_index_test.dart' show entry;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/storage/boxes.dart';

DownloadSnapshot fixture(int id) => DownloadSnapshot(
  completed: [entry(id, id, 1)],
  waiting: [entry(id, id + 10, 2)..isCompleted = false],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('worker preserves unknown data, skips broken entries and upgrades existing groups once', () async {
    final temp = await Directory.systemTemp.createTemp('library');
    addTearDown(() => temp.delete(recursive: true));
    expect((await DownloadDirectory.scan(temp.path)).completed, isEmpty);
    Future<File> write(int slot, String json) async {
      final file = File('${temp.path}/50/c_$slot/entry.json');
      await file.parent.create(recursive: true);
      return file.writeAsString(json);
    }

    final original = entry(50, 1, 1).toJson();
    final first = await write(
      1,
      jsonEncode({
        ...original,
        'time_update_stamp': 3,
        'auto_folder_source_key': 'ugc-season:9',
        'auto_folder_title': 'Season',
        'extra': true,
      }),
    );
    final bad = await write(2, '{');
    await write(
      3,
      jsonEncode(entry(50, 3, 3).toJson()..['time_update_stamp'] = 7),
    );
    await write(
      4,
      jsonEncode(entry(50, 4, 4).toJson()..['is_completed'] = false),
    );
    await write(5, jsonEncode({...original, 'page_data': null}));
    final snapshot = await DownloadDirectory.scan(temp.path);
    expect(snapshot.invalid, 2);
    expect(snapshot.completed.map((e) => e.cid), [3, 1]);
    expect(snapshot.waiting.single.cid, 4);
    expect(snapshot.completed.last.seasonInfo?.id, 9);
    final persisted = await first.readAsString();
    expect(jsonDecode(persisted)['extra'], true);
    expect(persisted, isNot(contains('auto_folder_')));
    expect(await bad.readAsString(), '{');
    await DownloadDirectory.scan(temp.path);
    expect(await first.readAsString(), persisted);
  });

  test('only the latest choice publishes both lists and a fresh index', () async {
    final pending = Completer<DownloadSnapshot>();
    final saved = <String>[];
    final library = DownloadService(
      directory: 'A',
      cachePlayInfo: false,
      scan: (path) async => switch (path) {
        'A' => fixture(1),
        'B' => pending.future,
        _ => fixture(3),
      },
      saveDirectory: (path) async => saved.add(path),
    );
    await library.waitForInitialization;
    final before = library.index;
    final seen = <String>[];
    library.changes.addListener(
      () => seen.add(
        '${library.directory}:${library.downloadList.single.cid}:${library.waitDownloadQueue.single.cid}',
      ),
    );
    final slow = library.changeDirectory('B');
    expect(library.index, same(before));
    await library.changeDirectory('C');
    pending.complete(fixture(2));
    expect(await slow, isNull);
    expect(saved, ['C']);
    expect(seen, ['C:3:13']);
    expect(library.index.entryByCid(1), isNull);
    expect(library.index.entryByCid(3), same(library.downloadList.single));
    await library.stop();
  });

  test('scan failures, persistence failures and shutdown cannot replace the mounted catalog', () async {
    final pending = Completer<DownloadSnapshot>();
    final library = DownloadService(
      directory: 'A',
      cachePlayInfo: true,
      scan: (path) async => switch (path) {
        'A' => fixture(1),
        'B' => throw const FileSystemException('external disk unavailable'),
        'C' => fixture(3),
        _ => pending.future,
      },
      saveDirectory: (path) async => throw StateError('read only'),
    );
    await library.waitForInitialization;
    final original = library.index;
    await expectLater(
      library.changeDirectory('B'),
      throwsA(isA<FileSystemException>()),
    );
    await expectLater(library.changeDirectory('C'), throwsStateError);
    final late = library.changeDirectory('D');
    await library.stop();
    pending.complete(fixture(4));
    expect(await late, isNull);
    expect(library.directory, 'A');
    expect(library.index, same(original));
    expect(library.waitDownloadQueue.single.cid, 11);
  });

  test('manual folders survive switching, adding, sorting, reopening and explicitly deleting a cache', () async {
    localBoxes.localCache = await Hive.openBox(
      'directory',
      bytes: Uint8List(0),
    );
    addTearDown(Hive.close);
    final downloads = DownloadService(
      directory: 'A',
      cachePlayInfo: false,
      scan: (path) async => fixture(path == 'A' ? 1 : 2),
      saveDirectory: (_) async {},
    );
    final folders = DownloadFolderService(downloads);
    await folders.waitForInitialization;
    final id = (await folders.createFolder('favorites')).id;
    await folders.addItemsToFolders([DownloadFolderItem.entry(1)], [id]);
    await downloads.changeDirectory('B');
    expect(folders.resolveItems(id), isEmpty);
    await folders.addItemsToFolders([DownloadFolderItem.entry(2)], [id]);
    await folders.reorderItems(id, [
      DownloadFolderItem.entry(2),
      DownloadFolderItem.entry(2),
      DownloadFolderItem.entry(999),
    ]);
    expect(folders.getFolder(id)!.items.map((e) => e.cid), [2, 1]);
    folders.dispose();
    final restored = DownloadFolderService(downloads);
    await restored.waitForInitialization;
    await downloads.changeDirectory('A');
    expect(restored.resolveItems(id).single.entry!.cid, 1);
    downloads.downloadList.clear();
    await restored.syncWithDownloads();
    expect(restored.getFolder(id)!.items.map((e) => e.cid), [2]);
    restored.dispose();
    await downloads.stop();
  });
}
