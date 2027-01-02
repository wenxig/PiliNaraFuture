import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/runtime/debounce.dart';

abstract class DebouncedInputState<W extends StatefulWidget, T>
    extends State<W> {
  Duration get duration => const Duration(milliseconds: 200);
  late final _input = Debouncer<T>(onValueChanged, delay: duration);

  void onValueChanged(T input);
  void schedule(T input) => _input.schedule(input);

  void replaceInput(T input) {
    _input.cancel();
    onValueChanged(input);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }
}
