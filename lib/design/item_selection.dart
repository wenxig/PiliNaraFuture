import 'package:flutter/foundation.dart';

/// Owned by one list, never by the records it displays. Rows typically have
/// identity semantics. Lookups such as mentions can use stable value equality.
final class ItemSelection<T> extends ChangeNotifier {
  ItemSelection() : _items = Set<T>.identity();
  ItemSelection.byValue() : _items = <T>{};

  final Set<T> _items;

  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;
  bool contains(T item) => _items.contains(item);
  List<T> get items => _items.toList(growable: false);

  void toggle(T item) {
    if (!_items.add(item)) _items.remove(item);
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }

  void replaceAll(Iterable<T> items) {
    final next = items.toList(growable: false);
    _items
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  void retain(Iterable<T> rows) {
    if (_items.isEmpty) return;
    final count = length;
    _items.retainAll(rows);
    if (count != length) notifyListeners();
  }
}
