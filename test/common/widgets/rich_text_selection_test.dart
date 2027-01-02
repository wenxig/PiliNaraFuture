import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/composer/controller.dart';
import 'package:pilinarafuture/common/widgets/composer/field.dart';
import 'package:pilinarafuture/domain/composer.dart';

void main() {
  testWidgets('selection menu respects read-only and obscured text', (
    tester,
  ) async {
    final controller = RichTextEditingController(
      items: const [RichTextItem('abc')],
    );
    final key = GlobalKey<RichTextFieldState>();
    for (final (readOnly, obscure) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: RichTextField(
              key: key,
              controller: controller,
              readOnly: readOnly,
              obscureText: obscure,
              maxLines: 1,
            ),
          ),
        ),
      );
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 3,
      );
      await tester.pump();
      final state = key.currentState!.editableTextKey.currentState!;
      state.clipboardStatus.value = ClipboardStatus.pasteable;
      final types = state.contextMenuButtonItems
          .map((item) => item.type)
          .toSet();
      expect(types.contains(ContextMenuButtonType.copy), !obscure);
      expect(types.contains(ContextMenuButtonType.cut), !obscure && !readOnly);
      expect(types.contains(ContextMenuButtonType.paste), !readOnly);
    }
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  }, variant: TargetPlatformVariant.all());

  testWidgets('tap, word and reverse drag keep a mention intact', (
    tester,
  ) async {
    final controller = RichTextEditingController(
      items: const [
        RichTextItem('@first last', type: RichTextType.at),
        RichTextItem(' hello'),
      ],
    );
    final key = GlobalKey<RichTextFieldState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: RichTextField(key: key, controller: controller),
          ),
        ),
      ),
    );
    final render =
        key.currentState!.editableTextKey.currentState!.renderEditable;
    Offset point(int offset) => render.localToGlobal(
      render.getLocalRectForCaret(TextPosition(offset: offset)).center,
    );
    await tester.tapAt(point(3));
    await tester.pump();
    expect(controller.selection, const TextSelection.collapsed(offset: 0));
    await tester.tapAt(point(8));
    await tester.pump();
    expect(controller.selection, const TextSelection.collapsed(offset: 11));
    render.selectWordsInRange(
      from: point(8),
      to: point(2),
      cause: SelectionChangedCause.longPress,
    );
    expect(controller.selection.baseOffset, 11);
    expect(controller.selection.extentOffset, 0);
    render.selectPositionAt(
      from: point(14),
      to: point(3),
      cause: SelectionChangedCause.drag,
    );
    expect(controller.selection.baseOffset, 14);
    expect(controller.selection.extentOffset, 0);
    // Native RenderEditable reports raw glyph coordinates. The input client
    // must snap the handle before committing its editing value.
    final hit = render.getPositionForPoint(point(8));
    key.currentState!.editableTextKey.currentState!.userUpdateTextEditingValue(
      controller.value.copyWith(selection: TextSelection.fromPosition(hit)),
      SelectionChangedCause.drag,
    );
    expect(controller.selection.extentOffset, 11);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  }, variant: TargetPlatformVariant.all());
  testWidgets('tap on either side of an inline emote in an offset field', (
    tester,
  ) async {
    final controller = RichTextEditingController(
      items: const [
        RichTextItem(
          '\uFFFC',
          type: RichTextType.emoji,
          emote: InlineEmote(url: '', width: 22),
        ),
        RichTextItem(' end'),
      ],
    );
    final key = GlobalKey<RichTextFieldState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: SizedBox(
              width: 180,
              child: RichTextField(key: key, controller: controller),
            ),
          ),
        ),
      ),
    );
    final render =
        key.currentState!.editableTextKey.currentState!.renderEditable;
    final box = render
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .single
        .toRect();
    final y = box.center.dy;
    for (final (x, expected) in [(box.left + 1, 0), (box.right - 1, 1)]) {
      await tester.tapAt(render.localToGlobal(Offset(x, y)));
      await tester.pump();
      expect(controller.selection.extentOffset, expected);
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  }, variant: TargetPlatformVariant.all());
}
