/// 规范化流式增量：服务层负责协议字段提取与 `<think>` 解析，
/// 控制器只负责把两个增量追加到当前助手消息
class AiStreamDelta {
  const AiStreamDelta({this.contentDelta = '', this.reasoningDelta = ''});

  /// 回答正文增量
  final String contentDelta;

  /// 思考内容增量
  final String reasoningDelta;
}
