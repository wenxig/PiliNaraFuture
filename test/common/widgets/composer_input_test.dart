import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/composer/controller.dart';
import 'package:pilinarafuture/common/widgets/composer/field.dart';
import 'package:pilinarafuture/domain/composer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const mention = RichTextItem('@name ', type: .at, id: '42', rawText: 'name');

  test('insert before focus appends to a draft, identical names still replace metadata', () {
    final controller = RichTextEditingController(
      items: const [RichTextItem('hello')],
    );
    addTearDown(controller.dispose);
    controller.insert(mention);
    expect(controller.text, 'hello@name ');
    expect(controller.selection.extentOffset, 11);
    final revision = controller.revision;
    var calls = 0;
    controller
      ..addListener(() => calls++)
      ..replace(
        5,
        11,
        const RichTextItem('@name ', type: .at, id: '73', rawText: 'name'),
      );
    expect(controller.items.last.id, '73');
    expect(controller.revision, revision + 1);
    expect(calls, 1);
    controller.clear();
    expect(controller.items, isEmpty);
    expect(controller.rawText, isEmpty);
  });

  test(
    'typing an at sign opens the picker once and never removes other text',
    () {
      var mentions = 0;
      final controller = RichTextEditingController(onMention: () => mentions++);
      addTearDown(controller.dispose);
      controller.value = const TextEditingValue(
        text: '中@',
        selection: TextSelection.collapsed(offset: 2),
      );
      expect(
        mentions,
        0,
        reason: 'pasting text ending with @ must not open the picker',
      );
      controller.value = const TextEditingValue(
        text: '中',
        selection: TextSelection.collapsed(offset: 1),
      );
      expect(mentions, 0);
      controller.value = const TextEditingValue(
        text: '中@',
        selection: TextSelection.collapsed(offset: 2),
      );
      expect(mentions, 1);
      controller.insert(mention, replaceAt: true);
      expect(controller.rawText, '中@name ');
      controller.insert(mention, replaceAt: true);
      expect(controller.items, hasLength(3));
      expect(controller.rawText, '中@name @name ');
      controller
        ..insert(const RichTextItem('xy'))
        ..selection = const TextSelection(
          baseOffset: 13,
          extentOffset: 1,
        )
        ..insert(const RichTextItem('!'));
      expect(controller.text, '中!xy');
      expect(controller.selection.extentOffset, 2);
    },
  );

  testWidgets(
    'native undo restores mention IDs without treating pasted text as an identity',
    (tester) async {
      final controller = RichTextEditingController();
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: RichTextField(controller: controller, autofocus: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.insert(mention);
      await tester.pump(const Duration(seconds: 1));
      controller.clear();
      await tester.pump(const Duration(seconds: 1));
      final focus = FocusManager.instance.primaryFocus!.context!;
      Actions.invoke(
        focus,
        const UndoTextIntent(SelectionChangedCause.keyboard),
      );
      await tester.pump();
      expect(controller.text, mention.text);
      expect(controller.items.single.id, mention.id);
      Actions.invoke(
        focus,
        const RedoTextIntent(SelectionChangedCause.keyboard),
      );
      await tester.pump();
      expect(controller.text, isEmpty);
      controller.value = TextEditingValue(
        text: mention.text,
        selection: TextSelection.collapsed(offset: mention.end),
      );
      expect(controller.items.single.id, isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'a real editing client preserves IME composition and atomically deletes mentions',
    (tester) async {
      final controller = RichTextEditingController(items: const [mention]);
      final changes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: RichTextField(
              controller: controller,
              autofocus: true,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> update(
        String text,
        int offset, [
        TextRange composing = TextRange.empty,
      ]) async {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: offset),
            composing: composing,
          ),
        );
        await tester.pump();
        expect(
          controller.text,
          controller.items.map((item) => item.text).join(),
        );
      }

      await update('@name zho', 9, const TextRange(start: 6, end: 9));
      expect(controller.value.composing, const TextRange(start: 6, end: 9));
      final context = tester.element(find.bySubtype<EditableText>());
      final span = controller.buildTextSpan(
        context: context,
        withComposing: true,
      );
      expect(span.children!.last.style?.decoration, TextDecoration.underline);
      await update('@name 中', 7);
      expect(controller.value.composing, TextRange.empty);
      expect(controller.items.first.id, '42');
      await update('@name 中', 6);
      await update('@name中', 5);
      expect(controller.text, '中');
      expect(controller.selection.extentOffset, 0);
      expect(changes.last, '中');
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'keyboard movement and shift selection cross a full token in either direction',
    (tester) async {
      final controller = RichTextEditingController(
        items: const [RichTextItem('a'), mention, RichTextItem('z')],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: RichTextField(controller: controller, autofocus: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(controller.selection.extentOffset, 7);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(controller.selection.baseOffset, 7);
      expect(controller.selection.extentOffset, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, 'az');
      expect(controller.selection.extentOffset, 1);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'a vote icon and formula keep render offsets aligned and follow the current theme',
    (tester) async {
      final controller = RichTextEditingController(
        items: const [
          RichTextItem(' choice ', type: .vote, rawText: 'choice', id: '8'),
          RichTextItem('π', type: .latex, rawText: r'$\pi$'),
        ],
      );
      for (final color in [Colors.red, Colors.green]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(colorScheme: ColorScheme.light(primary: color)),
            home: Material(child: RichTextField(controller: controller)),
          ),
        );
        await tester.pumpAndSettle();
        final span = controller.buildTextSpan(
          context: tester.element(find.bySubtype<EditableText>()),
          withComposing: false,
        );
        expect(span.toPlainText().length, controller.text.length);
        expect(span.children!.last.style?.color, color);
        expect(controller.rawText, 'choiceπ');
      }
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
}
