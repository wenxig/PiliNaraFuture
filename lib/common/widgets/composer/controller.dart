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

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/domain/composer.dart';
import 'package:pilinarafuture/models/common/image_type.dart';

/// Flutter's undo history keeps TextEditingValue snapshots. Only a snapshot
/// from this controller may restore metadata. Clipboard and platform updates
/// with identical text never recreate a mention or a recipient.
final class _DraftValue extends TextEditingValue {
  _DraftValue(this.owner, this.document, TextEditingValue value)
    : super(
        text: document.text,
        selection: value.selection,
        composing: value.composing,
      );
  final Object owner;
  final RichDocument document;

  @override
  TextEditingValue copyWith({
    String? text,
    TextSelection? selection,
    TextRange? composing,
  }) {
    final copy = super.copyWith(
      text: text,
      selection: selection,
      composing: composing,
    );
    // Android clears the composition when it saves an undo entry.
    return copy.text == document.text
        ? _DraftValue(owner, document, copy)
        : copy;
  }
}

/// Adapts ordinary Flutter editing values to immutable application tokens.
/// No platform channel, delta protocol or widget build mutates the draft.
final class RichTextEditingController extends TextEditingController {
  factory RichTextEditingController({
    List<RichTextItem>? items,
    VoidCallback? onMention,
  }) => RichTextEditingController._(RichDocument(items), onMention);

  RichTextEditingController._(this._document, this.onMention)
    : super(text: _document.text);
  final VoidCallback? onMention;
  final _owner = Object();
  RichDocument _document;
  List<RichTextItem> get items => _document.items;
  String get rawText => _document.message;
  int get revision => _revision;
  int _revision = 0;

  bool overlaps(int start, int end) => _document.overlaps(start, end);

  void replace(int start, int end, RichTextItem item) {
    final range = _document.bounds(start, end);
    final next = _document.replace(range.start, range.end, item);
    _commit(
      next,
      TextEditingValue(
        text: next.text,
        selection: TextSelection.collapsed(
          offset: range.start + item.text.length,
        ),
      ),
    );
  }

  /// A restored draft can be edited before the focus node attaches. Append
  /// instead of losing that draft when Flutter's initial selection is -1.
  void insert(RichTextItem item, {bool replaceAt = false}) {
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : start;
    final eraseAt =
        replaceAt &&
        start == end &&
        start > 0 &&
        text.startsWith('@', start - 1) &&
        !overlaps(start - 1, start);
    replace(eraseAt ? start - 1 : start, end, item);
  }

  void _commit(RichDocument document, TextEditingValue update) {
    final metadataOnly = value == update;
    if (document != _document) _revision++;
    _document = document;
    super.value = _DraftValue(_owner, document, update);
    // Changing a mention ID can leave both the visible name and caret equal.
    if (metadataOnly) notifyListeners();
  }

  int caretFor(int offset) => _document.edge(offset);

  /// Single-line formatting may rebuild a plain TextEditingValue. Preserve
  /// provenance for the synchronous edit only, never for a later IME event.
  _DraftValue? _source;
  void applyUserEdit(TextEditingValue value, VoidCallback apply) {
    final prior = _source;
    _source = value is _DraftValue ? value : null;
    try {
      apply();
    } finally {
      _source = prior;
    }
  }

  @override
  set value(TextEditingValue incoming) {
    final previous = super.value;
    if (previous == incoming) return;
    final changed = previous.text != incoming.text;
    RichDocument next = _document;
    int Function(int)? remap;
    var mention = false;
    final snapshot = incoming is _DraftValue ? incoming : _source;
    if (changed &&
        snapshot != null &&
        identical(snapshot.owner, _owner) &&
        snapshot.text == incoming.text) {
      next = snapshot.document;
    } else if (changed) {
      final edit = changedRange(
        previous.text,
        incoming.text,
        selectionStart: previous.selection.start,
        selectionEnd: previous.selection.end,
        caret: incoming.selection.isCollapsed
            ? incoming.selection.extentOffset
            : -1,
      );
      final applied = _document.apply(edit);
      next = applied.document;
      remap = applied.offset;
      mention = edit.inserted == '@' && incoming.composing.isCollapsed;
    } else if (previous.isComposingRangeValid &&
        !previous.composing.isCollapsed &&
        incoming.composing.isCollapsed &&
        previous.composing.textInside(previous.text) == '@') {
      mention = true;
    }

    final current = incoming.selection;
    // Keyboard movement across an atomic span follows the arrow direction,
    // whereas taps, range handles and reverse drags use the closest edge.
    final directed = !changed && next.tokens.isNotEmpty && _arrowPressed;
    int edge(int offset, int prior) {
      final target = remap?.call(offset) ?? offset;
      return next.edge(
        target,
        direction: directed ? target.compareTo(prior) : 0,
      );
    }

    final extent = edge(current.extentOffset, previous.selection.extentOffset);
    final base = current.isCollapsed
        ? extent
        : edge(current.baseOffset, previous.selection.baseOffset);
    final selection = current.copyWith(baseOffset: base, extentOffset: extent);
    var composing = TextRange.empty;
    if (incoming.isComposingRangeValid && !incoming.composing.isCollapsed) {
      final start =
          remap?.call(incoming.composing.start) ?? incoming.composing.start;
      final end = remap?.call(incoming.composing.end) ?? incoming.composing.end;
      if (start >= 0 &&
          start < end &&
          end <= next.text.length &&
          !next.overlaps(start, end)) {
        composing = TextRange(start: start, end: end);
      }
    }
    final update = incoming.copyWith(
      text: next.text,
      selection: selection,
      composing: composing,
    );
    if (!changed && previous == update) return;
    _commit(next, update);
    if (mention &&
        selection.isCollapsed &&
        selection.start > 0 &&
        next.text.startsWith('@', selection.start - 1)) {
      onMention?.call();
    }
  }

  static bool get _arrowPressed {
    final keys = HardwareKeyboard.instance;
    return keys.isLogicalKeyPressed(LogicalKeyboardKey.arrowRight) ||
        keys.isLogicalKeyPressed(LogicalKeyboardKey.arrowLeft) ||
        keys.isLogicalKeyPressed(LogicalKeyboardKey.arrowUp) ||
        keys.isLogicalKeyPressed(LogicalKeyboardKey.arrowDown);
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (_document.tokens.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final spans = <InlineSpan>[];
    final primary = Theme.of(context).colorScheme.primary;
    final rich = TextStyle(color: primary);
    const underline = TextStyle(decoration: TextDecoration.underline);
    final composition = withComposing ? value.composing : TextRange.empty;
    for (final item in items) {
      switch (item.type) {
        case .text:
          if (!composition.isCollapsed &&
              composition.start >= item.start &&
              composition.end <= item.end) {
            final from = composition.start - item.start;
            final to = composition.end - item.start;
            if (from > 0) {
              spans.add(TextSpan(text: item.text.substring(0, from)));
            }
            spans.add(
              TextSpan(text: item.text.substring(from, to), style: underline),
            );
            if (to < item.text.length) {
              spans.add(TextSpan(text: item.text.substring(to)));
            }
          } else {
            spans.add(TextSpan(text: item.text));
          }
        case .emoji:
          if (item.emote case final image? when item.text.length == 1) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Semantics(
                  label: item.rawText,
                  image: true,
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: NetworkImgLayer(
                      src: image.url,
                      width: 22,
                      height: 22,
                      type: ImageType.emote,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            );
          } else {
            spans.add(TextSpan(text: item.text));
          }
        case .vote:
          final icon = item.text.startsWith(' ');
          if (icon) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.bar_chart_rounded,
                  size: 22,
                  color: primary,
                ),
              ),
            );
          }
          spans.add(
            TextSpan(
              text: icon ? item.text.substring(1) : item.text,
              style: rich,
            ),
          );
        case .at || .common || .latex:
          spans.add(TextSpan(text: item.text, style: rich));
      }
    }
    return TextSpan(style: style, children: spans);
  }
}
