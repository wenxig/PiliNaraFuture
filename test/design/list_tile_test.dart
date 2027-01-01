import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/list_tile.dart';

void main() {
  testWidgets('menu actions keep one target and the nested button wins', (
    t,
  ) async {
    final events = <String>[];
    final offsets = <Offset>[];
    Widget tree(bool enabled) => MaterialApp(
      home: Scaffold(
        body: AppListTile(
          enabled: enabled,
          title: const Text('Item'),
          trailing: IconButton(
            onPressed: () => events.add('trailing'),
            icon: const Icon(Icons.info),
          ),
          onTap: () => events.add('tap'),
          onSecondaryTap: () => events.add('menu'),
          onSecondaryTapUp: (event) => offsets.add(event.globalPosition),
          onLongPress: () => events.add('hold'),
        ),
      ),
    );
    await t.pumpWidget(tree(true));
    final title = find.text('Item');
    final at = t.getCenter(title);
    await t.tapAt(at);
    await t.tapAt(at + const Offset(5, 0), buttons: kSecondaryMouseButton);
    await t.longPress(title);
    await t.tap(find.byIcon(Icons.info));
    await t.pumpAndSettle();
    expect(events, ['tap', 'menu', 'hold', 'trailing']);
    expect(offsets, [at + const Offset(5, 0)]);
    events.clear();
    offsets.clear();
    await t.pumpWidget(tree(false));
    await t.tap(title);
    await t.tapAt(at, buttons: kSecondaryMouseButton);
    await t.longPress(title);
    await t.pumpAndSettle();
    expect(events, isEmpty);
    expect(offsets, isEmpty);
  });

  testWidgets(
    'ordinary and menu actions expose the button label and keyboard focus',
    (t) async {
      for (final menu in [false, true]) {
        int taps = 0;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppListTile(
                title: const Text('Option'),
                onTap: () => taps++,
                onSecondaryTap: menu
                    ? () {
                        fail('keyboard cannot open the secondary menu');
                      }
                    : null,
              ),
            ),
          ),
        );
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pumpAndSettle();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
        expect(taps, 1);
        expect(
          t.getSemantics(find.text('Option')),
          isSemantics(
            label: 'Option',
            isButton: true,
            hasTapAction: true,
            isFocusable: true,
            isEnabled: true,
          ),
        );
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'side insets belong either to the row or to its parent, never both',
    (t) async {
      for (final safeArea in [false, true]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(
                  padding: EdgeInsets.only(left: 64, right: 72),
                  textScaler: TextScaler.linear(2),
                ),
                child: AppListTile(
                  safeArea: safeArea,
                  title: const Text('Title'),
                  trailing: const Icon(Icons.edit),
                ),
              ),
            ),
          ),
        );
        expect(t.getTopLeft(find.text('Title')).dx, safeArea ? 64 : 16);
        expect(
          t.getTopRight(find.byIcon(Icons.edit)).dx,
          800 - (safeArea ? 72 : 24),
        );
        expect(t.takeException(), isNull);
      }
    },
  );
}
