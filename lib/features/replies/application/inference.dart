import 'package:pilinarafuture/features/replies/application/prediction_queue.dart';
import 'package:pilinarafuture/features/replies/application/review.dart';
import 'package:pilinarafuture/features/replies/data/avatar_model.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

/// Owns the two native workers and their queues. A model change invalidates
/// raw avatar entries without retiring the independent text worker.
final class ReplyInference {
  static final supported = ReplyInferenceWorker.supported;
  final _worker = ReplyInferenceWorker();
  final _avatarWorker = ReplyInferenceWorker();
  final _fast = PredictionQueue();
  final _avatars = PredictionQueue();
  late final model = ReplyAvatarModel(beforeRemove: _avatarWorker.reset);
  ReviewModels? _snapshot;
  bool _closed = false;

  ReviewModels get models {
    final current = _snapshot;
    if (current != null) return current;
    late final ReviewModels snapshot;
    snapshot = ReviewModels(
      version: ReplyAvatarModel.version,
      supported: supported,
      avatarInstalled: model.installed.value,
      fast: _predict,
      image: (sample, visible) => _predictImage(sample, snapshot, visible),
    );
    return _snapshot = snapshot;
  }

  void modelChanged() {
    _snapshot = null;
    _avatars
      ..clearAvatars()
      ..discardUnused();
  }

  void discardUnused() {
    _fast.discardUnused();
    _avatars.discardUnused();
  }

  Future<void> close() async {
    _closed = true;
    _fast.close();
    _avatars.close();
    model.dispose();
    await Future.wait([_worker.close(), _avatarWorker.close()]);
  }

  Future<Decisions> _predict(
    Visibility visible, {
    String? text,
    String? username,
  }) async {
    assert(username != null || text != null);
    if (username != null && text != null) {
      return _fast.sender(
        visible,
        (pending) => _worker.predict(
          username: pending.contains(ReviewStage.username) ? username : null,
          text: pending.contains(ReviewStage.text) ? text : null,
        ),
      );
    }
    final stage = username == null ? ReviewStage.text : ReviewStage.username;
    final value = await _fast.predict(
      stage,
      visible,
      () => _worker.predict(text: text, username: username),
    );
    return {stage.name: value};
  }

  Future<Json> _predictImage(
    ReplySample sample,
    ReviewModels snapshot,
    Visibility visible,
  ) async {
    bool current() =>
        !_closed && identical(_snapshot, snapshot) && snapshot.avatarInstalled;
    if (sample.avatar.trim().isEmpty) return {'skipped': '头像为空'};
    if (!current()) {
      return {'skipped': '未下载头像模型'};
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
            'image': {'skipped': '未下载头像模型'},
          };
        }
        return appPerformance.measure(
          Operation.commentImageModel,
          () => _avatarWorker.predict(
            avatar: file.path,
            encoder: model.file.path,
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
