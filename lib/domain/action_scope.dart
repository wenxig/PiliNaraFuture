import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';

typedef IsCurrent = bool Function();

/// Owner identity must include its generation when a resource can reappear.
/// Return null after disposal or whenever an operation cannot be started.
final class ActionScope<K extends Object> {
  ActionScope(this.identity);
  final Object? Function() identity;
  final _reads = <K, LatestIntent>{};
  final _writes = InFlight<(Object, K), void>();

  /// Only the latest read for this channel can update the current owner.
  IsCurrent begin(K channel) {
    final owner = identity();
    final selected = (_reads[channel] ??= LatestIntent()).begin();
    return () => owner != null && selected() && identity() == owner;
  }

  /// Invalidate a pending snapshot after a confirmed write.
  void invalidate(K channel) => _reads[channel]?.cancel();

  /// Duplicate taps share one server request. An accepted write can still
  /// affect its origin (e.g. a wallet) when its page is no longer current.
  Future<void> run(K action, Future<void> Function(IsCurrent current) task) {
    final owner = identity();
    if (owner == null) return Future.value();
    return _writes.run((owner, action), () => task(() => identity() == owner));
  }
}
