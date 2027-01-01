import 'dart:collection';

import 'package:pilinarafuture/features/live/domain/event.dart';

/// Ordinals are contiguous in a window, including rows prepended by history.
/// The viewport can locate a retained row without scanning the list.
final class ChatLine {
  const ChatLine(this.ordinal, this.entry);
  final int ordinal;
  final ChatEntry entry;
}

typedef _MessageId = (bool, String);

_MessageId? _key(ChatEntry entry) {
  final id = switch (entry) {
    PublicMessage(:final message) => message.extra.id,
    PaidMessage(:final item) => item.id,
  };
  if (id is! int && id is! String) return null;
  final value = id.toString();
  return value.isEmpty || value == '0' ? null : (entry is PaidMessage, value);
}

/// Latest first. Deleted entries also leave the ID index. A late prefetch
/// can fill spare capacity, but it can never displace a newer live message.
final class ChatHistory {
  ChatHistory({this.capacity = 500}) : assert(capacity > 0);
  final int capacity;
  final _lines = ListQueue<ChatLine>();
  final _seen = <_MessageId>{};
  bool get isEmpty => _lines.isEmpty;
  int get length => _lines.length;
  int _last = 0;

  bool append(ChatEntry entry) {
    final id = _key(entry);
    if (id != null && !_seen.add(id)) return false;
    _lines.addFirst(ChatLine(++_last, entry));
    if (_lines.length > capacity) {
      final oldest = _lines.removeLast();
      if (_key(oldest.entry) case final oldId?) _seen.remove(oldId);
    }
    return true;
  }

  bool prepend(List<ChatEntry> older) {
    final before = length;
    for (final entry in older.reversed) {
      if (length == capacity) break;
      final id = _key(entry);
      if (id != null && !_seen.add(id)) continue;
      _lines.addLast(ChatLine(_last - length, entry));
    }
    return length != before;
  }

  List<ChatLine> snapshot() => List.unmodifiable(_lines);

  void clear() {
    _lines.clear();
    _seen.clear();
  }
}
