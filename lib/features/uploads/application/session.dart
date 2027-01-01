import 'dart:async';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

Outcome uploadOutcome(UploadResult value) => switch (value.status) {
  .accepted => Outcome.success,
  .cancelled => Outcome.cancelled,
  .uncertain => Outcome.incomplete,
  .failed => Outcome.failed,
};

enum UploadPhase { preparing, transferring, assembling, submitting }

typedef UploadVideo = Future<UploadResult> Function(
  VideoSubmission submission,
  Account account,
  UploadJob job,
);

/// Cancellation ends when the final submission starts. After that point a
/// lost response cannot tell the user whether the server accepted the post.
final class UploadJob {
  UploadJob._(this.name);
  final String name;
  final _phase = signal(UploadPhase.preparing);
  final _progress = signal(0.0);
  final _result = signal<UploadResult?>(null);
  final _cancelling = signal(false);
  final _finished = Completer<UploadResult>();
  CancelToken? _token = CancelToken();
  CancelToken get token => _token!;

  ReadonlySignal<UploadPhase> get phase => _phase;
  ReadonlySignal<double> get progress => _progress;
  ReadonlySignal<UploadResult?> get result => _result;
  ReadonlySignal<bool> get cancelling => _cancelling;
  Future<UploadResult> get done => _finished.future;
  bool get _submitted => _phase.peek() == UploadPhase.submitting;
  bool get acceptsProgress =>
      _token != null &&
      !token.isCancelled &&
      _phase.peek() == UploadPhase.transferring;
  bool cancel() {
    if (_submitted || _token == null || token.isCancelled) return false;
    _cancelling.value = true;
    token.cancel();
    return true;
  }

  void check() {
    if (token.cancelError case final error?) throw error;
  }

  void advance(UploadPhase next, double fraction) {
    if (_token == null || next.index < _phase.peek().index) return;
    check();
    _phase.value = next;
    if (fraction.isFinite && fraction > _progress.peek()) {
      _progress.value = fraction.clamp(0, 1);
    }
    check();
  }

  void _complete(UploadResult value) {
    // Dio associates the most recent request with the token. Release it
    // before retaining a finished row in the activity list.
    _token = null;
    if (value.ok) _progress.value = 1;
    _result.value = value;
    _finished.complete(value);
  }
}

/// One app-owned collection, partitioned by continuous main-account session.
/// Navigation leaves transfers running. Sign-out discards the activity list
/// and cancels all work that has not already crossed the submission boundary.
final class VideoUploads {
  VideoUploads(this._upload, this._accounts) {
    _accounts.mainRevision.addListener(_switched);
  }

  final UploadVideo _upload;
  final AccountSelection _accounts;
  final _jobs = signal<List<UploadJob>>(const []);
  final _active = <UploadJob>{};
  ReadonlySignal<List<UploadJob>> get jobs => _jobs;
  bool _closed = false;
  static const _history = 5;

  void _switched() {
    final prior = _jobs.peek();
    _jobs.value = const [];
    for (final job in prior) {
      job.cancel();
    }
  }

  UploadJob start(VideoSubmission input) {
    if (_closed) throw StateError('Upload session closed');
    final job = UploadJob._(input.file.name);
    final owner = _accounts.captureMain();
    _active.add(job);
    _jobs.value = [job, ..._jobs.peek()];
    unawaited(_run(input, job, owner));
    return job;
  }

  Future<void> _run(
    VideoSubmission input,
    UploadJob job,
    MainSession owner,
  ) async {
    final result = await appPerformance.measure(
      Operation.videoUpload,
      () async {
        try {
          job.check();
          final result = await _upload(input, owner.account, job);
          if (!job._submitted) job.check();
          return result;
        } catch (_) {
          if (job._submitted) {
            return UploadResult(.uncertain, message: tr('upload.uncertain'));
          }
          if (job.token.isCancelled) {
            return UploadResult(.cancelled, message: tr('upload.cancelled'));
          }
          return UploadResult(.failed, message: tr('upload.failed'));
        }
      },
      classify: uploadOutcome,
    );
    _active.remove(job);
    job._complete(result);
    if (_closed || !owner.current) return;
    final current = _jobs.peek();
    var finished = 0;
    final retained = [
      for (final item in current)
        if (item._result.peek() == null || ++finished <= _history) item,
    ];
    if (retained.length != current.length) _jobs.value = retained;
  }

  void dismiss(UploadJob job) {
    if (job._result.peek() != null) {
      _jobs.value = _jobs
          .peek()
          .where((item) => !identical(job, item))
          .toList();
    }
  }

  Future<void>? _closing;
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    _accounts.mainRevision.removeListener(_switched);
    _jobs.value = const [];
    final tasks = _active.toList();
    for (final job in tasks) {
      job.token.cancel();
    }
    await Future.wait(tasks.map((job) => job.done));
  }
}
