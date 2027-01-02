import 'dart:io';

import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/application/prediction_queue.dart';
import 'package:pilinarafuture/features/replies/application/review.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

/// Owns the two native workers and their queues. A model change invalidates
/// raw avatar entries without retiring the independent text worker.
final class ReplyInference {
  ReplyInference({required this.onChanged});

  final void Function() onChanged;
  static final supported = ReplyInferenceWorker.supported;
  final _worker = ReplyInferenceWorker();
  final _avatarWorker = ReplyInferenceWorker();
  final _fast = PredictionQueue();
  final _avatars = PredictionQueue();
  bool _closed = false;
  int _generation = 0;
  int get generation => _generation;
  ReviewModels? _snapshot;
  ModelLibrary? _library;
  ModelLibrary get library => _library ??= ModelLibrary(
    store: ModelStore.lazy(
      () => Directory(path.join(appSupportDirPath, 'anti-deepseek')),
    ),
    supported: supported,
    validate: ReplyInferenceWorker.validate,
    onChange: _changed,
  );

  ReviewModels get models {
    assert(library.ready);
    return _snapshot ??= _capture(library.snapshot());
  }

  ReviewModels _capture(Map<ReviewStage, InstalledModel> files) {
    final generation = _generation;
    return ReviewModels(
      versions: Map.unmodifiable({
        for (final entry in files.entries) entry.key: entry.value.package.tag,
      }),
      supported: supported,
      fast: (visible, {text, username, sender}) => _predict(
        files,
        visible,
        text: text,
        username: username,
        sender: sender,
      ),
      image: (sample, visible) => _predictImage(
        sample,
        files,
        visible,
        generation,
      ),
    );
  }

  Future<void> _changed(ReviewStage stage) async {
    if (_closed) return;
    invalidate();
    final pending = (stage == ReviewStage.image ? _avatarWorker : _worker)
        .reset();
    onChanged();
    await pending;
  }

  void invalidate() {
    _generation++;
    _snapshot = null;
    _avatars.clearAvatars();
    discardUnused();
  }

  void discardUnused() {
    _fast.discardUnused();
    _avatars.discardUnused();
  }

  Future<void> close() async {
    _closed = true;
    _fast.close();
    _avatars.close();
    await Future.wait([
      ?_library?.close(),
      _worker.close(),
      _avatarWorker.close(),
    ]);
  }

  Future<Decisions> _predict(
    Map<ReviewStage, InstalledModel> files,
    Visibility visible, {
    String? sender,
    String? text,
    String? username,
  }) async {
    assert(username != null || text != null);
    if (username != null && text != null) {
      return _fast.sender(
        visible,
        (pending) => _worker.predict(
          models: files,
          sender: sender,
          username: pending.contains(ReviewStage.username) ? username : null,
          text: pending.contains(ReviewStage.text) ? text : null,
        ),
      );
    }
    final stage = username == null ? ReviewStage.text : ReviewStage.username;
    final value = await _fast.predict(
      stage,
      visible,
      () => _worker.predict(
        models: files,
        text: text,
        sender: sender,
        username: username,
      ),
    );
    return {stage.name: value};
  }

  Future<Json> _predictImage(
    ReplySample sample,
    Map<ReviewStage, InstalledModel> files,
    Visibility visible,
    int generation,
  ) async {
    bool current() =>
        !_closed &&
        _generation == generation &&
        files.containsKey(ReviewStage.image);
    if (sample.avatar.trim().isEmpty) return {'skipped': '头像为空'};
    if (!current()) {
      return {'skipped': ReviewStage.image.missing};
    }
    final url = sample.avatar.http2https;
    final oid = sample.oid;
    return _avatars.predict(
      .image,
      () => current() ? visible() : null,
      () async {
        final file = await appPerformance.measure(
          Operation.commentImageLoad,
          () => CacheManager.manager
              .getSingleFile(url)
              .timeout(const Duration(seconds: 10)),
        );
        if (!current()) {
          return {
            'image': {'skipped': ReviewStage.image.missing},
          };
        }
        return appPerformance.measure(
          Operation.commentImageModel,
          () => _avatarWorker.predict(
            avatar: file.path,
            models: files,
          ),
          classify: (output) => PredictionQueue.valid(.image, output['image'])
              ? .success
              : .failed,
        );
      },
      avatar: oid.isEmpty || oid == 'null' || oid == '0' ? null : (oid, url),
    );
  }
}
