import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/domain/catalog.dart';

void main() {
  Map<String, Object?> task(int id, String state, [int count = 0]) => {
    'cid': id,
    'state': state,
    'title': 'video',
    'part': id == 1 ? '' : 'P$id',
    'count': count,
    'bytes': 12,
    'updated': 10000,
    'visited': '2026-12-10',
    'error': '',
  };
  final rows = [
    task(1, 'queued'),
    task(2, 'done'),
    task(3, 'login', 11),
    task(4, 'cancelled', 7),
    task(5, 'paused'),
    task(6, 'unknown'),
  ];

  ArchiveCatalog open(int id) => ArchiveCatalog(
    rows,
    active: 1,
    focus: id,
    nextRequest: DateTime.utc(2027),
  );
  test(
    'partial files remain exportable and the focused row leads both tabs',
    () {
      final catalog = open(3);
      expect(catalog.initialIndex, 0);
      expect(catalog.tasks.map((e) => e.cid), [3, 1, 5, 6]);
      expect(catalog.archives.map((e) => e.cid), [3, 2, 4]);
      expect(catalog.archives.first, same(catalog.tasks.first));
      expect(catalog.exportable, {2, 3, 4});
      expect(catalog.tasks[1].label, 'video');
      expect(catalog.tasks.first.label, 'video · P3');
      expect(catalog.tasks.last.state, ArchiveState.failed);
    },
  );
  test(
    'completed archives open the existing downloads tab even when empty',
    () {
      final catalog = open(2);
      expect(catalog.initialIndex, 1);
      expect(catalog.archives.first.finished, true);
      expect(catalog.archives.last.runnable, false);
      expect(catalog.tasks.clear, throwsUnsupportedError);
      expect(open(42).initialIndex, 0);
    },
  );
  test('large lists project both tabs with a single traversal', () {
    var visits = 0;
    final catalog = ArchiveCatalog(
      Iterable.generate(1000, (i) {
        visits++;
        return task(i, 'queued', 1);
      }),
      active: null,
      nextRequest: DateTime.utc(2027),
    );
    expect(catalog.tasks, hasLength(1000));
    expect(catalog.archives, hasLength(1000));
    expect(catalog.exportable, hasLength(1000));
    expect(visits, 1000);
  });
}
