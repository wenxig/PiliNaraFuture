import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

Widget _content([TabController? controller]) => Scaffold(
  appBar: AppBar(
    bottom: TabBar(
      controller: controller,
      tabs: const [
        Tab(text: 'one'),
        Tab(text: 'two'),
        Tab(text: 'three'),
      ],
    ),
  ),
  body: TabBarView(
    controller: controller,
    children: const [
      Center(child: Text('A')),
      Center(child: Text('B')),
      Center(child: Text('C')),
    ],
  ),
);

void main() {
  for (final inherited in [true, false]) {
    testWidgets(
      'a running tab group observes accessibility in both directions, inherited=$inherited',
      (t) async {
        final dispatcher = t.binding.platformDispatcher;
        addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
        final explicit = inherited
            ? null
            : AppTabController(length: 3, vsync: t);
        if (explicit != null) addTearDown(explicit.dispose);
        await t.pumpWidget(
          MaterialApp(
            home: inherited
                ? AppTabs(length: 3, child: _content())
                : _content(explicit),
          ),
        );
        TabController current() =>
            explicit ?? DefaultTabController.of(t.element(find.byType(TabBar)));
        await t.tap(find.text('two'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 40));
        expect(current().animation!.value, inExclusiveRange(0, 1));
        await t.pumpAndSettle();
        expect(find.text('B').hitTestable(), findsOneWidget);
        dispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await t.pump();
        expect(current().index, 1);
        expect(current().animationDuration, Duration.zero);
        await t.tap(find.text('one'));
        await t.pump();
        expect(current().indexIsChanging, isFalse);
        expect(current().animation!.value, 0);
        expect(find.text('A').hitTestable(), findsOneWidget);
        await t.tap(find.text('three'));
        await t.pump();
        expect(current().indexIsChanging, isFalse);
        expect(find.text('C').hitTestable(), findsOneWidget);
        dispatcher.clearAccessibilityFeaturesTestValue();
        await t.pump();
        expect(current().index, 2);
        expect(current().animationDuration, AppMotion.layout);
        await t.tap(find.text('one'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 40));
        expect(current().animation!.value, inExclusiveRange(0, 2));
        await t.pumpAndSettle();
        expect(find.text('A').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'changing the flag cannot force a new controller or break direct manipulation',
    (t) async {
      bool reduced = false;
      final controller = AppTabController(
        length: 3,
        vsync: t,
        reduceMotion: () => reduced,
      );
      addTearDown(controller.dispose);
      await t.pumpWidget(MaterialApp(home: _content(controller)));
      controller.animateTo(1);
      await t.pump();
      await t.pump(const Duration(milliseconds: 30));
      reduced = true;
      controller.animateTo(0, duration: const Duration(seconds: 1));
      await t.pump();
      expect(controller.index, 0);
      expect(controller.animation!.value, 0);
      expect(find.text('A').hitTestable(), findsOneWidget);
      final gesture = await t.startGesture(t.getCenter(find.text('A')));
      await gesture.moveBy(const Offset(-35, 0));
      await gesture.moveBy(const Offset(-160, 0));
      await t.pump();
      expect(controller.animation!.value, inExclusiveRange(0, 1));
      await gesture.up();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
