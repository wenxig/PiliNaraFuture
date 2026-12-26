import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/floating_navigation_bar.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';

void main() {
  testWidgets('keyboard skips disabled destinations and reduced motion snaps', (
    t,
  ) async {
    final taps = <int>[];
    Future<void> show(int index) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: FloatingNavigationBar(
              onDestinationSelected: taps.add,
              selectedIndex: index,
              destinations: const [
                FloatingNavigationDestination(
                  icon: Icon(Icons.home),
                  label: 'A',
                  enabled: false,
                ),
                FloatingNavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'B',
                ),
                FloatingNavigationDestination(
                  icon: Icon(Icons.settings),
                  label: 'C',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await show(2);
    await t.tap(find.text('A'));
    expect(taps, isEmpty);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(taps, [1]);
    await show(1);
    await t.pump();
    final fades = t.widgetList<FadeTransition>(
      find.descendant(
        of: find.byType(FloatingNavigationBar),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fades.map((f) => f.opacity.value), everyElement(anyOf(0, 1)));
  });

  for (final style in FloatingNavBarStyle.values) {
    testWidgets('reverse indicator $style', (t) async {
      Future<void> show(int i) => t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FloatingNavigationBar(
              style: style,
              selectedIndex: i,
              destinations: const [
                FloatingNavigationDestination(
                  icon: Icon(Icons.home),
                  label: 'A',
                ),
                FloatingNavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'B',
                ),
              ],
            ),
          ),
        ),
      );
      await show(0);
      await show(1);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      List<double> opacity() => t
          .widgetList<FadeTransition>(
            find.descendant(
              of: find.byType(FloatingNavigationBar),
              matching: find.byType(FadeTransition),
            ),
          )
          .map((f) => f.opacity.value)
          .toList();
      final mid = opacity();
      expect(mid.any((v) => v > 0 && v < 1), isTrue);
      await show(0);
      expect(opacity(), mid);
      await t.pump(const Duration(milliseconds: 200));
      expect(opacity().every((v) => v == 0 || v == 1), isTrue);
    });
  }
}
