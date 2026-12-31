import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/models_new/sub/sub/data.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/pages/subscription/controller.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

class _Subscriptions extends SubController {
  final ack = Completer<LoadingState<void>>();
  final calls = <SubscriptionId>[];
  Completer<void>? read;

  @override
  Future<LoadingState<void>> unfavorite(SubscriptionId id) {
    calls.add(id);
    return ack.future;
  }

  @override
  Future<LoadingState<SubData>> customGetData() async {
    await read?.future;
    return Success(
      SubData.fromJson({
        'list': [
          for (final type in [11, 21]) {'id': 12, 'type': type},
        ],
      }),
    );
  }
}

void main() {
  void login() => activeAccounts.apply({
    .main: LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '17'}),
      null,
      null,
      null,
      'test',
    ),
  }, hasLogin: true);
  late _Subscriptions list;
  setUp(() async {
    login();
    list = _Subscriptions()..start();
    await list.queryData();
  });
  tearDown(() {
    list.dispose();
    activeAccounts.restore([]);
  });

  test('a folder and a series may have the same ID; a pending read cannot undo removal', () async {
    final work = list.remove(list.loadingState.value.data!.first);
    expect(await list.remove(SubItemModel(id: 12)), isNull);
    expect(await list.remove(SubItemModel(id: 12, type: 11)), isNull);
    list.read = Completer();
    final pending = list.onRefresh();
    list.ack.complete(const Success(null));
    await work;
    list.read!.complete();
    await pending;
    expect(list.calls, [(id: 12, type: 11)]);
    expect(list.loadingState.value.data!.single.type, 21);
    await list.onRefresh();
    expect(list.loadingState.value.data!.length, 2);
  });
  test('replacing a login with the same uid revokes the old dialog', () async {
    final input = list.loadingState.value.data!.first;
    final work = list.remove(input);
    login();
    list.ack.complete(const Success(null));
    expect(await work, isNull);
    expect(await list.remove(input), isNull);
    expect(list.calls, hasLength(1));
    expect(list.loadingState.value.data, hasLength(2));
  });
}
