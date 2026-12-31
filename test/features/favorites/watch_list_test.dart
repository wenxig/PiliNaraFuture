import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/list.dart';
import 'package:pilinarafuture/pages/fav/pgc/controller.dart';

FavPgcItemModel _item(int id) => FavPgcItemModel(seasonId: id);
List<int?> ids(FavPgcController page) =>
    page.list.map((e) => e.seasonId).toList();

class _Tab extends FavPgcController {
  _Tab(super.shelf, super.status, this._fetch);
  final Future<LoadingState<FavPgcData>> Function() _fetch;
  @override
  Future<LoadingState<FavPgcData>> customGetData() => _fetch();
}

void main() {
  late WatchList shelf;
  late List<FavPgcController> tabs;
  late Completer<LoadingState<String>> ack;
  late List<List<int>> calls;
  late FavPgcController source;
  late FavPgcController destination;
  late Completer<LoadingState<FavPgcData>> read;
  LoadingState<FavPgcData> values(List<int> ids) => Success(
    FavPgcData.fromJson({
      'list': [
        for (final id in ids) {'season_id': id},
      ],
    }),
  );

  setUp(() async {
    tabs = [];
    read = Completer();
    ack = Completer();
    calls = [];
    shelf = WatchList(
      FollowTarget.anime,
      pages: () => tabs,
      send: ({required seasons, required destination}) {
        calls.add(seasons);
        return ack.future;
      },
    );
    source = _Tab(shelf, .watching, () async => values([1, 2, 3]));
    destination = _Tab(shelf, .watched, () => read.future);
    tabs.addAll([source, destination]);
    source.start();
    destination.start();
    await source.queryData();
  });
  tearDown(() {
    for (final tab in tabs) {
      tab.dispose();
    }
  });
  test('a change survives an older destination read, keeping original order and distinct ids', () async {
    expect(FollowTarget.anime.code, 1);
    expect(FollowTarget.series.code, 2);
    final moving = shelf.move(source, [
      _item(1),
      _item(2),
      _item(1),
      FavPgcItemModel(),
    ], .watched);
    expect(await shelf.move(source, [_item(2)], .planned), isNull);
    ack.complete(const Success('ok'));
    expect((await moving)?.isSuccess, isTrue);
    expect(calls, [
      [1, 2],
    ]);
    expect(ids(source), [3]);
    read.complete(values([2, 4, 4]));
    await destination.queryData();
    expect(ids(destination), [1, 2, 4]);
    await source.onLoadMore();
    expect(ids(source), [3]);
  });
  test('a failed or duplicate action never removes a neighbor', () async {
    read.complete(values([4]));
    await destination.queryData();
    expect(await shelf.move(source, [_item(3)], .watching), isNull);
    expect(await shelf.move(source, [FavPgcItemModel()], null), isNull);
    ack.complete(const Failure('offline'));
    expect(await shelf.move(source, [_item(1)], null), isA<Failure>());
    expect(ids(source), [1, 2, 3]);
    expect(ids(destination), [4]);
    ack = Completer()..complete(const Success('ok'));
    await shelf.move(source, [_item(2)], null);
    expect(ids(source), [1, 3]);
    expect(ids(destination), [4]);
  });
}
