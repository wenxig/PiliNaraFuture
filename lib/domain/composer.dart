/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

/// The IME owns composing ranges. Only application metadata lives here.
enum RichTextType { text, at, emoji, vote, common, latex }

final class InlineEmote {
  const InlineEmote({required this.url, required this.width, double? height})
    : height = height ?? width;
  final String url;
  final double width;
  final double height;
}

/// UTF-16 offsets use the exact same string as the text input client.
/// An image takes one placeholder, a vote icon takes the first space.
final class RichTextItem {
  const RichTextItem(
    this.text, {
    this.type = .text,
    this.start = 0,
    String? rawText,
    this.emote,
    this.id,
  }) : _raw = rawText;

  final String text;
  final RichTextType type;
  final int start;
  final InlineEmote? emote;
  final String? id;
  final String? _raw;
  int get end => start + text.length;
  String get rawText => _raw ?? text;
  String get message => switch (type) {
    .at || .latex => text,
    _ => rawText,
  };
  RichTextItem at(int offset) => start == offset
      ? this
      : RichTextItem(
          text,
          type: type,
          start: offset,
          rawText: _raw,
          emote: emote,
          id: id,
        );
}

/// A single contiguous change between two values sent by a platform keyboard.
/// Prefer the caret or selected range to disambiguate identical neighbours.
typedef TextEdit = ({int start, int end, String inserted});

TextEdit changedRange(
  String before,
  String after, {
  required int selectionStart,
  required int selectionEnd,
  required int caret,
}) {
  final delta = after.length - before.length;
  TextEdit? candidate(int start, int end) {
    final newEnd = end + delta;
    if (start < 0 ||
        start > end ||
        end > before.length ||
        newEnd < start ||
        newEnd > after.length) {
      return null;
    }
    if (!after.startsWith(before.substring(0, start)) ||
        !after.endsWith(before.substring(end))) {
      return null;
    }
    return (start: start, end: end, inserted: after.substring(start, newEnd));
  }

  if (selectionStart != selectionEnd) {
    final selected = candidate(selectionStart, selectionEnd);
    if (selected != null) return selected;
  }
  if (caret >= 0) {
    final atCaret = candidate(
      caret - (delta > 0 ? delta : 0),
      caret - (delta < 0 ? delta : 0),
    );
    if (atCaret != null) return atCaret;
  }
  final atSelection = candidate(selectionStart, selectionEnd);
  if (atSelection != null) return atSelection;
  int start = 0, end = before.length, afterEnd = after.length;
  while (start < end &&
      start < afterEnd &&
      before.codeUnitAt(start) == after.codeUnitAt(start)) {
    start++;
  }
  while (start < end &&
      start < afterEnd &&
      before.codeUnitAt(end - 1) == after.codeUnitAt(afterEnd - 1)) {
    end--;
    afterEnd--;
  }
  return (start: start, end: end, inserted: after.substring(start, afterEnd));
}

/// An immutable snapshot shares untouched tokens with its predecessor.
/// Plain runs are materialized only for rendering or sending a message.
final class RichDocument {
  RichDocument._(this.text, this.tokens);
  factory RichDocument([Iterable<RichTextItem>? source]) {
    final buffer = StringBuffer();
    final rich = <RichTextItem>[];
    if (source != null) {
      for (final part in source) {
        if (part.text.isEmpty) continue;
        if (part.type != .text) rich.add(part.at(buffer.length));
        buffer.write(part.text);
      }
    }
    return RichDocument._(buffer.toString(), List.unmodifiable(rich));
  }

  final String text;
  final List<RichTextItem> tokens;
  late final List<RichTextItem> items = List.unmodifiable(_parts());
  late final String message = tokens.isEmpty
      ? text
      : items.map((part) => part.message).join();

  Iterable<RichTextItem> _parts() sync* {
    int cursor = 0;
    for (final item in tokens) {
      if (cursor < item.start) {
        yield RichTextItem(text.substring(cursor, item.start), start: cursor);
      }
      yield item;
      cursor = item.end;
    }
    if (cursor < text.length) {
      yield RichTextItem(text.substring(cursor), start: cursor);
    }
  }

  /// A tap picks the nearer edge. A directional key must step over the whole
  /// token or repeated arrow presses would leave the caret stuck.
  int edge(int offset, {int direction = 0}) {
    if (offset < 0) return -1;
    if (offset >= text.length) return text.length;
    for (final token in tokens) {
      if (token.start >= offset) break;
      if (token.end > offset) {
        final right = direction == 0
            ? offset * 2 > token.start + token.end
            : direction > 0;
        return right ? token.end : token.start;
      }
    }
    return offset;
  }

  bool overlaps(int start, int end) =>
      tokens.any((item) => item.start < end && item.end > start);

  ({int start, int end}) bounds(int start, int end) {
    RangeError.checkValidRange(start, end, text.length);
    if (start == end) {
      final point = edge(start);
      return (start: point, end: point);
    }
    return (start: edge(start, direction: -1), end: edge(end, direction: 1));
  }

  /// Deleting even one character of a mention, formula, or vote removes
  /// the entire token. Offsets after the replacement move by its net length.
  RichDocument replace(int start, int end, RichTextItem inserted) {
    final range = bounds(start, end);
    final shift = inserted.text.length - (range.end - range.start);
    return RichDocument._(
      text.replaceRange(range.start, range.end, inserted.text),
      List.unmodifiable([
        for (final token in tokens)
          if (token.end <= range.start) token,
        if (inserted.text.isNotEmpty && inserted.type != .text)
          inserted.at(range.start),
        for (final token in tokens)
          if (token.start >= range.end) token.at(token.start + shift),
      ]),
    );
  }

  /// Remap the IME's selection and composing coordinates after an edit was
  /// widened to atomic boundaries. Preserve direction by mapping both ends.
  ({RichDocument document, int Function(int) offset}) apply(TextEdit change) {
    final (:start, :end, :inserted) = change;
    final range = bounds(start, end);
    final result = replace(range.start, range.end, RichTextItem(inserted));
    final left = start - range.start;
    final right = range.end - end;
    int offset(int value) {
      if (value < 0) return -1;
      if (start == end && value >= start && value <= start + inserted.length) {
        return value - left;
      }
      if (value <= range.start) return value;
      if (value <= start) return range.start;
      if (value <= start + inserted.length) return value - left;
      if (value <= start + inserted.length + right) {
        return range.start + inserted.length;
      }
      return value - left - right;
    }

    return (document: result, offset: offset);
  }
}
