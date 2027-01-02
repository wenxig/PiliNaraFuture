import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/design/debounced_input.dart';
import 'package:signals_core/signals_core.dart' show signal;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

void main() {
  testWidgets('a burst rebuilds exactly one row and no ancestors', (
    tester,
  ) async {
    const count = 128;
    final values = List.generate(count, (_) => signal(0));
    final builds = List.filled(count, 0);
    var outer = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (_) {
            outer++;
            return Column(
              children: [
                for (var i = 0; i < count; i++)
                  SignalBuilder(
                    builder: (_) {
                      builds[i]++;
                      return SizedBox(
                        height: 1,
                        width: 1 + values[i].value.toDouble(),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
    for (var i = 0; i < count; i++) {
      values[(i * 23) % count]
        ..value = 1
        ..value = 2
        ..value = 2;
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();
    expect(builds.toSet(), {2});
    expect(outer, 1);
    await tester.pumpWidget(const SizedBox());
    values.first.value++;
    await tester.pump();
    expect(tester.takeException(), isNull);
    for (final value in values) {
      value.dispose();
    }
  });

  testWidgets('old branches stop observing and clear cancels pending input', (
    tester,
  ) async {
    final owner = GlobalKey<_PanelState>();
    await tester.pumpWidget(_Panel(key: owner));
    final state = owner.currentState!..schedule('a');
    await tester.pump(const Duration(milliseconds: 100));
    state.schedule('b');
    await tester.pump(const Duration(milliseconds: 199));
    expect(state.events, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(state.events, ['b']);
    state
      ..schedule('c')
      ..replaceInput('');
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.events, ['b', '']);
    final prior = state.builds;
    state.content.value = 'hidden';
    await tester.pump();
    expect(state.builds, prior);
    state.schedule('d');
    await tester.pumpWidget(const SizedBox());
    state.schedule('after dispose');
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.events, ['b', '']);
  });
}

class _Panel extends StatefulWidget {
  const _Panel({super.key});
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends DebouncedInputState<_Panel, String> {
  final visible = signal(false);
  final content = signal('');
  final events = <String>[];
  int builds = 0;

  @override
  void onValueChanged(String input) {
    events.add(input);
    visible.value = input.isNotEmpty;
    content.value = input;
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      builds++;
      return SizedBox(
        width: visible.value ? content.value.length.toDouble() : 0,
      );
    },
  );

  @override
  void dispose() {
    visible.dispose();
    content.dispose();
    super.dispose();
  }
}
