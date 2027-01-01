import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/downloads/application/backend.dart';
import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/bili_download_media_file_info.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/download/download_service.dart';

import 'download_index_test.dart' show entry;

Type2File _track(String name) => Type2File(
  id: 1,
  baseUrl: name,
  bandwidth: 0,
  codecid: 0,
  size: 0,
  md5: '',
  noRexcode: false,
  width: 640,
  height: 360,
  dashDrmType: 0,
);

OfflineMedia _media({int quality = 80, bool audio = true}) => OfflineMedia(
  quality: quality,
  description: 'quality',
  info: Type2(
    video: [_track('picture')],
    audio: audio ? [_track('sound')] : null,
  ),
);

final class _Transfer {
  _Transfer(this.entry, this.track, this.token, this.progress);
  final BiliDownloadEntryInfo entry;
  final OfflineTrack track;
  final CancelToken token;
  final DownloadProgress? progress;
  final result = Completer<Outcome>();
}

final class _Backend implements DownloadBackend {
  final tokens = <CancelToken>[];
  final reads = <Completer<OfflineMedia>>[];
  final transfers = <_Transfer>[];
  final updates = <(Completer<bool>, CancelToken)>[];
  final ready = Completer<void>();
  final launched = Completer<void>();
  final next = Completer<void>();
  Completer<bool>? before;
  Completer<void>? preparing;
  final prepared = Completer<void>();
  bool autoResolve = true;
  bool autoTransfer = false;
  bool audio = true;
  int started = 0;

  @override
  Future<bool> danmaku(BiliDownloadEntryInfo entry, CancelToken token) {
    started++;
    tokens.add(token);
    return before?.future ?? Future.value(true);
  }

  @override
  Future<OfflineMedia> resolve(BiliDownloadEntryInfo entry, CancelToken token) {
    final signal = Completer<OfflineMedia>();
    reads.add(signal);
    if (autoResolve) signal.complete(_media(audio: audio));
    if (!ready.isCompleted) ready.complete();
    return signal.future;
  }

  @override
  Future<void> prepare(
    BiliDownloadEntryInfo entry,
    OfflineMedia media,
    CancelToken token, {
    required bool cachePlayInfo,
  }) async {
    if (!prepared.isCompleted) prepared.complete();
    await preparing?.future;
  }

  @override
  Future<Outcome> transfer(
    BiliDownloadEntryInfo entry,
    OfflineTrack track,
    CancelToken token, {
    DownloadProgress? progress,
  }) {
    final request = _Transfer(entry, track, token, progress);
    transfers.add(request);
    if (transfers.length == (audio ? 2 : 1)) launched.complete();
    if (transfers.length == (audio ? 4 : 2)) next.complete();
    if (autoTransfer) {
      progress?.call(90, 90);
      request.result.complete(Outcome.success);
    }
    return request.result.future;
  }

  @override
  Future<bool> refresh(
    BiliDownloadEntryInfo entry,
    DownloadPart part,
    CancelToken token,
  ) {
    final job = Completer<bool>();
    updates.add((job, token));
    return job.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late _Backend backend;
  late DownloadService queue;
  late BiliDownloadEntryInfo a, b, archived;
  File metadata(BiliDownloadEntryInfo entry) =>
      File('${entry.entryDirPath}/entry.json');
  Future<Map<String, dynamic>> snapshot(BiliDownloadEntryInfo item) async =>
      jsonDecode(await metadata(item).readAsString()) as Map<String, dynamic>;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pili_queue');
    backend = _Backend();
    Future<BiliDownloadEntryInfo> create(int cid, {bool done = false}) async {
      final item = entry(1, cid, cid)
        ..pageDirPath = '${root.path}/1'
        ..entryDirPath = '${root.path}/1/c_$cid'
        ..isCompleted = done
        ..downloadedBytes = done ? 40 : 0;
      final file = metadata(item);
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(item));
      return item;
    }

    a = await create(1);
    b = await create(2);
    archived = await create(3, done: true);
    queue = DownloadService(
      directory: root.path,
      saveDirectory: (_) async {},
      cachePlayInfo: true,
      backend: backend,
      scan: (directory) async => directory == root.path
          ? DownloadSnapshot(completed: [archived], waiting: [a, b])
          : const DownloadSnapshot(),
    );
    await queue.waitForInitialization;
  });
  tearDown(() async {
    appPerformance.clear();
    backend
      ..autoTransfer = true
      ..autoResolve = true;
    if (backend.before case final value? when !value.isCompleted) {
      value.complete(false);
    }
    if (backend.preparing case final value? when !value.isCompleted) {
      value.complete();
    }
    for (final read in backend.reads) {
      if (!read.isCompleted) read.complete(_media());
    }
    for (final transfer in backend.transfers) {
      if (!transfer.result.isCompleted) {
        transfer.result.complete(Outcome.cancelled);
      }
    }
    for (final (update, _) in backend.updates) {
      if (!update.isCompleted) update.complete(false);
    }
    await queue.stop();
    await root.delete(recursive: true);
  });

  test('pause during lookup and immediately retry the same CID: only the new request may open files', () async {
    backend.autoResolve = false;
    appPerformance.start();
    final pending = queue.queueDownload(a);
    await backend.ready.future;
    expect(queue.queueDownload(a), same(pending));
    expect(a.status, DownloadStatus.getPlayUrl);
    final stop = queue.cancelDownload(isDelete: false);
    expect(backend.tokens.single.isCancelled, isTrue);
    expect(a.status, DownloadStatus.pause);
    backend.autoResolve = true;
    final retry = queue.queueDownload(a);
    backend.reads.single.complete(_media(quality: 32));
    await Future.wait([stop, pending]);
    await backend.launched.future;
    expect(backend.reads, hasLength(2));
    expect(backend.transfers, hasLength(2));
    expect(a.preferedVideoQuality, 80);
    expect(a.pageData?.width, 640);
    final video = backend.transfers.first;
    video.progress!(14, 91);
    final pause = queue.cancelDownload(isDelete: false);
    video.progress!(55, 800);
    for (final request in backend.transfers) {
      request.result.complete(Outcome.success);
    }
    await Future.wait([pause, retry]);
    expect(a.status, DownloadStatus.pause);
    final stored = await snapshot(a);
    expect(
      [
        stored['downloaded_bytes'],
        stored['total_bytes'],
        stored['is_completed'],
      ],
      [14, 91, false],
    );
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(
      report.operations[Operation.downloadPrepare]!.outcomes[Outcome.cancelled],
      1,
    );
    expect(jsonEncode(report.toJson()), isNot(contains(root.path)));
  });

  test(
    'A to B to A while draining an uncancellable step never starts B',
    () async {
      final before = backend.before = Completer<bool>();
      final first = queue.queueDownload(a);
      await Future<void>.delayed(Duration.zero);
      final obsolete = queue.queueDownload(b);
      final last = queue.queueDownload(a);
      expect(backend.tokens.single.isCancelled, isTrue);
      before.complete(true);
      await Future.wait([first, obsolete]);
      await backend.launched.future;
      expect(backend.tokens.length, 2);
      expect(
        backend.transfers.every((item) => identical(item.entry, a)),
        isTrue,
      );
      for (final request in backend.transfers) {
        request.result.complete(Outcome.failed);
      }
      await last;
      expect(a.status, DownloadStatus.failDownload);
      expect(b.status, DownloadStatus.wait);
    },
  );

  for (final soundFirst in [true, false]) {
    test(
      'audio first=$soundFirst publishes exactly one completion and starts the next entry once',
      () async {
        final task = queue.queueDownload(a);
        await backend.launched.future;
        final video = backend.transfers.first;
        final sound = backend.transfers.last;
        video.progress!(54, 90);
        (soundFirst ? sound : video).result.complete(Outcome.success);
        await Future<void>.delayed(Duration.zero);
        expect(a.isCompleted, isFalse);
        expect(
          a.status,
          soundFirst
              ? DownloadStatus.downloading
              : DownloadStatus.audioDownloading,
        );
        (soundFirst ? video : sound).result.complete(Outcome.success);
        await task;
        await backend.next.future;
        expect(queue.downloadList, [a, archived]);
        expect(queue.waitDownloadQueue.peek(), [b]);
        expect(queue.curDownload.peek(), same(b));
        expect(backend.transfers, hasLength(4));
        final stored = await snapshot(a);
        expect(
          [
            stored['downloaded_bytes'],
            stored['total_bytes'],
            stored['is_completed'],
          ],
          [90, 90, true],
        );
        video.progress!(7, 120);
        expect(b.downloadedBytes, 0);
        for (final request in backend.transfers.skip(2)) {
          request.result.complete(Outcome.failed);
        }
        await queue.queueDownload(b);
      },
    );
  }

  test('audio error before video completion is preserved and does not advance the queue', () async {
    final task = queue.queueDownload(a);
    await backend.launched.future;
    backend.transfers.last.result.completeError(StateError('private'));
    backend.transfers.first.result.complete(Outcome.success);
    await task;
    expect(a.status, DownloadStatus.failDownloadAudio);
    expect(a.isCompleted, isFalse);
    expect(queue.waitDownloadQueue.peek(), [a, b]);
    expect(backend.reads.length, 1);
  });

  test('deletion drains pending sidecar writes and late data cannot resurrect files', () async {
    final writing = backend.preparing = Completer<void>();
    final task = queue.queueDownload(a);
    await backend.prepared.future;
    final deleting = queue.deleteDownload(
      entry: a,
      removeQueue: true,
      downloadNext: false,
    );
    expect(backend.tokens.single.isCancelled, isTrue);
    await queue.queueDownload(a);
    writing.complete();
    await Future.wait([task, deleting]);
    expect(Directory(a.entryDirPath).existsSync(), isFalse);
    expect(metadata(b).existsSync(), isTrue);
    expect(queue.waitDownloadQueue.peek(), [b]);
    expect(backend.transfers, isEmpty);
    expect(queue.curCid, isNull);
  });

  test('deleting a library group retains unfinished parts and drains an ongoing update', () async {
    final first = queue.updatePlayInfo(archived);
    final second = queue.updatePlayInfo(archived);
    final (result, token) = backend.updates.single;
    final deleting = queue.deletePage(pageDirPath: a.pageDirPath);
    await token.whenCancel;
    result.complete(true);
    expect(await first, isFalse);
    expect(await second, isFalse);
    await deleting;
    expect(metadata(archived).existsSync(), isFalse);
    expect(metadata(a).existsSync(), isTrue);
    expect(metadata(b).existsSync(), isTrue);
    expect(queue.downloadList, isEmpty);
    expect(await queue.updateVolume(archived), isFalse);
  });

  test('directory changes cancel preparation and reject a stale entry with the same CID', () async {
    backend.autoResolve = false;
    final task = queue.queueDownload(a);
    await backend.ready.future;
    final changed = queue.changeDirectory('${root.path}/next');
    await backend.tokens.single.whenCancel;
    backend.reads.single.complete(_media());
    await Future.wait([task, changed]);
    final other = entry(1, 1, 1);
    queue.waitDownloadQueue.add(other);
    await queue.queueDownload(a);
    expect(queue.curCid, isNull);
    expect(backend.transfers, isEmpty);
    expect((await snapshot(a))['is_completed'], isFalse);
  });

  test(
    'a failed completion write cannot publish or select the next entry',
    () async {
      backend.audio = false;
      final task = queue.queueDownload(a);
      await backend.launched.future;
      await Directory(a.entryDirPath).delete(recursive: true);
      backend.transfers.single.result.complete(Outcome.success);
      await task;
      expect(a.isCompleted, isFalse);
      expect(a.status, DownloadStatus.failDownload);
      expect(queue.downloadList, [archived]);
      expect(queue.curDownload.peek(), same(a));
    },
  );

  test('video-only downloads drain automatically and persist both completion markers', () async {
    backend
      ..audio = false
      ..autoTransfer = true;
    final finished = Completer<void>();
    queue.changes.addListener(() {
      if (queue.waitDownloadQueue.peek().isEmpty && !finished.isCompleted) {
        finished.complete();
      }
    });
    await queue.queueDownload(a);
    await finished.future;
    expect(queue.downloadList, [b, a, archived]);
    expect(backend.transfers.length, 2);
    expect((await snapshot(a))['has_dash_audio'], isFalse);
    expect((await snapshot(b))['is_completed'], isTrue);
  });

  test(
    'shutdown cancels both tracks and retains a resumable partial file',
    () async {
      final task = queue.queueDownload(a);
      await backend.launched.future;
      backend.transfers.first.progress!(15, 90);
      final closing = queue.stop();
      for (final request in backend.transfers) {
        expect(request.token.isCancelled, isTrue);
        request.result.complete(Outcome.cancelled);
      }
      await Future.wait([closing, task]);
      expect((await snapshot(a))['downloaded_bytes'], 15);
      expect(a.status, DownloadStatus.pause);
      expect(backend.started, 1);
    },
  );
}
