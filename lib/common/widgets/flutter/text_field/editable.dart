// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' as rendering;
import 'package:flutter/services.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';

/// Keeps mentions, votes and inline emoji together when selecting rich text.
class RenderEditable extends rendering.RenderEditable {
  RenderEditable({
    required this.controller,
    super.text,
    super.cursorColor,
    required super.startHandleLayerLink,
    required super.endHandleLayerLink,
    super.backgroundCursorColor,
    super.showCursor,
    super.forceLine,
    super.readOnly,
    super.hasFocus,
    super.maxLines,
    super.minLines,
    super.expands,
    super.strutStyle,
    super.selectionColor,
    super.textScaler,
    super.textAlign,
    required super.textDirection,
    super.locale,
    super.selection,
    required super.offset,
    super.ignorePointer,
    super.obscuringCharacter,
    super.obscureText,
    super.textHeightBehavior,
    super.textWidthBasis,
    super.cursorWidth,
    super.cursorHeight,
    super.cursorRadius,
    super.cursorOffset,
    super.paintCursorAboveText,
    super.selectionHeightStyle,
    super.selectionWidthStyle,
    super.enableInteractiveSelection,
    required super.textSelectionDelegate,
    super.devicePixelRatio,
    super.promptRectRange,
    super.promptRectColor,
    super.clipBehavior,
  });

  RichTextEditingController controller;
  Offset? _lastTap;

  @override
  void handleTapDown(TapDownDetails details) {
    _lastTap = details.globalPosition;
    super.handleTapDown(details);
  }

  @override
  void handleSecondaryTapDown(TapDownDetails details) {
    _lastTap = details.globalPosition;
    super.handleSecondaryTapDown(details);
  }

  @override
  void selectWordEdge({required SelectionChangedCause cause}) {
    final point = _lastTap!;
    _updateSelection(TextSelection.collapsed(offset: _tapOffset(point)), cause);
  }

  int _tapOffset(Offset point) {
    final offset = super.getPositionForPoint(point).offset;
    return controller.tapOffset(
      offset,
      afterEmoji: (range) {
        final boxes = getBoxesForSelection(
          TextSelection(baseOffset: range.start, extentOffset: range.end),
        );
        if (boxes.isEmpty) return false;
        final box = boxes.last;
        final x = globalToLocal(point).dx;
        return box.direction == TextDirection.ltr
            ? x > box.right
            : x < box.left;
      },
    );
  }

  @override
  void selectPositionAt({
    required Offset from,
    Offset? to,
    required SelectionChangedCause cause,
  }) {
    final base = super.getPositionForPoint(from);
    if (to == null) {
      _updateSelection(
        TextSelection.collapsed(
          offset: _tapOffset(from),
          affinity: base.affinity,
        ),
        cause,
      );
    } else {
      _selectRange(
        base.offset,
        super.getPositionForPoint(to).offset,
        base.affinity,
        cause,
      );
    }
  }

  // The selection overlay queries this for the target of a handle drag.
  @override
  TextPosition getPositionForPoint(Offset globalPosition) =>
      controller.dragOffset(super.getPositionForPoint(globalPosition));

  @override
  TextSelection getWordAtOffset(TextPosition position) {
    // Keep Flutter’s platform-specific word and whitespace selection rules.
    // ignore: invalid_use_of_visible_for_testing_member
    final word = super.getWordAtOffset(position);
    final range = controller.longPressOffset(word.start, word.end);
    return word.copyWith(
      baseOffset: range.startOffset,
      extentOffset: range.endOffset,
    );
  }

  void _selectRange(
    int base,
    int extent,
    TextAffinity affinity,
    SelectionChangedCause cause,
  ) {
    final range = controller.longPressOffset(
      math.min(base, extent),
      math.max(base, extent),
    );
    _updateSelection(
      TextSelection(
        baseOffset: base < extent ? range.startOffset : range.endOffset,
        extentOffset: base < extent ? range.endOffset : range.startOffset,
        affinity: affinity,
      ),
      cause,
    );
  }

  void _updateSelection(TextSelection selection, SelectionChangedCause cause) {
    // A gesture can arrive one frame after the text has been shortened.
    final value = textSelectionDelegate.textEditingValue;
    final length = value.text.length;
    textSelectionDelegate.userUpdateTextEditingValue(
      value.copyWith(
        selection: selection.copyWith(
          baseOffset: math.min(selection.baseOffset, length),
          extentOffset: math.min(selection.extentOffset, length),
        ),
      ),
      cause,
    );
  }
}
