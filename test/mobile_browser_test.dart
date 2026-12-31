import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/webview/browser_controls.dart';

void main() {
  testWidgets('only system back in mobile fullscreen needs confirmation', (
    tester,
  ) async {
    var hints = 0;
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    Future<void> open(bool fullscreen, {bool desktop = false}) async {
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => BrowserControls(
            mobile: !desktop,
            fullscreen: fullscreen,
            onBackHint: () => hints++,
            title: const Text('Browser'),
            progress: const SizedBox.shrink(),
            actions: const [],
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open(true);
    await tester.binding.handlePopRoute();
    expect(hints, 1);
    expect(nav.canPop(), isTrue);
    await tester.pump(const Duration(seconds: 3));
    await tester.binding.handlePopRoute();
    expect(hints, 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    await open(true);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPhysicalSize);
    await open(true);
    await tester.binding.handlePopRoute();
    expect(hints, 3);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    await open(true, desktop: true);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    await open(false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
    expect(hints, 3);
  });

  testWidgets('mobile browser morphs, docks, reverses and preserves its page', (
    tester,
  ) async {
    final view = tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
    const key = ValueKey('page');
    Future<void> show(bool fullscreen, {bool reduced = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.fromLTRB(32, 24, 16, 12),
                  disableAnimations: reduced,
                ),
                child: BrowserControls(
                  fullscreen: fullscreen,
                  onBackHint: () {},
                  title: const Text('Browser'),
                  progress: const SizedBox.shrink(),
                  actions: List.generate(
                    4,
                    (_) => IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.star),
                    ),
                  ),
                  child: const ColoredBox(key: key, color: Colors.white),
                ),
              ),
            ),
          ),
        );
    await show(false);
    final page = find.byKey(key);
    final element = tester.element(page);
    double top() => tester.getTopLeft(page).dy;
    expect(top(), 80);
    await show(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(top(), inExclusiveRange(0, 80));
    await tester.pumpAndSettle();
    expect(tester.getRect(page), Offset.zero & const Size(400, 800));
    expect(find.text('Browser'), findsNothing);
    final arrow = find.byIcon(Icons.chevron_right_rounded);
    expect(arrow.hitTestable(), findsOneWidget);
    await tester.tap(arrow);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton).hitTestable(), findsNothing);
    view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();
    expect(tester.getRect(page), Offset.zero & const Size(800, 400));
    expect(find.byType(BackButton).hitTestable(), findsNothing);
    expect(tester.getCenter(arrow).dx, greaterThan(760));
    await tester.drag(arrow, const Offset(-600, 100));
    await tester.pumpAndSettle();
    expect(tester.getCenter(arrow).dx, lessThan(60));
    await tester.tap(arrow);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton).hitTestable(), findsOneWidget);
    await show(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final before = top();
    expect(before, inExclusiveRange(0, 80));
    await show(true);
    expect(top(), closeTo(before, .01));
    await tester.pumpAndSettle();
    expect(top(), 0);
    view.physicalSize = const Size(400, 800);
    await show(true, reduced: true);
    expect(top(), 0);
    await show(false, reduced: true);
    expect(top(), 80);
    expect(arrow, findsNothing);
    expect(find.text('Browser'), findsOneWidget);
    await show(true, reduced: true);
    expect(top(), 0);
    expect(tester.element(page), same(element));
  });
}
