import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/data/archive_client.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

final archiveSession = ArchiveSession();

/// The archive can be waiting on another browser tab's lock when the app
/// exits. A pending open must never create a new worker after shutdown.
final class ArchiveSession {
  DanmakuDownloadQueue? _queue;
  DanmakuDownloadQueue? get current => _closing == null ? _queue : null;
  late final Future<void> ready = _initialize();
  Future<void>? _closing;

  Future<void> _initialize() async {
    await initializeArchiveDatabase();
    if (_closing != null) return;
    final client = ArchiveClient();
    final queue = _queue = DanmakuDownloadQueue(
      DanmakuArchive(
        kIsWeb
            ? '/danmaku.sqlite'
            : p.join(appSupportDirPath, 'danmaku.sqlite'),
      ),
      fetch: client.fetch,
      cancel: client.close,
      isLoggedIn: () => activeAccounts.main.isLogin,
      accountRevision: () => activeAccounts.revision,
    );
    if (queue.isLoggedIn()) {
      await queue.resumeAfterLogin();
    } else {
      unawaited(queue.start());
    }
  }

  Future<void> close() => _closing ??= _queue?.close() ?? Future<void>.value();
}
