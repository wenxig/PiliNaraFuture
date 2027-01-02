import 'package:pilinarafuture/models_new/space/space_archive/data.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';

/// The creator's videos can be paged in either direction around the one
/// being watched. The previous and next flags belong to opposite edges.
enum ArchiveDirection { around, previous, next }

final class CreatorVideos {
  final _seen = <String>{};
  List<SpaceArchiveItem> _items = const [];
  List<SpaceArchiveItem> get items => _items;
  int? count;
  bool hasPrevious = false;
  bool hasNext = false;
  String? get first => items.firstOrNull?.param;
  String? get last => items.lastOrNull?.param;

  void reset() {
    _seen.clear();
    _items = const [];
    count = null;
    hasPrevious = false;
    hasNext = false;
  }

  int merge(SpaceArchiveData data, ArchiveDirection direction) {
    if (direction == ArchiveDirection.around) reset();
    count = data.count ?? count;
    final added = <SpaceArchiveItem>[];
    for (final item in data.item ?? const <SpaceArchiveItem>[]) {
      final key = item.param ?? item.bvid;
      if (key != null && key.isNotEmpty && !_seen.add(key)) continue;
      added.add(item);
    }
    final oldFirst = first;
    final oldLast = last;
    _items = switch (direction) {
      .around => added,
      .previous => [...added, ...items],
      .next => [...items, ...added],
    };
    if (direction != ArchiveDirection.next) {
      hasPrevious = data.hasPrev == true && first != null && first != oldFirst;
    }
    if (direction != ArchiveDirection.previous) {
      hasNext = data.hasNext == true && last != null && last != oldLast;
    }
    return added.length;
  }
}
