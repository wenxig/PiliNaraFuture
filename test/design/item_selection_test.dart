import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';

void main() {
  final a = MentionItem(face: null, name: 'one', uid: '7');
  final b = MentionItem(face: null, name: 'two', uid: '7');

  test(
    'the same row can be selected in one list without leaking into another',
    () {
      final first = ItemSelection<MentionItem>();
      final second = ItemSelection<MentionItem>();
      first.toggle(a);
      expect(first.contains(a), isTrue);
      expect(first.contains(b), isFalse);
      expect(second.contains(a), isFalse);
      first.replaceAll([a, b]);
      expect(first.length, 2);
      first.retain([b]);
      expect(first.contains(a), isFalse);
      expect(first.contains(b), isTrue);
      expect(first.length, 1);
      first.dispose();
      second.dispose();
    },
  );

  test(
    'mentions share uid and a returned snapshot survives clearing or closing',
    () {
      final selection = ItemSelection<MentionItem>.byValue();
      var notifications = 0;
      selection
        ..addListener(() => notifications++)
        ..toggle(a);
      expect(selection.contains(b), isTrue);
      selection.toggle(b);
      expect(selection.isEmpty, isTrue);
      selection.replaceAll([a, b]);
      final result = selection.items;
      selection
        ..clear()
        ..clear()
        ..dispose();
      expect(notifications, 4);
      expect(result.single, same(a));
    },
  );
}
