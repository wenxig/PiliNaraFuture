/// A drag edits a private list, expressed relative to the preceding item.
/// New pages append without changing already arranged items or the source.
final class OrderDraft<T extends Object> {
  OrderDraft(Iterable<T> initial, this._key) {
    append(initial);
  }

  final Object Function(T) _key;
  final _keys = <Object>{};
  final _items = <T>[];
  final _moves = <({T item, T? after})>[];
  Object keyAt(int index) => _key(_items[index]);
  int get length => _items.length;
  bool get changed => _moves.isNotEmpty;
  T operator [](int index) => _items[index];
  List<T> snapshot() => List.of(_items);
  List<({T item, T? after})> get moves => List.unmodifiable(_moves);

  void append(Iterable<T> items) {
    for (final item in items) {
      if (_keys.add(_key(item))) _items.add(item);
    }
  }

  /// Flutter's onReorderItem already reports the adjusted insertion index.
  void move(int from, int to) {
    if (from == to) return;
    RangeError.checkValidIndex(to, _items);
    final item = _items.removeAt(from);
    _items.insert(to, item);
    _moves.add((item: item, after: to == 0 ? null : _items[to - 1]));
  }
}
