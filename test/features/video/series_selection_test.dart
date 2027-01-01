import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/application/series_selection.dart';
import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

void main() {
  PgcInfoModel info(int season, {int? cid, bool section = false}) {
    final item = {'ep_id': season * 10, 'aid': season, 'cid': cid};
    return PgcInfoModel.fromJson({
      'season_id': season,
      if (section)
        'section': [
          <String, dynamic>{},
          {
            'episodes': [item],
          },
        ]
      else
        'episodes': [item],
    });
  }

  final played = <ResolvedEpisode>[];
  final errors = <Failure>[];
  late SeriesSelection selection;
  late Completer<int?> lookup;
  late Completer<void> started;
  Object? owner;
  setUp(() {
    owner = Object();
    played.clear();
    errors.clear();
    lookup = Completer();
    started = Completer();
    selection = SeriesSelection(
      owner: () => owner,
      resolve: (a, b) {
        started.complete();
        return lookup.future;
      },
      commit: (item, {required manual}) => played.add(item),
      failed: errors.add,
    );
  });

  test(
    'a season switch publishes the resolved part and matching section at once',
    () async {
      final pending = selection.season(
        7,
        (_) async => Success(info(7, section: true)),
      );
      await started.future;
      expect(played, isEmpty);
      lookup.complete(11);
      expect(await pending, isTrue);
      final t = played.single;
      expect(
        (t.section, t.season, t.cid, t.aid, t.id, t.bvid),
        (1, 7, 11, 7, 70, IdUtils.av2bv(7)),
      );
      expect(errors, isEmpty);
    },
  );
  test(
    'an explicit episode prevents an earlier season lookup from taking over',
    () async {
      final slow = Completer<LoadingState<PgcInfoModel>>();
      final pending = selection.season(1, (_) => slow.future);
      final target = info(2, cid: 8);
      expect(
        await selection.episode(
          target,
          target.episodes!.single,
          section: null,
          manual: true,
        ),
        isTrue,
      );
      slow.complete(Success(info(1, cid: 1)));
      expect(await pending, isFalse);
      expect(played.single.cid, 8);
    },
  );
  test('the latest part wins and invalid or superseded replies leave the committed state alone', () async {
    final target = info(3);
    final pending = selection.episode(
      target,
      target.episodes!.single,
      section: null,
      manual: false,
    );
    await started.future;
    expect(
      await selection.season(2, (_) async => Success(info(2, cid: 22))),
      isTrue,
    );
    lookup.complete(33);
    expect(await pending, isFalse);
    expect(
      await selection.season(5, (_) async => Success(info(6, cid: 66))),
      isFalse,
    );
    expect(
      await selection.season(5, (_) async => const Failure('offline')),
      isFalse,
    );
    expect(played.single.cid, 22);
    expect(errors.map((e) => e.kind), [
      FailureKind.unavailable,
      FailureKind.business,
    ]);
  });
  test('release or account replacement suppresses lookup replies', () async {
    final pending = selection.season(7, (_) async => Success(info(7)));
    await started.future;
    owner = null;
    lookup.complete(11);
    expect(await pending, isFalse);
    expect(played, isEmpty);
    expect(errors, isEmpty);
  });
}
