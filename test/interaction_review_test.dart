import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/composer/discard_guard.dart';
import 'package:pilinarafuture/common/widgets/draggable_sheet/dyn.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/widgets/popup_item.dart';

void main() {
  testWidgets('menu opens once by keyboard and again by pointer', (t) async {
    final selections = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PopupListTile<int>(
            title: const Text('choose'),
            value: () => (1, 'current'),
            itemBuilder: (_) => [
              const PopupMenuItem<int>(value: 2, child: Text('option')),
            ],
            onSelected: (v, _) => selections.add(v),
          ),
        ),
      ),
    );
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('option'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('option'), findsNothing);
    expect(Focus.of(t.element(find.text('choose'))).hasFocus, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('option'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('option'), findsNothing);
    await t.tap(find.text('choose'));
    await t.pumpAndSettle();
    await t.tap(find.text('option'));
    await t.pumpAndSettle();
    expect(selections, [2]);
    expect(find.text('option'), findsNothing);
  });
  testWidgets('discard guard protects edited content only', (t) async {
    final sheet = DraggableScrollableController();
    addTearDown(sheet.dispose);
    bool dirty = true;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                enableDrag: false,
                builder: (_) => DiscardGuard(
                  sheet: sheet,
                  changed: () => dirty,
                  child: DynDraggableScrollableSheet(
                    controller: sheet,
                    expand: false,
                    snap: true,
                    initialChildSize: 1,
                    minChildSize: .15,
                    shouldCloseOnMinExtent: false,
                    builder: (_, scroll) => ListView(
                      controller: scroll,
                      children: const [Text('draft')],
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
    }

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    sheet.jumpTo(.15);
    await t.pumpAndSettle();
    expect(sheet.size, 1);
    expect(find.text(tr('publish.discard')), findsOneWidget);
    await back();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(find.text(tr('publish.discard')), findsOneWidget);
    await back();
    expect(find.text('draft'), findsOneWidget);
    await back();
    await t.tap(find.text(tr('common.widgets.dialog.dialog.text_36f33ada')));
    await t.pumpAndSettle();
    expect(find.text('draft'), findsNothing);
    dirty = false;
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await back();
    expect(find.text('draft'), findsNothing);
    expect(find.text(tr('publish.discard')), findsNothing);
  });
}
