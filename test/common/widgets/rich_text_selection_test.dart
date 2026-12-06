import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';

void main() {
  testWidgets('tap, word and reverse drag keep a mention intact', (
    tester,
  ) async {
    final controller = RichTextEditingController(
      items: [
        RichTextItem.fromStart('@first last', type: RichTextType.at),
        RichTextItem(
          text: ' hello',
          range: const TextRange(start: 11, end: 17),
        ),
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
    expect(render.getPositionForPoint(point(8)).offset, 11);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  testWidgets('tap on either side of an inline emote in an offset field', (
    tester,
  ) async {
    final controller = RichTextEditingController(
      items: [
        RichTextItem.fromStart(
          '\uFFFC',
          type: RichTextType.emoji,
          emote: Emote(url: '', width: 22),
        ),
        RichTextItem(text: ' end', range: const TextRange(start: 1, end: 5)),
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
  });
}
