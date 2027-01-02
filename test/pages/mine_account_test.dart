import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/data.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';

final class _Folders extends FavCtr {
  final requests = <Completer<LoadingState<FavFolderData>>>[];
  @override
  Future<LoadingState<FavFolderData>> customGetData() {
    final job = Completer<LoadingState<FavFolderData>>();
    requests.add(job);
    return job.future;
  }
}

void main() {
  test('a previous login cannot restore data after clearing or replacing the mine tab', () async {
    final section = _Folders()..start();
    addTearDown(section.dispose);
    final first = section.queryData();
    section.resetAccount();
    final next = section.onRefresh(isManual: false);
    expect(section.requests, hasLength(2));
    section.requests.last.complete(Success(FavFolderData(count: 2, list: [])));
    await next;
    section.requests.first.complete(Success(FavFolderData(count: 9, list: [])));
    await first;
    expect(section.count, 2);
    final another = section.onRefresh();
    section.resetAccount();
    section.requests.last.complete(Success(FavFolderData(count: 9, list: [])));
    await another;
    expect(section.loadingState.value, isA<Loading>());
    expect(section.count, isNull);
  });
}
