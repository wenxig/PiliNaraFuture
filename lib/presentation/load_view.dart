import 'package:flutter/widgets.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/load_transition.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Observe the smallest subtree that depends on a query. The renderer retains
/// responsibility for special states, filters, and per-page commands.
class LoadView<T> extends StatelessWidget {
  const LoadView({super.key, required this.source, required this.builder})
    : _sliver = false;
  const LoadView.sliver({
    super.key,
    required this.source,
    required this.builder,
  }) : _sliver = true;

  final ReadonlySignal<LoadingState<T>> source;
  final Widget Function(BuildContext, LoadingState<T>) builder;
  final bool _sliver;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final state = source.value;
      final child = builder(context, state);
      return _sliver
          ? LoadTransition.sliver(state: state, child: child)
          : LoadTransition(state: state, child: child);
    },
  );
}
