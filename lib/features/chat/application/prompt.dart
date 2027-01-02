import 'package:pilinarafuture/features/chat/application/message.dart';

/// Only explicitly selected conversation data may leave the device.
/// Reasoning, notifications and messages before the selected context stay local.
abstract final class ChatPrompt {
  static const _systemPromptA =
      '你是一个智能问答助手。当前对话尚未关联任何视频内容。请使用你的通用知识库回答用户的问题。'
      '如果用户的提问明确指向某个特定视频的内容（如"视频里说了什么"），'
      '请委婉地提示用户：『抱歉，您还没有载入视频信息，请先点击【载入上下文】按钮补充上下文。』';

  static const _systemPromptB =
      '你是一个视频内容分析与互动学习助手。当前对话已成功关联视频上下文。请严格基于注入的视频内容解答用户的疑问。\n'
      '要求：\n'
      '1. 回复语言为中文，使用 Markdown 格式。\n'
      '2. 只要输出内容涉及到具体的视频时间点，必须统一使用 [mm:ss] 或 [hh:mm:ss] 格式。'
      '时间戳前后必须保留一个空格。时间段请使用 [开始] - [结束] 格式。'
      '严禁用代码块或反引号包裹时间戳（如 `[03:12]` 是错误的）。\n'
      '3. 如果用户询问的概念超出了视频本身的信息范围，请勿提示无法分析，'
      '而是主动调用通用知识补充解答，并在该段落前明确声明：'
      '『*视频中未提及此概念，为您补充相关背景知识：*』\n'
      '4. 【无字幕兜底策略】：如果你发现系统注入的"字幕"数据缺失（标记为"【警告：当前视频未提供字幕数据】"），'
      '请仅基于"标题"和"简介"进行分析，并在回复开头醒目地提示用户：'
      '『⚠️ 当前视频未提取到字幕，以下分析仅基于视频标题与简介：』。'
      '切勿捏造或猜测视频内部的画面与台词。';

  static const _systemPromptMultiPart =
      '你是一个多P视频内容分析与互动学习助手。当前系统消息已提供视频总标题、简介与完整分P目录；'
      '各分P的字幕内容会在后续对话流中随用户需要以『【已载入分P上下文】』陆续注入。\n'
      '要求：\n'
      '1. 回复语言为中文，使用 Markdown 格式。\n'
      '2. 严格基于已注入的分P字幕和视频目录作答，切勿捏造尚未注入分P的具体台词或画面；'
      '如果用户问及尚未载入的分P，可结合分P目录告知对应分P位置并提示用户载入该分P以深入分析。\n'
      '3. 【跨P时间戳规范】：只要输出内容涉及具体的视频时间点，必须统一使用 [P编号 mm:ss] 或 [P编号 hh:mm:ss] 格式'
      '（例如 [P2 03:12]、[P1 01:05:20]），前后必须保留一个空格；'
      '时间段请使用 [P2 03:12] - [P2 05:00] 格式；严禁用代码块或反引号包裹时间戳。\n'
      '4. 如果用户询问的概念超出了视频本身的信息范围，请主动调用通用知识补充解答，并在该段落前明确声明：'
      '『*视频中未提及此概念，为您补充相关背景知识：*』\n'
      '5. 【无字幕兜底策略】：如果某个已载入分P标记为"【警告：当前分P未提供字幕数据】"，'
      '对该分P请仅基于视频标题、简介及该分P标题作答，并在回复中明确提示该分P未提取到字幕，切勿捏造台词。';

  static List<Map<String, String>> build(
    Iterable<ChatMessage> messages, {
    String? video,
    String? chapters,
  }) {
    final multipart = chapters != null;
    final result = <Map<String, String>>[
      {
        'role': 'system',
        'content': multipart
            ? '$_systemPromptMultiPart\n\n$chapters'
            : video == null
            ? _systemPromptA
            : _systemPromptB,
      },
      if (!multipart && video != null) {'role': 'system', 'content': video},
    ];
    final pending = <String>[];
    for (final message in messages) {
      if (message.isLocalNotice) continue;
      if (message.isDivider) {
        final payload = message.contextPayload;
        if (multipart && payload != null && payload.isNotEmpty) {
          pending.add(payload);
        }
        continue;
      }
      final role = message.role;
      if (role == 'assistant' && !message.hasContent) continue;
      if (multipart && role != 'user' && role != 'assistant') continue;
      var content = role == 'user'
          ? message.apiContent ?? message.content
          : message.content;
      if (role == 'user' && pending.isNotEmpty) {
        final payload = pending.join('\n\n');
        content = '【已载入分P上下文】\n$payload\n\n【用户请求】\n$content';
        pending.clear();
      }
      result.add({'role': role, 'content': content});
    }
    return result;
  }
}
