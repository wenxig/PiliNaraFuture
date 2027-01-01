import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/design/route_result.dart';

const _item = ValueKey('panel');

class _CountLayout extends SingleChildRenderObjectWidget {
  const _CountLayout(this.count, {required super.child});
  final VoidCallback count;
  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _LayoutProbe(count);
}

class _LayoutProbe extends RenderProxyBox {
  _LayoutProbe(this.count);
  final VoidCallback count;
  @override
  void performLayout() {
    count();
    super.performLayout();
  }
}

void main() {
  testWidgets(
    'a closing or replaced local sheet cannot pop the next one or the containing page',
    (tester) async {
      final key = GlobalKey<MiniScaffoldState>();
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      Navigator.of(tester.element(find.byType(Scaffold))).push(
        MaterialPageRoute<void>(
          builder: (_) => MiniScaffold(key: key, body: const Text('detail')),
        ),
      );
      await tester.pumpAndSettle();
      final host = key.currentState!;
      late BuildContext first;
      host.showBottomSheet((context) {
        first = context;
        return const Text('A');
      });
      await tester.pumpAndSettle();
      final second = host.showBottomSheet((context) => const Text('B'));
      expect(dismissRoute(first), isFalse);
      await tester.pumpAndSettle();
      final source = tester.element(find.text('B'));
      expect(dismissRoute(source), isTrue);
      expect(dismissRoute(source), isFalse);
      await tester.pumpAndSettle();
      await second;
      expect(find.text('detail'), findsOneWidget);
      expect(find.text('B'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  Widget panel(BuildContext context) => const SizedBox(
    key: _item,
    height: 240,
    width: 400,
    child: ColoredBox(color: Colors.blue),
  );
  for (final reduced in [false, true]) {
    final key = GlobalKey<MiniScaffoldState>();
    Widget app({bool? reduce}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce ?? reduced),
        child: MiniScaffold(key: key, body: const Text('body')),
      ),
    );
    testWidgets(
      'a replacement owns the only back entry, including before mount, reduced=$reduced',
      (tester) async {
        await tester.pumpWidget(app());
        final host = key.currentState!;
        final route = ModalRoute.of(host.context)!;
        final cancelled = host.showBottomSheet(panel);
        host.closeBottomSheet();
        await cancelled;
        expect(route.willHandlePopInternally, isFalse);
        final first = host.showBottomSheet(panel);
        final second = host.showBottomSheet(panel);
        await first;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 48));
        final third = host.showBottomSheet(panel, enableDrag: false);
        await second;
        await tester.pumpAndSettle();
        expect(find.byKey(_item), findsOneWidget);
        expect(route.willHandlePopInternally, isTrue);
        Navigator.pop(host.context);
        await tester.pumpAndSettle();
        await third;
        expect(find.byKey(_item), findsNothing);
        expect(route.willHandlePopInternally, isFalse);
        expect(find.text('body'), findsOneWidget);
        final last = host.showBottomSheet(panel);
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
        await last;
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'only paint changes between entrance frames, cancel never dismisses, reduced=$reduced',
      (tester) async {
        await tester.pumpWidget(app());
        var layouts = 0;
        final host = key.currentState!;
        final close = host.showBottomSheet(
          (context) => _CountLayout(() => layouts++, child: panel(context)),
        );
        await tester.pump();
        final item = find.byKey(_item);
        double top() => tester.getTopLeft(item).dy;
        final start = top();
        await tester.pump(const Duration(milliseconds: 80));
        final middle = top();
        await tester.pumpAndSettle();
        final end = top();
        expect(layouts, 1);
        expect(end, 360);
        expect(start, reduced ? end : greaterThan(middle));
        expect(middle, reduced ? end : greaterThan(end));

        final origin = tester.getTopLeft(item) + const Offset(100, 16);
        final gesture = await tester.startGesture(origin);
        await gesture.moveBy(const Offset(0, 148));
        await tester.pump();
        expect(top(), reduced ? end : greaterThan(end));
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(top(), end);
        await tester.dragFrom(
          origin + const Offset(0, 64),
          const Offset(0, 156),
        );
        await tester.pumpAndSettle();
        expect(top(), end);
        await tester.dragFrom(origin, const Offset(0, 152));
        await tester.pumpAndSettle();
        await close;
        expect(item, findsNothing);
        expect(layouts, 1);
      },
    );
  }

  testWidgets(
    'switching reduced motion during opening or closing preserves the active sheet only',
    (tester) async {
      final key = GlobalKey<MiniScaffoldState>();
      Widget host(bool reduced) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: MiniScaffold(key: key, body: const Text('body')),
        ),
      );
      await tester.pumpWidget(host(false));
      final result = key.currentState!.showBottomSheet(panel);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      await tester.pumpWidget(host(true));
      expect(tester.getTopLeft(find.byKey(_item)).dy, 360);
      await tester.pumpWidget(host(false));
      key.currentState!.closeBottomSheet();
      await tester.pump(const Duration(milliseconds: 48));
      await tester.pumpWidget(host(true));
      await tester.pumpAndSettle();
      await result;
      expect(find.byKey(_item), findsNothing);
    },
  );
}
