import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/domain/directory.dart';
import 'package:pilinarafuture/features/video/domain/episode_path.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/section.dart';
import 'package:pilinarafuture/models_new/video/video_detail/ugc_season.dart';

void main() {
  List<MediaListItemModel> media(List<int?> ids) => [
    for (final id in ids)
      MediaListItemModel.fromJson({
        'bv_id': 'v$id',
        'id': id,
        'type': id == 0 ? 24 : 2,
        'pages': [
          {'id': id},
        ],
      }),
  ];
  EpisodeDirectory directory(
    int cid, {
    bool season = true,
    List<int?> parts = const [3, 4, 5],
  }) => EpisodeDirectory.read(
    VideoDetailData(
      bvid: 'v3',
      cid: 3,
      pages: [for (final id in parts) Part(cid: id)],
      ugcSeason: !season
          ? null
          : UgcSeason(
              id: 10,
              sections: [
                for (final ids in <List<int?>>[
                  [1, 2],
                  [],
                  [3, null],
                  [null, 6, 7],
                  [],
                ])
                  SectionItem.fromJson({
                    'episodes': [
                      for (final id in ids) {'cid': id, 'bvid': 'v$id'},
                    ],
                  }),
              ],
            ),
    ),
    cid,
  );

  EpisodeMove move(
    int cid, {
    bool forward = true,
    bool season = true,
    bool related = true,
    bool read = false,
    bool shuffled = false,
    String video = 'v3',
    List<int?>? playlist,
    PlayRepeat repeat = PlayRepeat.listOrder,
    EpisodeDirectory? active,
  }) => EpisodePath(
    directory: active ?? directory(cid, season: season),
    video: video,
    cid: cid,
    repeat: repeat,
    related: related,
    media: playlist == null ? null : media(playlist),
    canRead: read,
    shuffle: shuffled,
  ).move(forward: forward);

  int? selected(EpisodeMove move) => (move as PlayEpisode).item.cid;
  test('parts precede seasons and playlists, and parent navigation skips absent rows', () {
    expect(selected(move(3, playlist: [3, 42])), 4);
    expect(selected(move(4, forward: false)), 3);
    expect(selected(move(3, forward: false)), 2);
    expect(selected(move(5)), 6);
    expect(selected(move(5, playlist: [2, 3, null, 0, 9])), 9);
    expect(selected(move(3, playlist: [1, null, 3], forward: false)), 1);
    expect(selected(move(5, active: directory(5, parts: [3, 4, 5, null]))), 6);
  });
  test(
    'switching video before metadata arrives never selects the old parts',
    () {
      expect(selected(move(4, video: 'v4', playlist: [3, 4, 9])), 9);
      expect(move(4, video: 'v4'), EpisodeEdge.stop);
    },
  );
  test(
    'read before wrapping or suggesting, prefetch exactly at the playable edge',
    () {
      for (final repeat in PlayRepeat.values) {
        expect(
          move(5, playlist: [3], read: true, repeat: repeat),
          EpisodeEdge.readPage,
        );
        expect(
          move(3, playlist: [3], read: true, repeat: repeat, forward: false),
          EpisodeEdge.readPage,
        );
      }
      final last = move(5, playlist: [3, 6], read: true) as PlayEpisode;
      expect(last.prefetch, isTrue);
      expect(last.item.cid, 6);
      expect(
        (move(5, playlist: [3, 6, 7], read: true) as PlayEpisode).prefetch,
        isFalse,
      );
    },
  );
  test('cycle, autoplay and shuffle preserve their distinct end rules', () {
    expect(selected(move(5, season: false, repeat: PlayRepeat.listCycle)), 3);
    expect(
      selected(
        move(3, season: false, repeat: PlayRepeat.listCycle, forward: false),
      ),
      5,
    );
    expect(move(5, season: false), EpisodeEdge.stop);
    expect(
      move(5, season: false, repeat: PlayRepeat.autoPlayRelated),
      EpisodeEdge.related,
    );
    expect(
      move(
        5,
        season: false,
        repeat: PlayRepeat.autoPlayRelated,
        related: false,
      ),
      EpisodeEdge.stop,
    );
    expect(
      move(5, playlist: [3], repeat: PlayRepeat.listCycle, shuffled: true),
      EpisodeEdge.stop,
    );
    expect(
      move(5, playlist: [], repeat: PlayRepeat.listCycle),
      EpisodeEdge.replay,
    );
    expect(
      move(3, playlist: [], repeat: PlayRepeat.listCycle, forward: false),
      EpisodeEdge.stop,
    );
    expect(
      move(
        5,
        playlist: [1, 3],
        repeat: PlayRepeat.autoPlayRelated,
        shuffled: true,
      ),
      EpisodeEdge.stop,
    );
  });
  test('empty cursors never produce a negative or off-end index', () {
    for (final forward in [true, false]) {
      for (final cycle in [true, false]) {
        expect(adjacentIndex(0, 0, forward: forward, cycle: cycle), isNull);
        for (final index in [-1, 0, 1, 2]) {
          final next = adjacentIndex(index, 2, forward: forward, cycle: cycle);
          if (next != null) expect(next, inInclusiveRange(0, 1));
        }
      }
    }
    expect(adjacentIndex(1, 2, forward: true, cycle: true), 0);
    expect(adjacentIndex(0, 2, forward: false, cycle: true), 1);
    expect(adjacentIndex(0, 2, forward: false, cycle: false), isNull);
  });
}
