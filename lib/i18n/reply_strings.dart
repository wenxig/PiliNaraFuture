import 'package:pilinarafuture/i18n/strings.dart';

// The raw labels remain unchanged in the settings and exported feedback.
// Translate only when rendering them, and pass unknown server text through.
String replyReason(Object? raw) {
  final value = raw?.toString() ?? '';
  final key = switch (value) {
    '早于时间基线' => 'reply.reason.1',
    '评论屏蔽用户' => 'reply.reason.2',
    '评论白名单' => 'reply.reason.3',
    '全局黑名单' => 'reply.reason.4',
    '命中 @ 屏蔽规则' => 'reply.reason.5',
    '带货评论' => 'reply.reason.6',
    'UP 主自己的评论' => 'reply.reason.7',
    '置顶评论' => 'reply.reason.8',
    'UP 主点赞' => 'reply.reason.9',
    'UP 主参与回复' => 'reply.reason.10',
    '低于评论等级要求' => 'reply.reason.11',
    '命中评论关键词' => 'reply.reason.12',
    '评论复制简介' => 'reply.reason.13',
    '用户名为空' => 'reply.reason.14',
    '过滤未启用' => 'reply.reason.15',
    '设备架构不支持' => 'reply.reason.16',
    '评论正文为空' => 'reply.reason.17',
    '发送者模型判定匹配' => 'reply.reason.18',
    '正文置信度超过过滤阈值' => 'reply.reason.19',
    '正文置信度未超过过滤阈值' => 'reply.reason.20',
    '正文置信度已超过直接过滤阈值' => 'reply.reason.21',
    '用户名模型判定匹配' => 'reply.reason.22',
    '用户名模型未判定匹配' => 'reply.reason.23',
    '头像置信度超过过滤阈值' => 'reply.reason.24',
    '头像置信度未超过过滤阈值' => 'reply.reason.25',
    '规则未运行' => 'reply.reason.26',
    '头像为空' => 'reply.reason.27',
    '未下载头像模型' => 'reply.reason.28',
    '评论已离开' => 'reply.reason.29',
    '未下载正文模型' => 'reply.reason.30',
    '未下载用户名模型' => 'reply.reason.31',
    '模型推理失败' => 'reply.reason.32',
    _ => null,
  };
  return key == null ? value : tr(key);
}

String replyPresetLabel(Object? raw) {
  final value = raw?.toString() ?? '';
  final key = switch (value) {
    '正文先行' => 'reply.preset.1',
    '激进' => 'reply.preset.2',
    '发送者先行' => 'reply.preset.3',
    '纯正文' => 'reply.preset.4',
    '自定义' => 'reply.preset.5',
    _ => null,
  };
  return key == null ? value : tr(key);
}
