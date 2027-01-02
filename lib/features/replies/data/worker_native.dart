import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:isolate';

import 'package:anti_deepseek/anti_deepseek.dart';

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/runtime/worker_channel.dart';

export 'package:anti_deepseek/anti_deepseek.dart' show verifyReviewFile;

typedef _Request = ({
  String? text,
  String? username,
  String? sender,
  Map<ReviewStage, InstalledModel> models,
  String? avatar,
});

class ReplyInferenceWorker {
  static final supported = const {
    Abi.androidArm,
    Abi.androidArm64,
    Abi.androidX64,
    Abi.iosArm64,
    Abi.iosX64,
    Abi.macosArm64,
    Abi.macosX64,
    Abi.linuxArm64,
    Abi.linuxX64,
    Abi.windowsX64,
  }.contains(Abi.current());

  static LocalDetector _open(InstalledModel model, {bool validate = false}) =>
      LocalDetector(
        switch (model.package.stage) {
          ReviewStage.text => ModelKind.text,
          ReviewStage.username => ModelKind.username,
          ReviewStage.image => ModelKind.image,
        },
        model.graph,
        sidecar: model.sidecar,
        validate: validate,
      );

  static Future<void> validate(InstalledModel model) => Isolate.run(
    () => _open(model, validate: true).close(),
    debugName: 'model-validation',
  );

  WorkerChannel<_Request, Decisions>? _worker;
  Timer? _idle;
  Future<void> _tail = Future.value();
  bool _closed = false;

  /// Serialize teardown with requests. Even a reset during startup must not
  /// close the new receive port or consume the next request's response.
  Future<void> reset() {
    if (_closed) return _tail;
    return _tail = _tail.then((_) => _shutdown());
  }

  Future<void> close() {
    final done = reset();
    _closed = true;
    return done;
  }

  Future<void> _shutdown() async {
    _idle?.cancel();
    final worker = _worker;
    _worker = null;
    await worker?.close();
  }

  // Serialize direct callers too: each response belongs to exactly one request.
  Future<Decisions> predict({
    required Map<ReviewStage, InstalledModel> models,
    String? text,
    String? username,
    String? sender,
    String? avatar,
  }) {
    if (_closed) return Future.error(StateError('推理线程已关闭'));
    final request = (
      text: text,
      username: username,
      sender: sender,
      models: models,
      avatar: avatar,
    );
    final result = _tail.then((_) => _send(request));
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<Decisions> _send(_Request request) async {
    _idle?.cancel();
    try {
      if (_worker == null) {
        final worker = WorkerChannel<_Request, Decisions>(
          'anti-deepseek',
          _serve,
        );
        await worker.start();
        _worker = worker;
      }
      final result = await _worker!.request(
        request,
        timeout: Duration(seconds: request.avatar == null ? 10 : 30),
      );
      _idle = Timer(const Duration(seconds: 30), reset);
      return result;
    } catch (_) {
      _worker?.abort();
      _worker = null;
      rethrow;
    }
  }

  static Future<void> _serve(SendPort ready) async {
    final requests = ReceivePort();
    ready.send(requests.sendPort);
    final sessions = <ReviewStage, (InstalledModel, LocalDetector)>{};
    try {
      await for (final message in requests) {
        if (message == null) break;
        final request = message as _Request;
        final results = <String, Json>{};
        void evaluate(ReviewStage stage, String? input) {
          if (input == null) return;
          final model = request.models[stage];
          if (model == null || model.package.stage != stage) {
            results[stage.name] = {'skipped': stage.missing};
            return;
          }
          try {
            var session = sessions[stage];
            if (session == null ||
                session.$1.graph != model.graph ||
                session.$1.sidecar != model.sidecar) {
              sessions.remove(stage)?.$2.close();
              sessions[stage] = session = (model, _open(model));
            }
            results[stage.name] = session.$2.predict(
              input,
              sender: stage == ReviewStage.text ? request.sender : null,
            );
          } catch (_) {
            sessions.remove(stage)?.$2.close();
            results[stage.name] = {'error': '模型推理失败'};
          }
        }

        evaluate(.text, request.text);
        evaluate(.username, request.username);
        evaluate(.image, request.avatar);
        ready.send(results);
      }
    } finally {
      for (final (_, detector) in sessions.values) {
        detector.close();
      }
      requests.close();
    }
  }
}
