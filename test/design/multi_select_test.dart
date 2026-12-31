import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';

class _ListOwner with MultiSelectMixin<Object> {
  @override
  final list = List.generate(3, (_) => Object());
  @override
  void onRemove() => throw UnimplementedError();
}

void main() {
  test(
    'ordered selection, select-all, clear and replacement use one owner',
    () {
      final owner = _ListOwner();
      final list = owner.list;
      owner.enableMultiSelect.value = true;
      owner
        ..onSelect(list.last)
        ..onSelect(list.first);
      expect(owner.allChecked, [list.first, list.last]);
      expect(owner.checkedCount, 2);
      owner.handleSelect(checked: true);
      expect(owner.allSelected, isTrue);
      list.add(Object());
      expect(owner.allSelected, isFalse);
      list.removeRange(0, 3);
      owner.reconcileSelection();
      expect(owner.checkedCount, 0);
      expect(owner.enableMultiSelect.value, isFalse);
      owner.enableMultiSelect.value = true;
      owner
        ..handleSelect(disableSelect: false)
        ..reconcileSelection();
      expect(owner.enableMultiSelect.value, isTrue);
      owner.handleSelect();
      expect(owner.enableMultiSelect.value, isFalse);
    },
  );

  testWidgets('a selection only redraws the overlay, retaining its parent', (
    t,
  ) async {
    final owner = _ListOwner();
    var builds = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            builds++;
            return selectedItemMask(
              ColorScheme.of(context),
              owner.selection,
              owner.list.first,
            );
          },
        ),
      ),
    );
    final before = builds;
    double opacity() =>
        t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    expect(opacity(), 0);
    owner.onSelect(owner.list.first);
    await t.pumpAndSettle();
    expect(opacity(), 1);
    owner.handleSelect();
    await t.pumpAndSettle();
    expect(opacity(), 0);
    expect(builds, before);
    await t.pumpWidget(const SizedBox());
    owner.onSelect(owner.list.last);
    expect(t.takeException(), isNull);
  });
}
