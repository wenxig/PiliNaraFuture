import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/people/application/creator_videos.dart';
import 'package:pilinarafuture/models_new/space/space_archive/data.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';

void main() {
  SpaceArchiveData batch(
    List<int> ids, {
    bool prev = true,
    bool next = true,
    int? count,
  }) => SpaceArchiveData(
    count: count,
    hasPrev: prev,
    hasNext: next,
    item: [
      for (final id in ids)
        SpaceArchiveItem.fromJson({
          'param': id.toString(),
          'bvid': 'video-$id',
          'title': 'Item $id',
          'cover': 'image',
        }),
    ],
  );
  test(
    'both cursors are retained while duplicate rows do not shift the reader',
    () {
      final videos = CreatorVideos();
      expect(videos.merge(batch([3, 3, 4], count: 6), .around), 2);
      expect((videos.first, videos.last), ('3', '4'));
      expect(videos.merge(batch([4, 5, 6], next: false), .next), 2);
      expect(videos.hasPrevious, isTrue);
      expect(videos.hasNext, isFalse);
      expect(videos.merge(batch([1, 2, 3], prev: false), .previous), 2);
      expect(videos.items.map((row) => row.param), [
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
      ]);
      expect(videos.count, 6);
      expect(videos.hasPrevious, isFalse);
      expect(videos.hasNext, isFalse);
    },
  );
  test('repeated or empty pages stop only the affected direction', () {
    final videos = CreatorVideos()..merge(batch([4, 5, 6]), .around);
    expect(videos.merge(batch([5, 6]), .next), 0);
    expect(videos.hasNext, isFalse);
    expect(videos.hasPrevious, isTrue);
    expect(videos.merge(batch([]), .previous), 0);
    expect(videos.hasPrevious, isFalse);
    expect(videos.items.length, 3);
  });
  test(
    'changing order starts a new window without mutating earlier responses',
    () {
      final page = batch([1, 2]);
      final videos = CreatorVideos()..merge(page, .around);
      final old = videos.items;
      videos.merge(batch([3]), .next);
      expect(old.length, 2);
      expect(page.item!.length, 2);
      expect(videos.merge(batch([2, 1]), .around), 2);
      expect((videos.first, videos.last), ('2', '1'));
      expect(videos.hasPrevious, isTrue);
      expect(videos.hasNext, isTrue);
    },
  );
}
