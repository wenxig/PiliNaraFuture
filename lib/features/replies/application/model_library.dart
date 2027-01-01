import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

enum ModelJob { checking, download, verify, test, activate, remove, cancelling }

enum ModelIssue { network, checksum, incompatible, storage }

typedef Installation = ({ReviewStage? stage, ModelJob job, int percent});
typedef TestModel = Future<void> Function(InstalledModel model);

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

  /// Display only bytes that are not already verified on this device.
  int downloadSize(ReviewStage stage) {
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
          await _store.prune(stage, model);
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
        final next = latest(stage);
        if (installed(stage) != null && !updateAvailable(stage)) return;
        final keepLegacy = _hasEncoder;
        try {
          var complete = 0;
          final size = downloadSize(stage);
          for (final blob in next.files) {
            if (token.isCancelled) return;
            if (await _store.valid(stage, blob)) continue;
            if (token.isCancelled) return;
            await _store.write(stage, blob, (part) async {
              void report(int received) {
                if (token.isCancelled) return;
                final percent = size == 0
                    ? 0
                    : ((complete + received) * 100 ~/ size).clamp(0, 100);
                _show(stage, ModelJob.download, percent);
              }

              report(0);
              if (token.isCancelled) throw token.cancelError!;
              await appPerformance.measure(
                Operation.modelDownload,
                () => _source.transfer(next, blob, part, token, report),
                classify: (_) => token.isCancelled ? .cancelled : .success,
              );
              if (token.isCancelled) throw token.cancelError!;
              complete += blob.size;
              _show(stage, ModelJob.verify);
              final valid = await appPerformance.measure(
                Operation.modelVerify,
                () => ModelStore.verify(part, blob),
                classify: (ok) => ok ? .success : .failed,
              );
              if (!valid) throw ModelIssue.checksum;
              if (token.isCancelled) throw token.cancelError!;
            });
          }
          if (token.isCancelled) return;
          final model = _store.locate(next);
          _show(stage, ModelJob.test);
          if (token.isCancelled) return;
          try {
            await appPerformance.measure(
              Operation.modelValidate,
              () => _validate(model),
            );
          } catch (_) {
            throw ModelIssue.incompatible;
          }
          if (token.isCancelled || _disposed) return;
          _cancel = null;
          _show(stage, ModelJob.activate);
          await _store.activate(next);
          _active[stage] = model;
          if (stage == ReviewStage.image) {
            _hasEncoder = next.graph.sha256 == legacyEncoder.sha256;
          }
          if (!_disposed) await onChange?.call(stage);
        } finally {
          await _store.prune(
            stage,
            installed(stage),
            remove: installed(stage) == null && !keepLegacy,
          );
        }
      });

  Future<void> remove(ReviewStage stage) =>
      _run(stage, ModelJob.remove, (_) async {
        await _store.deactivate(stage);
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
          DioException() => ModelIssue.network,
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
      _progress = null;
      _task = null;
      done.complete();
      if (!_disposed) notifyListeners();
    }
  }

  void cancel() {
    if (!canCancel) return;
    _queue.clear();
    _cancel!.cancel();
    _show(_progress?.stage, ModelJob.cancelling);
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
    cancel();
    super.dispose();
  }
}
