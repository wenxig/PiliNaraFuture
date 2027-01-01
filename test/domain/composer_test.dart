import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/composer.dart';

void main() {
  const author = RichTextItem('@name ', type: .at, rawText: 'name', id: '42');
  const formula = RichTextItem('x²', type: .latex, rawText: r'$x^2$');
  const face = RichTextItem('\uFFFC', type: .emoji, rawText: '[smile]');

  test(
    'a restored draft rebuilds UTF16 offsets and preserves all payloads',
    () {
      final document = RichDocument(const [
        RichTextItem('🪁'),
        author,
        formula,
        face,
      ]);
      expect(document.items.map((item) => item.start), [0, 2, 8, 10]);
      expect(document.items.map((item) => item.end), [2, 8, 10, 11]);
      expect(document.message, '🪁@name x²[smile]');
      expect(document.tokens.first.id, '42');
      expect(document.tokens[1].rawText, r'$x^2$');
      expect(document.items.clear, throwsUnsupportedError);
      expect(document.tokens.clear, throwsUnsupportedError);
      final restored = document.replace(
        8,
        10,
        RichTextItem(document.tokens[1].rawText),
      );
      expect(restored.message, r'🪁@name $x^2$[smile]');
      expect(restored.tokens.last.start, 13);
      expect(restored.tokens.first, same(document.tokens.first));
    },
  );

  test('partial deletions and repeated spaces respect the actual caret', () {
    final document = RichDocument(const [author, RichTextItem(' '), face]);
    final text = document.text.replaceRange(5, 6, '');
    TextEdit deletion(int cursor) => changedRange(
      document.text,
      text,
      selectionStart: cursor,
      selectionEnd: cursor,
      caret: cursor - 1,
    );
    final backspace = document.apply(deletion(6));
    expect(backspace.document.text, ' \uFFFC');
    expect(backspace.offset(5), 0);
    expect(backspace.offset(6), 1);
    expect(backspace.document.tokens.single.start, 1);
    final plain = document.apply(deletion(7));
    expect(plain.document.message, '@name [smile]');
    expect(plain.offset(6), 6);
    final forward = document.apply((start: 0, end: 1, inserted: ''));
    expect(forward.document.message, ' [smile]');
    expect(forward.offset(0), 0);
    expect(forward.offset(6), 1);
  });

  test('replacing two partial tokens removes both and keeps later offsets', () {
    final source = RichDocument(const [author, formula, face]);
    final edited = source.apply((start: 4, end: 7, inserted: 'abc'));
    expect(edited.document.message, 'abc[smile]');
    expect(edited.offset(7), 3);
    expect(edited.offset(8), 3);
    expect(edited.offset(9), 4);
    expect(edited.document.items.last.start, 3);
  });

  test('a sequence of mixed edits keeps a complete ordered document', () {
    final random = Random(1701);
    const insertions = [
      author,
      formula,
      face,
      RichTextItem('test'),
      RichTextItem(''),
      RichTextItem(' '),
    ];
    var doc = RichDocument();
    for (var step = 0; step < 1500; step++) {
      final a = random.nextInt(doc.text.length + 1),
          b = random.nextInt(doc.text.length + 1);
      final start = min(a, b);
      final end = step.isEven ? start : max(a, b);
      final part = insertions[random.nextInt(insertions.length)];
      doc = doc.replace(start, end, part);
      if (doc.items.map((v) => v.text).join() != doc.text) {
        fail('text at $step');
      }
      var cursor = 0;
      for (final item in doc.items) {
        if (cursor != item.start || item.text.isEmpty) fail('offset at $step');
        cursor = item.end;
      }
      if (cursor != doc.text.length) fail('length at $step');
    }
  });

  test(
    'platform edits round trip repeated text with no application tokens',
    () {
      final rng = Random(42);
      const alphabet = ['a', 'b', 'a', ' ', '字', '🪁'];
      String sample() => List.generate(
        rng.nextInt(18),
        (_) => alphabet[rng.nextInt(alphabet.length)],
      ).join();
      for (var i = 0; i < 1000; i++) {
        final before = sample(), after = sample();
        final change = changedRange(
          before,
          after,
          selectionStart: -1,
          selectionEnd: -1,
          caret: rng.nextInt(after.length + 1),
        );
        final result = RichDocument([RichTextItem(before)]).apply(change);
        if (result.document.text != after ||
            result.offset(after.length) != after.length) {
          fail('edit $i');
        }
      }
    },
  );
}
