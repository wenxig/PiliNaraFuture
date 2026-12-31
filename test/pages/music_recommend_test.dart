import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/models_new/music/bgm_recommend_list.dart';
import 'package:pilinarafuture/pages/music/video/controller.dart';

class _List extends MusicRecommendController {
  _List() : super((id: '7', item: MusicDetail.fromJson({})));
  List<BgmRecommend>? data = [
    BgmRecommend.fromJson({'title': 'Alpha', 'play': 1}),
    BgmRecommend.fromJson({
      'title': 'Beta',
      'up_nick_name': 'ALPHA',
      'play': 2,
    }),
    BgmRecommend.fromJson({'title': 'Gamma', 'play': 3}),
  ];
  @override
  Future<LoadingState<List<BgmRecommend>?>> customGetData() async =>
      Success(data);
}

void main() {
  test(
    'two copies of the same recommendation page sort and search independently',
    () async {
      final a = _List()..start();
      final b = _List()..start();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await a.queryData();
      await b.queryData();
      a.searchController.text = 'aLpHa';
      final filtered = a.loadingState.value.data;
      a.searchController.text = 'alpha ';
      expect(a.loadingState.value.data, same(filtered));
      a.sort(.play);
      expect(a.loadingState.value.data!.map((e) => e.title), ['Beta', 'Alpha']);
      expect(b.loadingState.value.data!.map((e) => e.title), [
        'Alpha',
        'Beta',
        'Gamma',
      ]);
      expect(a.data!.first.title, 'Alpha');
      a.data = null;
      await a.onRefresh();
      a.searchController.clear();
      expect(a.loadingState.value.data, isNull);
    },
  );
}
