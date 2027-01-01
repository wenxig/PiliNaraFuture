import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/replies/application/model_installer.dart';
import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

export 'package:pilinarafuture/features/replies/application/model_installer.dart'
    show ModelIssue, ModelJob, TestModel;

typedef Installation = ({ReviewStage? stage, ModelJob job, int percent});

enum _Action {
  check(ModelJob.checking, Operation.modelCheck),
  install(ModelJob.verify, Operation.modelInstall),
  remove(ModelJob.remove, Operation.modelRemove);

  const _Action(this.job, this.operation);
  final ModelJob job;
  final Operation operation;
}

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

  /// Use the package chosen before a pause even if a newer one is available.
  ModelPackage _target(ReviewStage stage) =>
      paused(stage)?.package ?? latest(stage);

  Iterable<ModelBlob> _missing(ReviewStage stage) sync* {
    final pending = paused(stage);
    final existing = installed(stage)?.package.files ?? const <ModelBlob>[];
    for (final blob in _target(stage).files) {
      final present = pending != null
          ? pending.complete.contains(blob.asset)
          : existing.any((old) => old.sha256 == blob.sha256) ||
                _hasEncoder && blob.sha256 == legacyEncoder.sha256;
      if (!present) yield blob;
    }
  }

  /// Estimate remaining transfer bytes. Every complete file is reverified.
  int downloadSize(ReviewStage stage) {
    if (paused(stage) case final saved?) {
      return saved.package.bytes - saved.received;
    }
    return _missing(stage).fold(0, (total, blob) => total + blob.size);
  }

  final _limits = <String, ({DateTime until, Timer timer})>{};

  /// Do not block offline verification, removal or unrelated downloads.
  DateTime? retryAt(ReviewStage? stage) {
    if (_limits.isEmpty) return null;
    if (stage == null) return _limits[modelCatalogUri.host]?.until;
    DateTime? last;
    final package = _target(stage);
    for (final blob in _missing(stage)) {
      for (final location in modelLocations(package, blob)) {
        final until = _limits[location.uri.host]?.until;
        if (until != null && (last == null || last.isBefore(until))) {
          last = until;
        }
      }
    }
    return last;
  }

  void _defer(ModelRateLimit limit) {
    if (_disposed) return;
    _limits[limit.host]?.timer.cancel();
    _limits[limit.host] = (
      until: DateTime.now().add(limit.delay),
      timer: Timer(limit.delay, () {
        _limits.remove(limit.host);
        if (!_disposed) notifyListeners();
      }),
    );
  }

  Future<void>? _opening;
  Future<void> open() => _opening ??= supported && !_disposed
      ? appPerformance.measure(
          Operation.modelRestore,
          _restore,
          classify: (_) => _issues.isEmpty ? .success : .failed,
          cancelled: () => _disposed,
        )
      : _restore();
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

  Future<void> refresh() => _run(null, .check, (token) async {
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
      _run(stage, .install, (token) async {
        final next = _target(stage);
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
          await appPerformance.measure(Operation.modelActivate, () async {
            await _store.activate(next);
            _active[stage] = model;
            if (stage == ReviewStage.image) {
              _hasEncoder = next.graph.sha256 == legacyEncoder.sha256;
            }
            if (!_disposed) await onChange?.call(stage);
          });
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
      error is ModelRateLimit ||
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

  Future<void> discard(ReviewStage stage) => _run(stage, .remove, (_) async {
    if (_paused.remove(stage) != null) await _clean(stage);
  });

  Future<void> remove(ReviewStage stage) => _run(stage, .remove, (_) async {
    await _store.deactivate(stage);
    _paused.remove(stage);
    final old = _active.remove(stage);
    if (old != null && !_disposed) await onChange?.call(stage);
    await _store.prune(stage, null, remove: true);
    if (stage == ReviewStage.image) _hasEncoder = false;
  });

  Future<void> _run(
    ReviewStage? stage,
    _Action action,
    Future<void> Function(CancelToken) work,
  ) async {
    if (_disposed || !supported) return;
    if (!_ready) await open();
    if (_disposed || busy) return;
    if (action != .remove && retryAt(stage) != null) return;
    if (action == .install &&
        stage != null &&
        installed(stage) != null &&
        !updateAvailable(stage) &&
        !_paused.containsKey(stage)) {
      return;
    }
    final token = CancelToken();
    if (action != .remove) _cancel = token;
    if (stage == null) {
      _catalogIssue = null;
    } else {
      _issues.remove(stage);
    }
    final done = Completer<void>();
    _task = done.future;
    _show(stage, action.job);
    try {
      if (!token.isCancelled) {
        await appPerformance.measure(
          action.operation,
          () => work(token),
          cancelled: () => token.isCancelled,
        );
      }
    } catch (error) {
      if (error is ModelRateLimit) {
        _defer(error);
      } else if (!token.isCancelled) {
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
    for (final entry in _limits.values) {
      entry.timer.cancel();
    }
    _limits.clear();
    if (canPause) {
      pause();
    } else {
      cancel();
    }
    super.dispose();
  }
}
