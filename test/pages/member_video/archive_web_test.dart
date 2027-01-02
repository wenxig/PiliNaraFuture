import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/member_video_web/base/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Archive extends BaseVideoWebCtr<List<String>, String, int> {
  _Archive() : super(1);
  @override
  final order = signal(0);
  final requests = <(int, int)>[];
  final reads = <Completer<LoadingState<List<String>>>>[];
  @override
  Future<LoadingState<List<String>>> customGetData() {
    requests.add((order.peek(), page));
    final r = Completer<LoadingState<List<String>>>();
    reads.add(r);
    return r.future;
  }
}

void main() {
  test('sorting while jumping to a page replaces the older page and resets numbering', () async {
    final archive = _Archive()
      ..totalPage = 8
      ..start();
    addTearDown(archive.dispose);
    final first = archive.queryData();
    archive.jumpToPage(7);
    final seventh = archive.queryData();
    archive.queryBySort(1);
    expect(archive.requests, [(0, 1), (0, 7), (1, 1)]);
    archive.reads[2].complete(const Success(['latest']));
    await archive.queryData();
    archive.reads[1].complete(const Success(['old']));
    archive.reads[0].complete(const Failure('offline'));
    await Future.wait([first, seventh]);
    expect(archive.loadingState.value.data, ['latest']);
    expect(archive.page, 2);
    archive.jumpToPage(100);
    expect(archive.reads, hasLength(3));
  });
}
