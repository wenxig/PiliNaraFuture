import 'package:signals_core/signals_core.dart'
    show EffectCleanup, ReadonlySignal, Signal;

export 'package:signals_core/signals_core.dart'
    show
        EffectCleanup,
        ListSignal,
        MapSignal,
        ReadonlySignal,
        SetSignal,
        Signal,
        computed,
        signal;

extension StateChanges<T> on ReadonlySignal<T> {
  /// Observe future changes only. The caller owns the returned cleanup.
  /// Use subscribe directly when the initial state also needs applying.
  EffectCleanup listenChanges(void Function(T) onChanged) {
    var initialized = false;
    final stop = subscribe((value) {
      if (initialized) onChanged(value);
    });
    initialized = true;
    return stop;
  }
}

extension MutableState<T> on Signal<T> {
  /// Publish an in-place change to the object held by this signal.
  /// When changing a collection in a batch, assign a new snapshot so the
  /// old and new values remain distinct. Assignment and normal collection
  /// signal methods already notify.
  void notifyMutation() => set(peek(), force: true);
}

extension BooleanState on Signal<bool> {
  void invert() => value = !peek();
}
