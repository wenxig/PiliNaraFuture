import 'package:cupertino_ui/cupertino_ui.dart'
    show
        cupertinoTextSelectionHandleControls,
        cupertinoDesktopTextSelectionHandleControls,
        CupertinoColors;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/composer/controller.dart';

/// iOS normally selects a word edge on tap. A mention can span several
/// words and the closest token edge must be computed from the actual glyph.
final class _DraftGestures extends TextSelectionGestureDetectorBuilder {
  _DraftGestures(this._field) : super(delegate: _field);
  final RichTextFieldState _field;

  @override
  void onSingleTapUp(TapDragUpDetails details) {
    final controller = _field.widget.controller;
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        _field.selectionEnabled &&
        !HardwareKeyboard.instance.isShiftPressed) {
      final hit = renderEditable
          .getPositionForPoint(details.globalPosition)
          .offset;
      final edge = controller.caretFor(hit);
      if (edge != hit) {
        if (renderEditable.hasFocus &&
            controller.selection.isCollapsed &&
            controller.selection.extentOffset == edge) {
          editableText.toggleToolbar(false);
        } else {
          editableText
            ..hideToolbar(false)
            ..userUpdateTextEditingValue(
              controller.value.copyWith(
                selection: TextSelection.collapsed(offset: edge),
              ),
              SelectionChangedCause.tap,
            );
        }
        editableText.requestKeyboard();
        return;
      }
    }
    super.onSingleTapUp(details);
  }
}

/// Let Flutter run its built-in formatters and history. The adapter only
/// passes the original source through the public editing delegate callback.
class _Editor extends EditableText {
  _Editor({
    super.key,
    required RichTextEditingController super.controller,
    required super.focusNode,
    required super.style,
    required super.cursorColor,
    required super.backgroundCursorColor,
    super.autofocus,
    super.readOnly,
    super.obscureText,
    super.minLines,
    super.maxLines,
    super.textInputAction,
    super.cursorRadius,
    super.paintCursorAboveText,
    super.cursorOpacityAnimates,
    super.keyboardAppearance,
    super.selectionColor,
    super.selectionControls,
    super.showSelectionHandles,
    super.onSelectionChanged,
    super.onSelectionHandleTapped,
    super.rendererIgnoresPointer,
    super.enableInteractiveSelection,
    super.contextMenuBuilder,
    required super.magnifierConfiguration,
    super.onChanged,
    super.onSubmitted,
  });

  @override
  EditableTextState createState() => _EditorState();
}

class _EditorState extends EditableTextState {
  @override
  void userUpdateTextEditingValue(
    TextEditingValue value,
    SelectionChangedCause? cause,
  ) {
    (widget.controller as RichTextEditingController).applyUserEdit(
      value,
      () => super.userUpdateTextEditingValue(value, cause),
    );
  }
}

/// Material shell around Flutter's editor. The framework remains responsible
/// for the IME, clipboard, keyboard actions, native menus and accessibility.
class RichTextField extends StatefulWidget {
  const RichTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.minLines,
    this.maxLines = 1,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.decoration = const InputDecoration(),
    this.style,
  });
  final RichTextEditingController controller;
  final FocusNode? focusNode;
  final int? minLines, maxLines;
  final bool autofocus, readOnly, obscureText;
  final ValueChanged<String>? onChanged, onSubmitted;
  final TextInputAction? textInputAction;
  final InputDecoration decoration;
  final TextStyle? style;

  @override
  State<RichTextField> createState() => RichTextFieldState();
}

class RichTextFieldState extends State<RichTextField>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final editableTextKey = GlobalKey<EditableTextState>();
  late final _gestures = _DraftGestures(this);
  FocusNode? _owned;
  FocusNode get _focus => widget.focusNode ?? (_owned ??= FocusNode());
  bool _handles = false;
  bool _hovering = false;

  @override
  bool get forcePressEnabled => defaultTargetPlatform == TargetPlatform.iOS;
  @override
  bool get selectionEnabled => !widget.readOnly || !widget.obscureText;

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  /// Application insertions have no platform edit event to reveal the caret.
  /// Coalesce multiple mentions inserted by one picker into one reveal.
  bool _revealPending = false;
  void revealCaret() {
    if (_revealPending) return;
    _revealPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealPending = false;
      if (!mounted) return;
      final selection = widget.controller.selection;
      if (selection.isValid) {
        editableTextKey.currentState?.bringIntoView(selection.extent);
      }
    });
  }

  void _selectionChanged(
    TextSelection selection,
    SelectionChangedCause? cause,
  ) {
    final show =
        selectionEnabled &&
        _gestures.shouldShowSelectionHandles &&
        cause != SelectionChangedCause.keyboard &&
        widget.controller.text.isNotEmpty &&
        (!widget.readOnly || !selection.isCollapsed);
    if (_handles != show) setState(() => _handles = show);
    if (cause == SelectionChangedCause.longPress) revealCaret();
    if (cause == SelectionChangedCause.drag &&
        !_gestures.shouldShowSelectionToolbar) {
      editableTextKey.currentState?.hideToolbar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaults = DefaultSelectionStyle.of(context);
    final system = theme.platform;
    final apple =
        system == TargetPlatform.iOS || system == TargetPlatform.macOS;
    final controls = switch (system) {
      TargetPlatform.iOS => cupertinoTextSelectionHandleControls,
      TargetPlatform.macOS => cupertinoDesktopTextSelectionHandleControls,
      TargetPlatform.android ||
      TargetPlatform.fuchsia => materialTextSelectionHandleControls,
      _ => desktopTextSelectionHandleControls,
    };
    final style = theme.textTheme.bodyLarge!.merge(widget.style);
    final decoration = widget.decoration.applyDefaults(
      theme.inputDecorationTheme,
    );
    final focus = _focus;
    final controller = widget.controller;
    final field = ListenableBuilder(
      listenable: focus,
      builder: (context, _) {
        final editor = _Editor(
          key: editableTextKey,
          controller: controller,
          focusNode: focus,
          style: style,
          autofocus: widget.autofocus,
          readOnly: widget.readOnly,
          obscureText: widget.obscureText,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          textInputAction: widget.textInputAction,
          cursorColor: defaults.cursorColor ?? theme.colorScheme.primary,
          backgroundCursorColor: CupertinoColors.inactiveGray,
          cursorRadius: apple ? const Radius.circular(2) : null,
          paintCursorAboveText: apple,
          cursorOpacityAnimates:
              system == TargetPlatform.iOS &&
              !MediaQuery.disableAnimationsOf(context),
          keyboardAppearance: theme.brightness,
          selectionColor: focus.hasFocus
              ? defaults.selectionColor ??
                    theme.colorScheme.primary.withValues(alpha: .4)
              : null,
          selectionControls: selectionEnabled ? controls : null,
          showSelectionHandles: _handles,
          onSelectionChanged: _selectionChanged,
          onSelectionHandleTapped: () {
            if (controller.selection.isCollapsed) {
              editableTextKey.currentState?.toggleToolbar();
            }
          },
          rendererIgnoresPointer: true,
          enableInteractiveSelection: selectionEnabled,
          contextMenuBuilder: (context, editor) =>
              AdaptiveTextSelectionToolbar.editableText(
                editableTextState: editor,
              ),
          magnifierConfiguration: TextMagnifier.adaptiveMagnifierConfiguration,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
        );
        return ValueListenableBuilder(
          valueListenable: controller,
          child: editor,
          builder: (context, value, child) => InputDecorator(
            decoration: decoration,
            baseStyle: style,
            isFocused: focus.hasFocus,
            isHovering: _hovering,
            isEmpty: value.text.isEmpty,
            child: child,
          ),
        );
      },
    );
    return TextFieldTapRegion(
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: _gestures.buildGestureDetector(
          behavior: HitTestBehavior.translucent,
          child: Semantics(
            textField: true,
            readOnly: widget.readOnly,
            onTap: widget.readOnly
                ? null
                : () => editableTextKey.currentState?.requestKeyboard(),
            onFocus: focus.requestFocus,
            child: field,
          ),
        ),
      ),
    );
  }
}
