import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

final class _Model extends ViewModel {
  _Model(this.events, this.id, {this.fail = false, this.failOnClose = false});
  final List<String> events;
  final String id;
  final bool fail;
  final bool failOnClose;

  @override
  void initialize() {
    super.initialize();
    events.add('start $id');
    if (fail) throw StateError('start');
  }

  @override
  void release() {
    expect(disposed, isTrue);
    events.add('stop $id');
    super.release();
    if (failOnClose) throw StateError('stop');
  }
}

class _Page extends StatefulWidget {
  const _Page(this.events, {super.key, this.failOnClose = false});
  final List<String> events;
  final bool failOnClose;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> with ModelOwner {
  late final base = own(_Model(widget.events, 'base'));
  late final panel = own(
    _Model(widget.events, 'panel', failOnClose: widget.failOnClose),
  );

  void attach(_Model model) => own(model);
  void connect(TabChildren<String, _Model> tabs) =>
      onDispose(tabs.attach('tab', base));

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: base.id.length.toDouble(),
      height: panel.id.length.toDouble(),
    );
  }
}

void main() {
  testWidgets(
    'a departing tab cannot clear a newer instance or a sibling window',
    (tester) async {
      final a = GlobalKey<_PageState>();
      final b = GlobalKey<_PageState>();
      final first = TabChildren<String, _Model>(),
          second = TabChildren<String, _Model>();
      final events = <String>[];
      Future<void> draw(bool both) => tester.pumpWidget(
        Column(
          children: [
            if (both) _Page(events, key: a),
            _Page(events, key: b),
          ],
        ),
      );
      await draw(true);
      a.currentState!
        ..connect(first)
        ..connect(second);
      b.currentState!.connect(first);
      expect(first['tab'], same(b.currentState!.base));
      expect(second['tab'], same(a.currentState!.base));
      await draw(false);
      expect(first['tab'], same(b.currentState!.base));
      expect(second['tab'], isNull);
      await tester.pumpWidget(const SizedBox());
      expect(first.mounted, isEmpty);
    },
  );

  test('partial setup is released and a closed instance cannot restart', () {
    final events = <String>[];
    final model = _Model(events, 'a', fail: true);
    expect(model.start, throwsStateError);
    model.dispose();
    expect(model.start, throwsStateError);
    expect(events, ['start a', 'stop a']);
  });

  testWidgets('separate page instances own separate models across rebuilds', (
    tester,
  ) async {
    final a = <String>[];
    final b = <String>[];
    final key = GlobalKey<_PageState>();
    Widget build(bool show) => Column(
      children: [
        if (show) _Page(a, key: key),
        _Page(b, key: const ValueKey('b')),
      ],
    );
    await tester.pumpWidget(build(true));
    final state = key.currentState!;
    expect(() => state.attach(state.base), throwsStateError);
    await tester.pumpWidget(build(true));
    await tester.pumpWidget(build(false));
    expect(a, ['start base', 'start panel', 'stop panel', 'stop base']);
    expect(b, ['start base', 'start panel']);
    expect(() => state.attach(_Model(a, 'late')), throwsStateError);
    await tester.pumpWidget(const SizedBox());
    expect(a, b);
  });

  testWidgets('a failing child cannot strand its parent during disposal', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(_Page(events, failOnClose: true));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isA<StateError>());
    expect(events, ['start base', 'start panel', 'stop panel', 'stop base']);
  });
}
