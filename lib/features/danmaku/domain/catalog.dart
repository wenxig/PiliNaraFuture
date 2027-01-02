enum ArchiveState {
  queued,
  login,
  paused,
  cancelled,
  failed,
  done;

  static final _states = {for (final state in values) state.name: state};
  static ArchiveState parse(String? value) => _states[value] ?? failed;
}

final class ArchiveEntry {
  ArchiveEntry.fromRow(Map<String, Object?> row)
    : cid = row['cid'] as int,
      title = row['title'] as String,
      part = row['part'] as String,
      state = ArchiveState.parse(row['state'] as String?),
      count = row['count'] as int,
      bytes = row['bytes'] as int,
      lastVisited = row['visited'] as String?,
      updated = DateTime.fromMillisecondsSinceEpoch(row['updated'] as int),
      error = row['error'] as String? ?? '';

  final int cid, count, bytes;
  final String title, part, error;
  final String? lastVisited;
  final ArchiveState state;
  final DateTime updated;

  bool get finished => state == ArchiveState.done;
  bool get runnable => !finished && state != ArchiveState.cancelled;
  bool get hasArchive => finished || count > 0;
  String get label => part.isEmpty ? title : '$title · $part';
}

/// Both tabs are projections of the same queue snapshot. Partial downloads
/// appear in both. Cancelling a download must never discard completed IDs.
final class ArchiveCatalog {
  ArchiveCatalog(
    Iterable<Map<String, Object?>> rows, {
    required this.active,
    required this.nextRequest,
    this.focus,
  }) {
    for (final source in rows) {
      final row = ArchiveEntry.fromRow(source);
      if (row.hasArchive) {
        _append(_archives, row);
        if (row.cid == focus && row.finished) _openArchive = true;
      }
      if (row.runnable) _append(_tasks, row);
    }
  }
  final int? active, focus;
  final DateTime nextRequest;
  final _archives = <ArchiveEntry>[], _tasks = <ArchiveEntry>[];
  bool _openArchive = false;
  int get initialIndex => _openArchive ? 1 : 0;
  late final List<ArchiveEntry> archives = List.unmodifiable(_archives);
  late final List<ArchiveEntry> tasks = List.unmodifiable(_tasks);
  late final Set<int> exportable = Set.unmodifiable(
    _archives.map((row) => row.cid),
  );
  void _append(List<ArchiveEntry> rows, ArchiveEntry row) {
    if (row.cid == focus) {
      rows.insert(0, row);
    } else {
      rows.add(row);
    }
  }
}
