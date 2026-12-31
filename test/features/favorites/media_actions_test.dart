import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/pages/common/multi_select/multi_select_controller.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

final class _Media extends SelectionPageModel<List<_Row>, _Row>
    with MediaActions {
  _Media({this.sourceFolder});
  @override
  final int? sourceFolder;
  int removed = 0;
  @override
  void onRemove() {}
  @override
  String? resourceCode(_Row item) => item.id;
  @override
  void updateCount(int count) {
    removed += count;
  }

  @override
  Future<LoadingState<List<_Row>>> customGetData() async =>
      Success([_Row('a'), _Row('b'), _Row('c')]);
}

final class _Row {
  _Row(this.id);
  final String id;
}

void main() {
  test('a snapshot keeps display order for later, reverse for folders, omitting invalid entries', () {
    final input = ['1:2', null, '1:12', '3:2', '3:2'];
    final later = TransferSelection(input, folder: null);
    final folder = TransferSelection(input, folder: 123);
    input.clear();
    expect(folder.payload, '3:2,1:12,1:2');
    expect(later.payload, '1:2,1:12,3:2');
    expect(folder.resources.clear, throwsUnsupportedError);
  });
  test('copy preserves all rows, and moving applies only the acknowledged selection after refresh', () async {
    final list = _Media(sourceFolder: 1)..start();
    addTearDown(list.dispose);
    await list.queryData();
    list.enableMultiSelect.value = true;
    list
      ..onSelect(list.list.last)
      ..onSelect(list.list.first);
    final selection = list.snapshot();
    expect(selection.payload, 'c,a');
    list.reconcileResources(selection.resources, remove: false);
    expect(list.list, hasLength(3));
    expect(list.removed, 0);
    expect(list.checkedCount, 0);
    await list.onRefresh();
    list.enableMultiSelect.value = true;
    list.onSelect(list.list[1]);
    list.reconcileResources(selection.resources);
    expect(list.list.single.id, 'b');
    expect(list.removed, 2);
    expect(list.checkedCount, 1);
    list.reconcileResources(selection.resources);
    expect(list.removed, 2);
  });
  test(
    'only one dialog can submit, and a replaced account leaves the list alone',
    () async {
      LoginAccount login() => LoginAccount(
        BiliCookieJar.fromJson({'DedeUserID': '17'}),
        null,
        null,
        null,
        'test',
      );
      activeAccounts.apply({.main: login()}, hasLogin: true);
      addTearDown(() => activeAccounts.restore([]));
      final list = _Media()..start();
      addTearDown(list.dispose);
      await list.queryData();
      final request = Completer<void>();
      var calls = 0;
      Future<void> run() async {
        calls++;
        await request.future;
      }

      final action = list.runAction(run);
      await list.runAction(run);
      request.complete();
      await action;
      expect(calls, 1);
      activeAccounts.apply({.main: login()}, hasLogin: true);
      list.reconcileResources({'a'});
      expect(list.removed, 0);
      await list.runAction(run);
      expect(calls, 1);
    },
  );
}
