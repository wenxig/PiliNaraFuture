import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'download_index_test.dart' show entry;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/services/download/session.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _Queue extends DownloadService {
  _Queue(Future<DownloadSnapshot> Function(String) scan)
    : super(
        directory: 'memory',
        cachePlayInfo: false,
        scan: scan,
        saveDirectory: (_) async {},
      );
  final deleted = <int>[];
  int stops = 0;

  @override
  Future<void> stop() async {
    stops++;
    await super.stop();
  }

  @override
  Future<void> deleteDownload({
    required BiliDownloadEntryInfo entry,
    bool removeList = false,
    bool removeQueue = false,
    bool refresh = true,
    bool downloadNext = true,
  }) async {
    expect(removeList, isTrue);
    expect(refresh, isFalse);
    deleted.add(entry.cid);
  }
}

void main() {
  setUpAll(() async {
    localBoxes.localCache = await Hive.openBox('offline', bytes: Uint8List(0));
    localBoxes.watchProgress = await Hive.openBox<int>(
      'progress',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);

  test('stopping while scanning never registers listeners or publishes a late result', () async {
    final scan = Completer<DownloadSnapshot>();
    final queue = _Queue((_) => scan.future);
    final session = DownloadSession(queue);
    final stopping = session.stop();
    expect(session.stop(), same(stopping));
    scan.complete(DownloadSnapshot(completed: [entry(1, 1, 1)], waiting: []));
    await stopping;
    expect(queue.downloadList, isEmpty);
    expect(session.library.seasons, isEmpty);
    expect(queue.stops, 1);
  });

  test('batch deletion deduplicates entries and updates progress and continuation once', () async {
    final a = entry(1, 101, 1),
        b = entry(1, 102, 2)..entryDirPath = Directory.systemTemp.path,
        c = entry(2, 103, 1);
    final queue = _Queue(
      (_) async => DownloadSnapshot(completed: [a, b, c], waiting: []),
    );
    final session = DownloadSession(queue);
    addTearDown(session.stop);
    await session.ready;
    await localBoxes.watchProgress.putAll({
      '101': 6000,
      '102': 7000,
      '103': 8000,
    });
    await session.library.updateLastLocalPlayed(
      entry: b,
      progressMs: 7000,
      playContext: const DownloadVideoPlayContext.all(),
    );
    expect(localBoxes.localCache.get(LocalCacheKey.lastLocalPlayed), isNotNull);
    var events = 0;
    queue.changes.addListener(() => events++);
    await session.library.deleteEntries([a, b, a]);
    expect(queue.deleted, [101, 102]);
    expect(localBoxes.watchProgress.keys, ['103']);
    expect(localBoxes.localCache.get(LocalCacheKey.lastLocalPlayed), isNull);
    expect(events, 1);
    await session.library.deleteEntries([]);
    expect(events, 1);
  });
  test(
    'a slow availability check never revives cleared or replaced continuation',
    () async {
      final a = entry(3, 201, 1)..entryDirPath = 'slow';
      final b = entry(4, 202, 1)..entryDirPath = 'ready';
      final queue = _Queue(
        (_) async => DownloadSnapshot(completed: [a, b], waiting: []),
      );
      final folders = DownloadFolderService(queue);
      final slow = Completer<bool>();
      final waiting = Completer<void>();
      final store = DownloadLibraryService(
        queue,
        folders,
        directoryAvailable: (path) {
          if (path == 'slow') {
            waiting.complete();
            return slow.future;
          }
          return Future.value(true);
        },
      );
      addTearDown(() async {
        store.dispose();
        folders.dispose();
        await queue.stop();
      });
      await store.waitForInitialization;
      await localBoxes.watchProgress.putAll({'201': 7500, '202': 8000});
      final first = store.updateLastLocalPlayed(
        entry: a,
        progressMs: 7500,
        playContext: const DownloadVideoPlayContext.all(),
      );
      await waiting.future;
      await store.updateLastLocalPlayed(
        entry: b,
        progressMs: 8000,
        playContext: const DownloadVideoPlayContext.all(),
      );
      expect(store.continueTarget.value?.entry.cid, b.cid);
      slow.complete(true);
      await first;
      expect(store.continueTarget.value?.entry.cid, b.cid);
      await store.clearLastLocalPlayedIfCid(201);
      expect(store.continueTarget.value?.entry.cid, b.cid);
      await store.clearLastLocalPlayedIfCid(202);
      expect(store.continueTarget.value, isNull);
    },
  );

  test('page subscriptions can be removed within a notification', () {
    final changes = DownloadChanges();
    var calls = 0;
    void detach() {
      calls++;
      changes.removeListener(detach);
    }

    changes
      ..addListener(detach)
      ..addListener(() => calls++)
      ..publish()
      ..publish();
    expect(calls, 3);
    changes
      ..dispose()
      ..publish();
    expect(calls, 3);
  });
}
