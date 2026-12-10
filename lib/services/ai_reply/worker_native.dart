import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:isolate';

import 'package:anti_deepseek/anti_deepseek.dart';

typedef _Request = ({
  String? text,
  String? username,
  String? encoder,
  String? avatar,
  SendPort reply,
});
typedef Decisions = Map<String, Prediction>;

class ReplyInferenceWorker {
  static final supported = const {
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

  Future<SendPort>? _port;
  Timer? _idle;
  int _pending = 0;

  Future<SendPort> _start() async {
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_serve, ready.sendPort, debugName: 'anti-deepseek');
      return await ready.first as SendPort;
    } finally {
      ready.close();
    }
  }

  Future<Decisions> predict({
    String? text,
    String? username,
    String? encoder,
    String? avatar,
  }) async {
    _idle?.cancel();
    _pending++;
    final response = ReceivePort();
    SendPort? port;
    try {
      port = await (_port ??= _start())
        ..send((
          text: text,
          username: username,
          encoder: encoder,
          avatar: avatar,
          reply: response.sendPort,
        ));
      return await response.first as Decisions;
    } finally {
      response.close();
      if (--_pending == 0) {
        _idle = Timer(const Duration(seconds: 30), () {
          port?.send(null);
          _port = null;
        });
      }
    }
  }

  static Future<void> _serve(SendPort ready) async {
    final requests = ReceivePort();
    ready.send(requests.sendPort);
    AvatarDetector? detector;
    try {
      await for (final message in requests) {
        if (message == null) break;
        final request = message as _Request;
        final results = <String, Prediction>{};
        void evaluate(String key, Prediction Function() predict) {
          try {
            results[key] = predict();
          } catch (e) {
            results[key] = {'error': e.toString()};
          }
        }

        if (request.text case final text?) {
          evaluate('text', () => predictText(text));
        }
        if (request.username case final name?) {
          evaluate('username', () => predictUsername(name));
        }
        if (request.avatar case final path?) {
          evaluate(
            'image',
            () => (detector ??= AvatarDetector(request.encoder!)).predict(path),
          );
        }
        request.reply.send(results);
      }
    } finally {
      detector?.close();
      requests.close();
    }
  }
}
