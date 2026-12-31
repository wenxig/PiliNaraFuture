typedef ReplyDraftKey = ({int type, int oid, int parent});

/// An editor saves on disposal, which may run after the next editor opens.
/// A late save cannot replace a newer draft, nor recreate a published one.
final class ReplyDrafts<T> {
  final _entries = <ReplyDraftKey, ReplyDraft<T>>{};
  bool _closed = false;

  ReplyDraft<T> open(ReplyDraftKey key) {
    if (_closed) throw StateError('Reply drafts already closed');
    final draft = ReplyDraft<T>._(this, key, _entries[key]?.content);
    return _entries[key] = draft;
  }

  void close() {
    _closed = true;
    _entries.clear();
  }
}

final class ReplyDraft<T> {
  ReplyDraft._(this._owner, this._key, this._content);
  final ReplyDrafts<T> _owner;
  final ReplyDraftKey _key;
  List<T>? _content;
  List<T>? get content => _content?.toList();

  void save(List<T> value) {
    if (!identical(_owner._entries[_key], this)) return;
    if (value.isEmpty) {
      discard();
    } else {
      _content = List.unmodifiable(value);
    }
  }

  void discard() {
    if (identical(_owner._entries[_key], this)) _owner._entries.remove(_key);
    _content = null;
  }
}
