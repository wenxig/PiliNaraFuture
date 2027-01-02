/// Applied during synchronous response decoding. Some endpoints intentionally
/// use the block list alone, while normal feed cards allow explicit exceptions.
final class UserVisibility {
  const UserVisibility({required this.blocked, required this.allowed});

  final Set<int> blocked;
  final bool Function(int id) allowed;

  bool accepts(Object? id) =>
      (id is int && allowed(id)) || !blocked.contains(id);
}
