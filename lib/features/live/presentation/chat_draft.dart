import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';

typedef LiveMessage = ({String text, int replyMid, String replyId, bool emote});

LiveMessage chatMessage(Iterable<RichTextItem> items) {
  final text = StringBuffer();
  int mid = 0;
  String id = '';
  for (final item in items) {
    if (item.type == .at) {
      mid = int.tryParse(item.rawText) ?? 0;
      id = mid > 0 ? item.id ?? '' : '';
    } else {
      text.write(item.rawText);
    }
  }
  return (text: text.toString(), replyMid: mid, replyId: id, emote: false);
}

/// One room and account own the draft. A still animating older route cannot
/// save into a new editor, even if it is for the same room.
final class LiveChatDraft {
  int? _room;
  Object? _owner;
  int _revision = 0;
  List<RichTextItem>? _items;

  void reset() {
    _revision++;
    _owner = null;
    _room = null;
    _items = null;
  }

  ChatEditor begin(
    int room,
    Object actor, {
    List<RichTextItem>? initial,
    required bool Function() active,
  }) {
    if (room != _room || !identical(actor, _owner)) reset();
    _room = room;
    _owner = actor;
    final revision = ++_revision;
    bool current() => revision == _revision && active();
    return ChatEditor._(
      (initial ?? _items)?.map((item) => item.copy()).toList(),
      current,
      (items) {
        if (!current()) return;
        _items = items.isEmpty
            ? null
            : items.map((item) => item.copy()).toList();
      },
    );
  }
}

final class ChatEditor {
  const ChatEditor._(this.initial, this.active, this.save);
  final List<RichTextItem>? initial;
  final bool Function() active;
  final void Function(List<RichTextItem>) save;
}
