import 'package:pilinarafuture/models_new/reply/sample.dart';

class ReplyInferenceWorker {
  static const supported = false;

  Future<void> reset() async {}
  Future<void> close() async {}

  Future<Decisions> predict({
    String? text,
    String? username,
    String? encoder,
    String? avatar,
  }) => Future.error(UnsupportedError('当前浏览器没有安装推理后端'));
}
