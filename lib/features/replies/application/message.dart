import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Content;

enum ReplyPart { plain, emote, mention, vote, timestamp, reference, topic, url }

typedef ReplyToken = (ReplyPart, String);

/// The grammar for plain messages is shared. Only metadata contributes
/// literals, longest first, so "@abcd" cannot be captured as "@ab".
abstract final class ReplyMessage {
  static const _clock = r'(\d+(?:[:：]\d+){0,2})';
  static const _vote = r'(\{vote:\d+\})';
  static final _grammar = '$_clock|$_vote|(${Constants.urlRegex.pattern})';
  static final _common = RegExp(_grammar);
  static final _separator = RegExp('[:：]');

  static int? seconds(String clock) {
    var total = 0;
    for (final part in clock.split(_separator)) {
      final number = int.tryParse(part);
      if (number == null || number < 0 || number > 0x7fffffff) return null;
      total = total * 60 + number;
      if (total > 0x7fffffff) return null;
    }
    return total;
  }

  static List<ReplyToken> parse(Content content) {
    final text = content.message;
    final literals = [
      for (final key in content.emotes.keys)
        if (key.isNotEmpty) key,
      for (final key in content.topics.keys)
        if (key.isNotEmpty) '#$key#',
      for (final key in content.atNameToMid.keys)
        if (key.isNotEmpty) '@$key',
      for (final key in content.urls.keys)
        if (key.isNotEmpty) key,
    ];
    if (literals.isEmpty && !text.contains(':') && !text.contains('：')) {
      return [(ReplyPart.plain, text)];
    }
    literals.sort((a, b) => b.length.compareTo(a.length));
    final pattern = literals.isEmpty
        ? _common
        : RegExp(
            '(?:${literals.map(RegExp.escape).join('|')})|$_grammar',
          );
    final parts = <ReplyToken>[];
    late final seen = <String>{};
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      final token = match[0]!;
      final ReplyPart kind;
      if (match[1] != null) {
        // Consume a run of plain digits in one step even when it is very long.
        if (!token.contains(':') && !token.contains('：')) continue;
        kind = ReplyPart.timestamp;
      } else if (match[2] != null) {
        kind = ReplyPart.vote;
      } else if (match[3] != null) {
        kind = ReplyPart.url;
      } else if (content.emotes.containsKey(token)) {
        kind = ReplyPart.emote;
      } else if (token.startsWith('@') &&
          content.atNameToMid.containsKey(token.substring(1))) {
        kind = ReplyPart.mention;
      } else if (content.urls.containsKey(token) && seen.add(token)) {
        kind = ReplyPart.reference;
      } else if (token.startsWith('#') &&
          token.endsWith('#') &&
          token.length > 2 &&
          content.topics.containsKey(token.substring(1, token.length - 1))) {
        kind = ReplyPart.topic;
      } else if (Constants.urlRegex.hasMatch(token)) {
        kind = ReplyPart.url;
      } else {
        continue;
      }
      if (match.start > cursor) {
        parts.add((ReplyPart.plain, text.substring(cursor, match.start)));
      }
      parts.add((kind, token));
      cursor = match.end;
    }
    if (cursor < text.length || parts.isEmpty) {
      parts.add((ReplyPart.plain, text.substring(cursor)));
    }
    return parts;
  }
}
