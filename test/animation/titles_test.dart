import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/dynamic_sliver_app_bar/dynamic_sliver_app_bar.dart';

void main() {
  testWidgets('collapsed title fades in and out', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            controller: scroll,
            slivers: const [
              DynamicSliverAppBar.medium(
                title: Text('title'),
                flexibleSpace: SizedBox(height: 180),
              ),
              SliverToBoxAdapter(child: SizedBox(height: 1800)),
            ],
          ),
        ),
      ),
    );
    AnimatedOpacity title() => t.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.text('title'),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(title().opacity, 0);
    scroll.jumpTo(500);
    await t.pump();
    expect(title().opacity, 1);
    expect(title().duration, const Duration(milliseconds: 150));
    await t.pump(const Duration(milliseconds: 150));
    scroll.jumpTo(0);
    await t.pump();
    expect(title().opacity, 0);
  });
}
