import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/floating_navigation_bar.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';

void main() {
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
