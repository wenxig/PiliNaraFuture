import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/replies/application/model_installer.dart';
import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

export 'package:pilinarafuture/features/replies/application/model_installer.dart'
    show ModelIssue, ModelJob, TestModel;

typedef Installation = ({ReviewStage? stage, ModelJob job, int percent});

/// Owns the I/O lifecycle. Progress only rebuilds download controls. The
/// review queue sees a single notification per successful activation/removal.
final class ModelLibrary extends ChangeNotifier {
  ModelLibrary({
    required this._store,
    required this._validate,
    this._source = const GitHubModelSource(),
    this.onChange,
    this.supported = true,
  });

  final ModelStore _store;
  final ModelSource _source;
  final TestModel _validate;
  late final _installer = ModelInstaller(_store, _source, _validate);
  final _paused = <ReviewStage, SavedDownload>{};
  SavedDownload? paused(ReviewStage stage) => _paused[stage];
  bool get canPause => canCancel && _progress?.job == ModelJob.download;
  bool _pausing = false;

  final Future<void> Function(ReviewStage)? onChange;
  final bool supported;
  final _active = <ReviewStage, InstalledModel>{};
  final _latest = {...bundledCatalog};
  final _issues = <ReviewStage, ModelIssue>{};
  Installation? _progress;
  Installation? get progress => _progress;
  ModelIssue? _catalogIssue;
  ModelIssue? get catalogIssue => _catalogIssue;
  ModelIssue? issue(ReviewStage stage) => _issues[stage];
  bool _checked = false;
  bool get checked => _checked;
  bool _ready = false;
  bool get ready => _ready;
  bool _hasEncoder = false;
  bool _disposed = false;
  CancelToken? _cancel;
  Future<void>? _task;
  bool get canCancel => _cancel != null && !_cancel!.isCancelled;
  bool get busy => _progress != null;
  bool get hasLegacyEncoder =>
      _hasEncoder && _active[ReviewStage.image] == null;
  bool get empty => _active.isEmpty;
  Map<ReviewStage, InstalledModel> snapshot() => Map.unmodifiable(_active);
  InstalledModel? installed(ReviewStage stage) => _active[stage];
  ModelPackage latest(ReviewStage stage) => _latest[stage]!;
  bool updateAvailable(ReviewStage stage) {
    final prior = installed(stage)?.package;
    final next = latest(stage);
    return prior != null && next.newerThan(prior) && !next.sameWeights(prior);
  }

  /// Estimate remaining transfer bytes. A resumed file is checked in full.
  int downloadSize(ReviewStage stage) {
    if (_paused[stage] case final saved?) {
      return saved.package.bytes - saved.received;
    }
    final existing = _active[stage]?.package.files ?? const <ModelBlob>[];
    return latest(stage).files.fold(0, (total, blob) {
      if (existing.any((old) => old.sha256 == blob.sha256) ||
          (_hasEncoder && blob.sha256 == legacyEncoder.sha256)) {
        return total;
      }
      return total + blob.size;
    });
  }

  Future<void>? _opening;
  Future<void> open() => _opening ??= _restore();
  Future<void> _restore() async {
    if (supported && !_disposed) {
      for (final stage in ReviewStage.values) {
        if (_disposed) return;
        try {
          final model = await _store.restore(stage);
          if (_disposed) return;
          if (model != null) {
            _active[stage] = model;
            if (model.package.newerThan(latest(stage))) {
              _latest[stage] = model.package;
            }
          }
          if (stage == ReviewStage.image) {
            _hasEncoder =
                model?.package.graph.sha256 == legacyEncoder.sha256 ||
                model == null && await _store.valid(stage, legacyEncoder);
          }
          final pending = await _store.pending(stage);
          if (pending != null &&
              (model == null ||
                  pending.package.newerThan(model.package) &&
                      !pending.package.sameWeights(model.package)) &&
              !latest(stage).newerThan(pending.package)) {
            _paused[stage] = pending;
            if (pending.package.newerThan(latest(stage))) {
              _latest[stage] = pending.package;
            }
          }
          await _store.prune(stage, model, pending: _paused[stage]?.package);
        } on FormatException {
          _issues[stage] = ModelIssue.checksum;
        } on FileSystemException {
          _issues[stage] = ModelIssue.storage;
        }
      }
    }
    _ready = true;
    if (!_disposed) notifyListeners();
  }

  Future<void> refresh() => _run(null, ModelJob.checking, (token) async {
    _checked = false;
    final data = await _source.latest(token);
    if (token.isCancelled || _disposed) return;
    final catalog = ModelPackage.fromRelease(data);
    for (final entry in catalog.entries) {
      if (entry.value.newerThan(latest(entry.key))) {
        _latest[entry.key] = entry.value;
      }
    }
    _checked = true;
  });

  final _queue = <ReviewStage>{};
  bool queued(ReviewStage stage) => _queue.contains(stage);

  /// Consent is per selection. Cancelling one transfer also stops its queue.
  Future<void> installSelection(Set<ReviewStage> selection) async {
    if (_disposed || busy || _queue.isNotEmpty || !supported) return;
    _queue.addAll(selection);
    try {
      while (!_disposed && _queue.isNotEmpty) {
        final next = _queue.first;
        _queue.remove(next);
        await install(next);
      }
    } finally {
      _queue.clear();
    }
  }

  Future<void> install(ReviewStage stage) =>
      _run(stage, ModelJob.verify, (token) async {
        final next = _paused[stage]?.package ?? latest(stage);
        if (installed(stage) != null &&
            !updateAvailable(stage) &&
            !_paused.containsKey(stage)) {
          return;
        }
        var interrupted = false;
        try {
          final model = await _installer.prepare(
            next,
            token,
            (job, percent) => _show(stage, job, percent),
          );
          if (model == null || token.isCancelled || _disposed) return;
          _cancel = null;
          _show(stage, ModelJob.activate);
          await _store.activate(next);
          _active[stage] = model;
          if (stage == ReviewStage.image) {
            _hasEncoder = next.graph.sha256 == legacyEncoder.sha256;
          }
          if (!_disposed) await onChange?.call(stage);
        } catch (error) {
          interrupted = _networkError(error);
          rethrow;
        } finally {
          _paused.remove(stage);
          if (token.isCancelled ? _pausing : interrupted) {
            final pending = await _store.pending(stage);
            if (pending != null && (_pausing || pending.received > 0)) {
              _paused[stage] = pending;
            }
          }
          await _clean(stage);
        }
      });

  static bool _networkError(Object error) =>
      error is DioException ||
      error is HttpException ||
      error is SocketException;

  Future<void> _clean(ReviewStage stage) => _store.prune(
    stage,
    installed(stage),
    pending: _paused[stage]?.package,
    remove:
        installed(stage) == null &&
        !(stage == ReviewStage.image && _hasEncoder),
  );

  Future<void> discard(ReviewStage stage) =>
      _run(stage, ModelJob.remove, (_) async {
        if (_paused.remove(stage) != null) await _clean(stage);
      });

  Future<void> remove(ReviewStage stage) =>
      _run(stage, ModelJob.remove, (_) async {
        await _store.deactivate(stage);
        _paused.remove(stage);
        final old = _active.remove(stage);
        if (old != null && !_disposed) await onChange?.call(stage);
        await _store.prune(stage, null, remove: true);
        if (stage == ReviewStage.image) _hasEncoder = false;
      });

  Future<void> _run(
    ReviewStage? stage,
    ModelJob job,
    Future<void> Function(CancelToken) work,
  ) async {
    if (_disposed || !supported) return;
    if (!_ready) await open();
    if (_disposed || busy) return;
    final token = CancelToken();
    if (job != ModelJob.remove) _cancel = token;
    if (stage == null) {
      _catalogIssue = null;
    } else {
      _issues.remove(stage);
    }
    final done = Completer<void>();
    _task = done.future;
    _show(stage, job);
    try {
      if (!token.isCancelled) await work(token);
    } catch (error) {
      if (!token.isCancelled) {
        final issue = switch (error) {
          ModelIssue failure => failure,
          FileSystemException() => ModelIssue.storage,
          _ when _networkError(error) => ModelIssue.network,
          FormatException() =>
            stage == null ? ModelIssue.incompatible : ModelIssue.checksum,
          _ => ModelIssue.incompatible,
        };
        if (stage == null) {
          _catalogIssue = issue;
        } else {
          _issues[stage] = issue;
        }
      }
    } finally {
      _cancel = null;
      _pausing = false;
      _progress = null;
      _task = null;
      done.complete();
      if (!_disposed) notifyListeners();
    }
  }

  void pause() {
    if (!canPause) return;
    _pausing = true;
    cancel();
  }

  void cancel() {
    if (!canCancel) return;
    _queue.clear();
    _cancel!.cancel();
    _show(_progress?.stage, _pausing ? ModelJob.pausing : ModelJob.cancelling);
  }

  void _show(ReviewStage? stage, ModelJob job, [int percent = 0]) {
    if (_disposed) return;
    final next = (stage: stage, job: job, percent: percent);
    if (next == _progress) return;
    _progress = next;
    notifyListeners();
  }

  Future<void> close() async {
    if (!_disposed) dispose();
    await _opening;
    await _task;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (canPause) {
      pause();
    } else {
      cancel();
    }
    super.dispose();
  }
}
