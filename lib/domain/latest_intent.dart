/// Version check for asynchronous actions that cannot be cancelled mid-call.
/// A new intent revokes all previous callbacks, even when the value repeats.
final class LatestIntent {
  int _revision = 0;

  bool Function() begin() {
    final expected = ++_revision;
    return () => _revision == expected;
  }

  void cancel() {
    _revision++;
  }
}
