import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/pages/live_area_detail/controller.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';

class _LiveTabs extends LiveAreaDetailController {
  _LiveTabs() : super('2', 11, const TestVSync());
  final reads = <Completer<LoadingState<List<AreaItem>?>>>[];

  @override
  Future<LoadingState<List<AreaItem>?>> customGetData() {
    final read = Completer<LoadingState<List<AreaItem>?>>();
    reads.add(read);
    return read.future;
  }
}

void main() {
  testWidgets(
    'a repeated area can replace its tab controller, including an empty reply',
    (tester) async {
      final owner = _LiveTabs()..start();
      addTearDown(owner.dispose);
      owner.reads.single.complete(
        const Success([AreaItem(id: 1), AreaItem(id: 2)]),
      );
      await tester.pump();
      expect(owner.tabController?.index, 1);
      final old = owner.tabController;
      final request = owner.onRefresh();
      owner.reads.last.complete(const Success([AreaItem(id: '2')]));
      await request;
      expect(owner.tabController?.index, 0);
      expect(old?.animation, isNull);
      final empty = owner.onRefresh();
      owner.reads.last.complete(const Success([]));
      await empty;
      expect(owner.tabController, isNull);
    },
  );
  testWidgets(
    'identical pages in two routes cannot share state or resurrect a disposed ticker',
    (tester) async {
      final a = _LiveTabs()..start(), b = _LiveTabs()..start();
      addTearDown(b.dispose);
      a.dispose();
      for (final owner in [a, b]) {
        owner.reads.single.complete(const Success([AreaItem(id: 2)]));
      }
      await tester.pump();
      expect(a.tabController, isNull);
      expect(b.tabController?.length, 1);
    },
  );
  test('compound area IDs that previously collided remain separate', () {
    final children = TabChildren<(Object?, Object?), String>();
    final detach = children.attach((1, 23), 'first');
    children.attach((12, 3), 'second');
    expect(children[(1, 23)], 'first');
    detach();
    expect(children[(12, 3)], 'second');
  });
}
