import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/compact_action.dart';
import 'package:pilinarafuture/design/motion/press.dart';

void main() {
  testWidgets(
    'dense targets preserve the compact Material layout as labels grow',
    (t) async {
      for (final (base, width) in [(64.0, 56.0), (40.0, 32.0)]) {
        for (final scale in [1.0, 2.5]) {
          for (final label in ['Y', '12345']) {
            Widget content() =>
                Text(label, style: const TextStyle(fontSize: 12));
            await t.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 36),
                          child: TextButton(
                            style: ButtonStyle(
                              visualDensity: .compact,
                              tapTargetSize: .shrinkWrap,
                              padding: const WidgetStatePropertyAll(.zero),
                              minimumSize: WidgetStatePropertyAll(
                                Size(base, 40),
                              ),
                            ),
                            onPressed: () {},
                            child: content(),
                          ),
                        ),
                        CompactAction(
                          minimumWidth: width,
                          onPressed: () {},
                          child: content(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            expect(
              t.getSize(find.byType(CompactAction)),
              t.getSize(find.byType(TextButton)),
            );
            expect(
              t.getSize(find.text(label).first),
              t.getSize(find.text(label).last),
            );
          }
        }
      }
    },
  );

  testWidgets('icon targets match compact Material size, state and tooltip', (
    t,
  ) async {
    for (final (tap, brightness) in [
      for (final tap in MaterialTapTargetSize.values)
        for (final brightness in Brightness.values) (tap, brightness),
    ]) {
      for (final enabled in [true, false]) {
        var count = 0;
        final VoidCallback? callback = enabled ? () => count++ : null;
        const icon = Icons.smart_toy_outlined;
        await t.pumpWidget(
          MaterialApp(
            // Each platform theme starts fresh. Lerping an existing theme
            // also interpolates its ambient IconTheme color.
            key: ValueKey((tap, brightness)),
            theme: ThemeData(
              materialTapTargetSize: tap,
              brightness: brightness,
            ),
            home: Scaffold(
              body: Column(
                crossAxisAlignment: .start,
                children: [
                  IconButton(
                    icon: const Icon(icon),
                    onPressed: callback,
                    visualDensity: .compact,
                    iconSize: 17,
                  ),
                  CompactAction.icon(
                    tooltip: 'Mark',
                    onPressed: callback,
                    iconSize: 17,
                    child: const Icon(icon),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          t.getSize(find.byType(CompactAction)),
          t.getSize(find.byType(IconButton)),
        );
        final icons = find.byIcon(icon);
        expect(t.getSize(icons.first), t.getSize(icons.last));
        Color? tint(Finder f) => IconTheme.of(t.element(f)).color;
        // Material rounds opacity to 8 bits. Compare the rendered sRGB
        // value so that a full-precision alpha of .38 is equivalent.
        expect(
          tint(icons.last)!.toARGB32(),
          tint(icons.first)!.toARGB32(),
          reason: '$tap $brightness enabled=$enabled',
        );
        expect(find.byTooltip('Mark'), findsOneWidget);
        expect(
          t.getSemantics(icons.last),
          isSemantics(
            isButton: true,
            isEnabled: enabled,
            hasTapAction: enabled,
          ),
        );
        await t.tap(find.byTooltip('Mark'));
        await t.pumpAndSettle();
        expect(count, enabled ? 1 : 0);
      }
    }
  });
  testWidgets('pointer, keyboard, disabled and reduced motion states', (
    t,
  ) async {
    var count = 0;
    Widget mount({bool enabled = true, bool reduced = false}) {
      return MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Center(
              child: CompactAction(
                onPressed: enabled ? () => count++ : null,
                child: const Text('A'),
              ),
            ),
          ),
        ),
      );
    }

    await t.pumpWidget(mount());
    final button = find.byType(CompactAction);
    final original = t.getRect(button);
    final transform = find.descendant(
      of: find.byType(PressFeedback),
      matching: find.byType(Transform),
    );
    double scale() => t.widget<Transform>(transform).transform.entry(0, 0);
    final g = await t.startGesture(original.topLeft + const Offset(1, 1));
    await t.pump();
    await t.pump(const Duration(milliseconds: 64));
    expect(scale(), lessThan(1));
    expect(t.getRect(button), original);
    await g.up();
    await t.pumpAndSettle();
    expect(count, 1);
    expect(scale(), 1);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(count, 2);
    await t.pumpWidget(mount(reduced: true));
    final next = await t.startGesture(original.center);
    await t.pump(const Duration(milliseconds: 50));
    expect(scale(), 1);
    await next.cancel();
    await t.pumpAndSettle();
    await t.pumpWidget(mount(enabled: false));
    expect(
      t.getSemantics(find.text('A')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    await t.tap(button);
    await t.pumpAndSettle();
    expect(count, 2);
  });
}
