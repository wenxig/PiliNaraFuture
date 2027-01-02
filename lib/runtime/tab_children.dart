import 'package:flutter/foundation.dart';

/// One parent owns these links to its currently mounted tabs. The tab owns
/// its content. A replacement can mount before the old child finishes exiting.
final class TabChildren<K, V extends Object> {
  final _mounted = <K, ({V value, Object owner})>{};

  V? operator [](K key) => _mounted[key]?.value;
  Iterable<V> get mounted => _mounted.values.map((entry) => entry.value);

  VoidCallback attach(K key, V value) {
    final owner = Object();
    _mounted[key] = (value: value, owner: owner);
    return () {
      if (identical(_mounted[key]?.owner, owner)) _mounted.remove(key);
    };
  }
}
