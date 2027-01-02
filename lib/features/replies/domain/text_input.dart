final _replyPrefixes = RegExp(
  r'^(?:\s*回[复覆]\s*[@＠]\s*[^@\s＠:：][^@＠:：\r\n]*[:：])+\s*',
);

// API metadata covers longer names and names with spaces or emoji. The
// fallback also handles old responses and literal @ mentions without metadata.
const _fallbackName = r'[\p{L}\p{M}\p{N}_\-]+';
const _address = r'[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+';
const _url = r'https?://[^\s<>()，。！？、；]+';
final _plainMentions = _mentionPattern('');

RegExp _mentionPattern(String names) =>
    RegExp('$_url|$_address|[@＠]($names$_fallbackName)', unicode: true);

/// Prepares only the text model input. The original comment stays untouched
/// for display, keyword rules and logs.
String prepareAiReplyText(String text, Set<String> mentions) {
  if (!text.contains('@') && !text.contains('＠')) return text;
  final body = text.replaceFirst(_replyPrefixes, '');
  if (!body.contains('@') && !body.contains('＠')) return body;

  final names = mentions.where((name) => name.trim().isNotEmpty).toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final pattern = names.isEmpty
      ? _plainMentions
      : _mentionPattern(
          '(?:${names.map(RegExp.escape).join('|')})'
          r'(?![\p{L}\p{M}\p{N}_\-])|',
        );

  final ids = <String, int>{};
  return body.replaceAllMapped(pattern, (match) {
    final name = match[1];
    if (name == null) return match[0]!;
    return '@用户${ids.putIfAbsent(name, () => ids.length + 1)}';
  });
}
