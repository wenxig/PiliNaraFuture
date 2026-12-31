import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

void main() {
  Map<String, dynamic> episode(int id) => {
    'ep_id': id,
    'id': id + 10,
    'cid': id + 20,
    'aid': id + 30,
    'bvid': IdUtils.av2bv(id + 30),
  };
  PgcInfoModel fixture({
    List<Map<String, dynamic>>? main,
    List<dynamic>? sections,
    int? last,
  }) => PgcInfoModel.fromJson({
    'season_id': 5,
    'episodes': main,
    'section': sections,
    'user_status': {
      'progress': {'last_ep_id': last},
    },
  });
  test('PGC prefers an exact section match, resumes when no id was passed and skips absent lists', () {
    final info = fixture(
      main: [episode(1)],
      sections: [
        <String, dynamic>{},
        {
          'episodes': [episode(2)],
        },
      ],
      last: 2,
    );
    final picked = const EpisodeRequest().resolve(info)!;
    expect(
      (picked.season, picked.id, picked.cid, picked.aid, picked.section),
      (5, 2, 22, 32, 1),
    );
    expect(const EpisodeRequest(epId: 1).resolve(info)!.section, isNull);
    expect(const EpisodeRequest(epId: 3).resolve(info)!.id, 1);
    expect(
      const EpisodeRequest(epId: 3).resolve(info, restoring: true),
      isNull,
    );
    expect(
      const EpisodeRequest()
          .resolve(
            fixture(
              sections: [
                <String, dynamic>{},
                {
                  'episodes': [episode(3)],
                },
              ],
            ),
          )!
          .section,
      1,
    );
  });
  test('course aid takes priority and restoring an explicit address never picks another lesson', () {
    final info = fixture(main: [episode(1), episode(2)], last: 12);
    const course = EpisodeRequest(course: true);
    expect(course.resolve(info)!.id, 12);
    expect(course.resolve(info, restoring: true)!.id, 11);
    expect(
      const EpisodeRequest(course: true, aid: 31, epId: 12).resolve(info)!.id,
      11,
    );
    expect(
      const EpisodeRequest(
        course: true,
        epId: 19,
      ).resolve(info, restoring: true),
      isNull,
    );
  });
  test('missing resource fields and invalid identifiers never open a broken session', () {
    const request = EpisodeRequest();
    expect(request.resolve(fixture()), isNull);
    for (final name in ['cid', 'ep_id', 'bvid']) {
      expect(
        request.resolve(fixture(main: [episode(3)..remove(name)])),
        isNull,
      );
    }
    expect(
      request.resolve(fixture(main: [episode(3)..['bvid'] = 'BV1000000000'])),
      isNull,
    );
    expect(
      const EpisodeRequest(course: true)
          .resolve(fixture(main: [episode(3)..remove('aid')])),
      isNull,
    );
  });
  test('link type, aid and ids survive a query or a protocol-less route', () {
    final request = EpisodeRequest.parse(
      '/cheese/play/ep33?from=feed',
      course: true,
      aid: 4,
    )!;
    expect(
      (request.course, request.aid, request.epId, request.seasonId),
      (true, 4, 33, null),
    );
    expect(
      EpisodeRequest.parse('https://www.bilibili.com/bangumi/play/ss123')!
          .seasonId,
      '123',
    );
    expect(EpisodeRequest.parse('https://example.org'), isNull);
    expect(EpisodeRequest.parse('ep9999999999999999999999999999'), isNull);
  });
}
