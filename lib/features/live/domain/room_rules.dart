typedef ApplyRoomBlocks = void Function(
  List<String> terms,
  Iterable<int> users,
);

/// Each editor owns one delivery callback. A previous editor may still be
/// waiting for the server when a new one opens.
final class RoomRules {
  List<String> _terms = const [];
  Set<int> _users = const {};
  int _read = 0;
  int _editor = 0;
  int? _room;

  bool blocks(String text, Object uid) =>
      _users.contains(uid) || _terms.any(text.contains);

  void reset() => _select(null);

  void _select(int? room) {
    if (room == _room) return;
    _room = room;
    _read++;
    _editor++;
    _terms = const [];
    _users = const {};
  }

  ApplyRoomBlocks beginRead(int room) {
    _select(room);
    final read = ++_read;
    return (terms, users) {
      if (_read == read) _replace(terms, users);
    };
  }

  ApplyRoomBlocks beginEdit(int room) {
    _select(room);
    final editor = ++_editor;
    return (terms, users) {
      if (_editor != editor) return;
      _read++;
      _replace(terms, users);
    };
  }

  void _replace(List<String> terms, Iterable<int> users) {
    _terms = List.unmodifiable(terms);
    _users = Set.unmodifiable(users);
  }
}
