import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:isolate';

import 'package:anti_deepseek/anti_deepseek.dart';

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/runtime/worker_channel.dart';

export 'package:anti_deepseek/anti_deepseek.dart' show verifyReviewFile;

// A queued call owns its exact model paths. The caller can replace an
// installation before the worker starts without changing this request.
// Keep catalog entries, checksums and unrelated stages off the isolate port.
typedef _Files = ({String graph, String? sidecar});
typedef _Input = ({String value, _Files? files});
typedef _Request = ({
  _Input? text,
  _Input? username,
  String? sender,
  _Input? avatar,
});

_Files _files(InstalledModel model) =>
    (graph: model.graph, sidecar: model.sidecar);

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

  static LocalDetector _open(
    ReviewStage stage,
    _Files model, {
    bool validate = false,
  }) => LocalDetector(
    switch (stage) {
      ReviewStage.text => ModelKind.text,
      ReviewStage.username => ModelKind.username,
      ReviewStage.image => ModelKind.image,
    },
    model.graph,
    sidecar: model.sidecar,
    validate: validate,
  );

  static Future<void> validate(InstalledModel model) => Isolate.run(
    () => _open(model.package.stage, _files(model), validate: true).close(),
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
    _Input? input(ReviewStage stage, String? value) {
      if (value == null) return null;
      final model = models[stage];
      return (
        value: value,
        files: model != null && model.package.stage == stage
            ? _files(model)
            : null,
      );
    }

    final request = (
      text: input(.text, text),
      username: input(.username, username),
      sender: text == null ? null : sender,
      avatar: input(.image, avatar),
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
    final sessions = <ReviewStage, (_Files, LocalDetector)>{};
    try {
      await for (final message in requests) {
        if (message == null) break;
        final request = message as _Request;
        final results = <String, Json>{};
        void evaluate(ReviewStage stage, _Input? input) {
          if (input == null) return;
          final model = input.files;
          if (model == null) {
            results[stage.name] = {'skipped': stage.missing};
            return;
          }
          try {
            var session = sessions[stage];
            if (session == null || session.$1 != model) {
              sessions.remove(stage)?.$2.close();
              sessions[stage] = session = (model, _open(stage, model));
            }
            results[stage.name] = session.$2.predict(
              input.value,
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
