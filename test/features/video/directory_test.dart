import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/domain/directory.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/section.dart';
import 'package:pilinarafuture/models_new/video/video_detail/ugc_season.dart';

void main() {
  SectionItem section(int id, List<int>? cids) => SectionItem.fromJson({
    'id': id,
    if (cids != null)
      'episodes': [
        for (final c in cids) {'id': c, 'cid': c, 'bvid': 'v$c'},
      ],
  });
  VideoDetailData data({
    int video = 4,
    List<int?> parts = const [4, 5, 6],
    int season = 10,
    List<SectionItem>? sections,
  }) => VideoDetailData(
    cid: video,
    bvid: 'v$video',
    pages: [for (final cid in parts) Part(cid: cid, part: 'new$cid')],
    ugcSeason: UgcSeason(
      id: season,
      sections:
          sections ??
          [
            section(1, null),
            section(2, [1, 2, 4, 8]),
            section(3, [9, 10]),
          ],
    ),
  );
  test(
    'downloads use source order, skip empty sections, and fall back to parts',
    () {
      final original = data();
      final list = EpisodeDirectory.downloads(original);
      original.ugcSeason!.sections!.clear();
      expect(list.map((e) => e.cid), [1, 2, 4, 8, 9, 10]);
      expect(EpisodeDirectory.downloads(original).map((e) => e.cid), [4, 5, 6]);
      expect(
        EpisodeDirectory.downloads(data(sections: [section(1, [])])),
        hasLength(3),
      );
      expect(EpisodeDirectory.downloads(VideoDetailData()), isEmpty);
    },
  );

  test('changing part never moves the parent episode and refresh replaces the full cursor', () {
    final from = EpisodeDirectory.read(data(), 5);
    expect(from.partIndex, 1);
    expect(from.cursor, (section: 1, episode: 2, seasonCid: 4));
    expect(from.at(6).partIndex, 2);
    expect(from.at(6).cursor, from.cursor);
    final changed = EpisodeDirectory.read(
      data(
        sections: [
          section(2, [4, 3]),
        ],
      ),
      5,
      previous: from,
    );
    expect(changed.cursor, (section: 0, episode: 0, seasonCid: 4));
    final missing = EpisodeDirectory.read(
      data(
        sections: [
          section(6, []),
          section(7, [42]),
        ],
      ),
      77,
      previous: changed,
    );
    expect(missing.cursor, (section: 1, episode: 0, seasonCid: 4));
    expect(missing.partIndex, 0);
    final empty = EpisodeDirectory.read(
      VideoDetailData(),
      1,
      previous: missing,
    );
    expect(empty.cursor, (section: 0, episode: 0, seasonCid: null));
    expect(empty.rotate(season: true), same(empty));
    expect(empty.rotate(season: false), same(empty));
  });

  test('part and section cycles restore server order without changing share page numbers', () {
    final detail = data();
    var directory = EpisodeDirectory.read(detail, 6);
    for (final isSeason in [false, true]) {
      final original = directory.series(season: isSeason)!.items;
      directory = directory.rotate(season: isSeason);
      expect(directory.series(season: isSeason)!.items, original.reversed);
      directory = directory.rotate(season: isSeason, random: Random(1));
      expect(
        directory.series(season: isSeason)!.items,
        unorderedEquals(original),
      );
      expect(directory.series(season: isSeason)!.order, ListOrder.shuffle);
      expect(directory.parts.items[directory.partIndex].cid, 6);
      expect(
        directory
            .sections[directory.cursor.section]
            .items[directory.cursor.episode]
            .cid,
        4,
      );
      expect(directory.sections.last.order, ListOrder.asc);
      directory = directory.rotate(season: isSeason);
      expect(directory.series(season: isSeason)!.items, original);
      expect(directory.series(season: isSeason)!.order, ListOrder.asc);
    }
    expect(detail.pages!.map((p) => p.cid), [4, 5, 6]);
    expect(detail.ugcSeason!.sections![1].episodes!.map((e) => e.cid), [
      1,
      2,
      4,
      8,
    ]);
  });

  test('refresh keeps ordering while matching fresh items by identity across sections', () {
    final first = EpisodeDirectory.read(data(), 5)
        .rotate(season: false)
        .rotate(season: true)
        .rotate(season: true, random: Random(33));
    final old = first.sections[1].items
        .where((e) => e.cid != 2)
        .map((e) => e.cid);
    final fresh = data(
      parts: [4, 5, 7],
      sections: [
        section(2, [1, 3, 4, 8]),
        section(8, [88]),
      ],
    );
    final second = EpisodeDirectory.read(fresh, 5, previous: first);
    expect(second.parts.items.map((p) => p.cid), [7, 5, 4]);
    expect(second.parts.items[1], same(fresh.pages![1]));
    expect(second.sections.first.items.map((p) => p.cid), [...old, 3]);
    expect(
      second.sections.first.items,
      unorderedEquals(fresh.ugcSeason!.sections!.first.episodes!),
    );
    expect(second.sections.first.order, ListOrder.shuffle);
    final third = EpisodeDirectory.read(
      data(video: 8, season: 11),
      8,
      previous: second,
    );
    expect(third.parts.order, ListOrder.asc);
    expect(third.sections[1].order, ListOrder.asc);
  });

  test(
    'duplicate and missing IDs do not drop or duplicate refreshed objects',
    () {
      for (var i = 0; i < 50; i++) {
        final previous = EpisodeDirectory.read(
          data(parts: [null, 1, 1, 3, 4]),
          1,
        ).rotate(season: false).rotate(season: false, random: Random(i));
        final fresh = data(parts: [1, null, 4, 1, null, 2]);
        final current = EpisodeDirectory.read(fresh, 1, previous: previous);
        expect(current.parts.items, unorderedEquals(fresh.pages!));
        expect(current.rotate(season: false).parts.items, fresh.pages);
      }
    },
  );
}
