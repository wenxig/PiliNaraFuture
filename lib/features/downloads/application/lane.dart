import 'dart:async';

import 'package:dio/dio.dart';
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';

/// Each attempt owns every request, including the metadata stage. Identity
/// distinguishes a retry from its predecessor even when the file is the same.
final class DownloadAttempt {
  DownloadAttempt._(this.entry);
  final BiliDownloadEntryInfo entry;
  final token = CancelToken();
  final _finished = Completer<void>();
  Future<void> get done => _finished.future;
  bool _retired = false;
  bool get cancelled => _retired || token.isCancelled;
  bool delete = false;
  void check() {
    if (token.cancelError case final error?) throw error;
  }

  void cancel({bool deleting = false}) {
    delete = delete || deleting;
    if (!cancelled) token.cancel();
  }
}

/// One writer per queue. Cancellation is synchronous, then the previous
/// owner drains all disk writes before another attempt can open any file.
final class DownloadLane {
  final _lock = Lock();
  DownloadAttempt? _selected;
  DownloadAttempt? _running;
  bool get busy => _selected != null;
  BiliDownloadEntryInfo? get selected => _selected?.entry;

  Future<void> start(
    BiliDownloadEntryInfo entry,
    Future<void> Function(DownloadAttempt) run,
  ) {
    if (identical(selected, entry) && !_selected!.cancelled) {
      return _selected!.done;
    }
    _selected?.cancel();
    final attempt = _selected = DownloadAttempt._(entry);
    attempt._finished.complete(
      _lock.synchronized(() async {
        if (attempt.cancelled) return;
        _running = attempt;
        try {
          await run(attempt);
        } finally {
          attempt._retired = true;
          _running = null;
          if (identical(attempt, _selected)) {
            _selected = null;
          }
        }
      }),
    );
    return attempt.done;
  }

  Future<void> stop({BiliDownloadEntryInfo? only, bool deleting = false}) {
    bool matches(DownloadAttempt attempt) =>
        only == null || identical(only, attempt.entry);
    final selected = _selected;
    if (selected != null && matches(selected)) {
      _selected = null;
      selected.cancel(deleting: deleting);
    }
    final running = _running;
    if (running != null && matches(running)) {
      running.cancel(deleting: deleting);
      return running.done;
    }
    return Future.value();
  }
}
