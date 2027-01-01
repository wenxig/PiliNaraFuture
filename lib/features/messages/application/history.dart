import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/grpc/bilibili/im/interfaces/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart';

/// Holds the cursor and indexes for one conversation. Only the owner of the
/// latest request may advance it. The wire message list is never edited.
final class MessageHistory {
  final _keys = <Int64>{};
  final _sequences = <Int64>{};
  final _recalled = <Int64>{};
  final _emotes = <String, EmotionInfo>{};
  Int64? cursor;
  bool ended = false;
  RegExp? _pattern;

  RegExp get pattern => _pattern ??= _emotes.isEmpty
      ? Constants.urlRegex
      : RegExp(
          [
            Constants.urlRegex.pattern,
            ..._emotes.keys.map(RegExp.escape),
          ].join('|'),
        );

  EmotionInfo? emote(String text) => _emotes[text];

  bool recalled(Msg row) =>
      row.msgStatus == 1 || _recalled.contains(row.msgKey);
  void confirmRecall(Int64 key) => _recalled.add(key);

  List<Msg> append(RspSessionMsg page, {required bool refresh}) {
    if (refresh) {
      cursor = null;
      _keys.clear();
      _sequences.clear();
      _emotes.clear();
      _pattern = null;
      // A refresh in flight may predate a successful recall.
    }
    final previous = cursor;
    final next = page.messages.lastOrNull?.msgSeqno;
    ended =
        page.hasMore == 0 ||
        next == null ||
        next <= Int64.ZERO ||
        (previous != null && next >= previous);
    cursor = next;
    for (final item in page.eInfos) {
      if (item.text.isNotEmpty && !_emotes.containsKey(item.text)) {
        _emotes[item.text] = item;
        _pattern = null;
      }
    }
    final rows = <Msg>[];
    for (final msg in page.messages) {
      if (msg.msgType == MsgType.EN_MSG_TYPE_DRAW_BACK.value) continue;
      if (msg.msgKey != Int64.ZERO) {
        if (!_keys.add(msg.msgKey)) continue;
      } else if (msg.msgSeqno != Int64.ZERO && !_sequences.add(msg.msgSeqno)) {
        continue;
      }
      rows.add(msg);
    }
    return rows;
  }

  /// A lone quota warning is local to the conversation and is never read back.
  static Int64? acknowledgement(RspSessionMsg page) {
    final last = page.messages.lastOrNull;
    if (last == null ||
        last.msgSeqno == Int64.ZERO ||
        page.messages.length == 1 &&
            last.msgType == 18 &&
            last.msgSource == 18) {
      return null;
    }
    return last.msgSeqno;
  }
}
