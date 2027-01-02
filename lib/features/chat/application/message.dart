import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/state/signals.dart';

/// 已载入到 AI 对话上下文中的单个分P元信息（只增不减，重置时清空）。
class LoadedPartContext {
  final int cid;
  final int page;
  final String title;
  final int? durationSeconds;
  final bool hasSubtitle;
  final int charCount;

  const LoadedPartContext({
    required this.cid,
    required this.page,
    required this.title,
    this.durationSeconds,
    required this.hasSubtitle,
    required this.charCount,
  });
}

class ChatMessage {
  final String role; // 'user' | 'assistant' | 'system'
  final _StreamText _content;
  final String? templateName;
  final bool isDivider;

  /// 仅用于前端展示的本地提示消息（如无字幕提示），不出站发送给 API。
  final bool isLocalNotice;

  /// 分割线展示文案（为空时界面回退为「已载入视频上下文」）。
  final String? dividerText;

  /// 挂在上下文载入分割线上的分P字幕负载：不在界面渲染，
  /// 出站组装请求时合并附着到紧随其后的 user 消息正文开头。
  final String? contextPayload;

  /// 发送给 API 时的实际正文（如模板分析在多P下附加的聚焦范围提示）；
  /// 为空时直接使用 [content]，UI 展示始终使用 [templateName] / [content]。
  final String? apiContent;

  /// 多P场景下该助手消息的默认归属分P（当时间戳未显式标明分P且前文无线索时兜底）。
  final int? defaultPartPage;

  final _reasoning = _StreamText();
  final Duration Function() _now;
  Signal<ChatMessage>? _updates;
  bool _streaming;
  bool _hasReasoning = false;
  Duration? _start;
  Duration? _duration;
  bool isReasoningExpanded = false;
  bool isReasoningFullHeight = false;

  ChatMessage({
    required this.role,
    required String content,
    bool isStreaming = false,
    this.templateName,
    this.isDivider = false,
    this.isLocalNotice = false,
    this.dividerText,
    this.contextPayload,
    this.apiContent,
    this.defaultPartPage,
    this._now = elapsedTime,
  }) : _streaming = isStreaming,
       _content = _StreamText(content);

  ReadonlySignal<ChatMessage> get updates => _updates ??= signal(this);
  void changed() => _updates?.notifyMutation();

  String get content => _content.text;
  String get reasoningContent => _reasoning.text;
  bool get isStreaming => _streaming;
  bool get hasContent => _content.isNotEmpty;
  bool get hasReasoning => _hasReasoning;
  bool get timing => _start != null && _duration == null;
  double get reasoningSeconds {
    final start = _start;
    if (start == null) return 0;
    return (_duration ?? (_now() - start)).inMilliseconds / 1000;
  }

  /// A stream event may contain both fields. Commit them together so readers
  /// never see an expanded reasoning card after the first answer arrived.
  void accept({String content = '', String reasoning = ''}) {
    if (!_streaming || (content.isEmpty && reasoning.isEmpty)) return;
    if (reasoning.isNotEmpty) {
      if (_start == null && !hasContent) {
        _start = _now();
        isReasoningExpanded = true;
        isReasoningFullHeight = false;
      }
      _reasoning.append(reasoning);
      _hasReasoning = _hasReasoning || reasoning.trim().isNotEmpty;
    }
    if (content.isNotEmpty) {
      if (!hasContent) {
        _freeze();
        isReasoningExpanded = false;
      }
      _content.append(content);
    }
    changed();
  }

  void _freeze() {
    if (timing) _duration = _now() - _start!;
  }

  void finish() {
    if (!_streaming) return;
    _streaming = false;
    _freeze();
    changed();
  }
}

/// Most decoder events arrive between paints. Only copy the prefix when a
/// consumer actually needs the whole string. Repeated reads reuse the snapshot.
final class _StreamText {
  _StreamText([this._snapshot = '']);
  String _snapshot;
  StringBuffer? _pending;

  bool get isNotEmpty => _snapshot.isNotEmpty || _pending != null;

  void append(String delta) => (_pending ??= StringBuffer()).write(delta);

  String get text {
    if (_pending case final pending?) {
      _snapshot += pending.toString();
      _pending = null;
    }
    return _snapshot;
  }
}
