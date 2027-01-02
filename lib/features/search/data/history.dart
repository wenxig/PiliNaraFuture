import 'dart:convert';

import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/storage/boxes.dart';

final searchHistory = SearchHistory(localBoxes.historyWord);

/// All entry points, including a full settings restore, operate on this one
/// Hive record. A sliver retains its immutable list for its entire build.
final class SearchHistory {
  SearchHistory(this._box);
  final Box<dynamic> _box;
  static const _key = 'cacheList';

  List<String> get words => List<String>.unmodifiable(
    _box.get(_key) as Iterable<Object?>? ?? const [],
  );
  late final Stream<List<String>> changes = _box
      .watch(key: _key)
      .map((_) => words);

  Future<void> record(String term, {required bool enabled}) async {
    if (!enabled || term.isEmpty) return;
    final current = words;
    if (current.firstOrNull == term) return;
    await _box.put(_key, [term, ...current.where((word) => word != term)]);
  }

  Future<void> remove(String term) =>
      _box.put(_key, words.where((word) => word != term).toList());
  Future<void> clear() => _box.delete(_key);

  String exportList() => jsonEncode(words);
  String exportArchive() => jsonEncode({
    '_format': 'piliplay_search_history',
    'historyWord': {_key: words},
  });

  static List<String> decode(Object? data) {
    final raw = switch (data) {
      {'historyWord': {_key: final List<Object?> words}} => words,
      {'historyWord': final Map<Object?, Object?> box} when box.isEmpty =>
        const <String>[],
      final List<Object?> words => words,
      _ => throw const FormatException('搜索记录格式无效'),
    };
    if (raw.any((word) => word is! String)) {
      throw const FormatException('搜索记录格式无效');
    }
    return List<String>.of(raw.cast<String>());
  }

  Future<void> restore(Object? data) => _box.put(_key, decode(data));
}
