import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  for (final sliver in [false, true]) {
    testWidgets(
      'load view tracks the current source, extra dependencies and replacement, sliver=$sliver',
      (t) async {
        final a = signal<LoadingState<int>>(LoadingState.loading());
        final b = signal<LoadingState<int>>(const Success(5));
        final suffix = signal('first');
        int builds = 0;
        Widget page(ReadonlySignal<LoadingState<int>> source) {
          Widget render(BuildContext context, LoadingState<int> state) {
            builds++;
            final title = Text('${state.dataOrNull} ${suffix.value}');
            return sliver ? SliverToBoxAdapter(child: title) : title;
          }

          return MaterialApp(
            home: sliver
                ? CustomScrollView(
                    slivers: [LoadView.sliver(source: source, builder: render)],
                  )
                : LoadView(source: source, builder: render),
          );
        }

        await t.pumpWidget(page(a));
        expect(find.text('null first'), findsOneWidget);
        a.value = const Success(4);
        await t.pumpAndSettle();
        expect(find.text('4 first'), findsOneWidget);
        suffix.value = 'second';
        await t.pump();
        expect(find.text('4 second'), findsOneWidget);
        await t.pumpWidget(page(b));
        await t.pumpAndSettle();
        final previous = builds;
        a.value = const Success(7);
        await t.pump();
        expect(builds, previous);
        expect(find.text('5 second'), findsOneWidget);
        b.value = const Success(6);
        await t.pump();
        expect(find.text('6 second'), findsOneWidget);
        await t.pumpWidget(const SizedBox.shrink());
        suffix.value = 'third';
        await t.pump();
        expect(t.takeException(), isNull);
      },
    );
  }
}
