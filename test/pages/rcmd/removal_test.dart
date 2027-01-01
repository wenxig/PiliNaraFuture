import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Video extends BaseRcmdVideoItemModel {
  _Video(int id) {
    aid = id;
  }
}

class _Offline extends RcmdController {
  @override
  Future<void> queryData([bool isRefresh = true]) async {}
}

void main() {
  setUpAll(() async {
    final folder = await Directory.systemTemp.createTemp('rcmd_');
    Hive.init(folder.path);
    localBoxes.setting = await Hive.openBox('setting');
    addTearDown(() async {
      await Hive.close();
      await folder.delete(recursive: true);
    });
  });
  test('a menu action tracks the exact card across removal and retained older results', () {
    final model = _Offline()..start();
    addTearDown(model.dispose);
    final old = _Video(2);
    final a = _Video(1);
    final b = _Video(2);
    final previous = [a, b, old];
    model.loadingState.value = Success(previous);
    model
      ..lastRefreshAt = 2
      ..removeRecommendation(a);
    expect(model.lastRefreshAt, 1);
    model.removeRecommendation(old);
    expect(model.loadingState.value.data, [b]);
    expect(model.lastRefreshAt, 1);
    expect(previous, [a, b, old]);
    final result = model.loadingState.value;
    model.removeRecommendation(a);
    expect(model.loadingState.value, same(result));
    final replacement = _Video(2);
    model.loadingState.value = Success([replacement, b]);
    model.removeRecommendation(b);
    expect(model.loadingState.value.data, [replacement]);
    model
      ..dispose()
      ..removeRecommendation(replacement);
    expect(model.loadingState.value.data, [replacement]);
  });

  test(
    'the same video fetched in a new session is a different recommendation',
    () {
      final model = _Offline()..start();
      addTearDown(model.dispose);
      final a = _Video(1);
      final b = _Video(1);
      model.loadingState.value = Success([a]);
      model.loadingState.value = const Failure('offline');
      model.removeRecommendation(a);
      expect(model.loadingState.value, isA<Failure>());
      model.loadingState.value = Success([b]);
      model.removeRecommendation(a);
      expect(model.loadingState.value.data, [b]);
    },
  );
}
