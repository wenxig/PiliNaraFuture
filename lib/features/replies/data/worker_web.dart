import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';

Future<bool> verifyReviewFile(String path, int size, String expected) =>
    Future.error(UnsupportedError('当前浏览器没有安装推理后端'));

class ReplyInferenceWorker {
  static const supported = false;

  static Future<void> validate(InstalledModel model) =>
      Future.error(UnsupportedError('当前浏览器没有安装推理后端'));

  Future<void> reset() async {}
  Future<void> close() async {}

  Future<Decisions> predict({
    required Map<ReviewStage, InstalledModel> models,
    String? text,
    String? username,
    String? sender,
    String? avatar,
  }) => Future.error(UnsupportedError('当前浏览器没有安装推理后端'));
}
