typedef Decisions = Map<String, Map<String, dynamic>>;

class ReplyInferenceWorker {
  static const supported = false;

  Future<Decisions> predict({
    String? text,
    String? username,
    String? encoder,
    String? avatar,
  }) => Future.error(UnsupportedError('当前浏览器没有安装推理后端'));
}
