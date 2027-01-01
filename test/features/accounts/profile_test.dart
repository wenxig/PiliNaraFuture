import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

LoginAccount login(String id) => LoginAccount(
  BiliCookieJar.fromJson({'DedeUserID': id}),
  null,
  null,
  null,
  'test',
);

void main() {
  late AccountSelection selection;
  late CoinBalances balances;
  late LoginAccount main;
  late AccountProfile profile;
  late UserInfoData original;
  final reads = <Completer<LoadingState<UserInfoData>>>[];
  final writes = <UserInfoData>[];
  final expired = <Account>[];
  setUp(() {
    reads.clear();
    writes.clear();
    expired.clear();
    main = login('13');
    selection = AccountSelection()..apply({.main: main}, hasLogin: true);
    balances = CoinBalances(selection);
    original = UserInfoData(
      mid: 13,
      uname: 'old',
      money: 8,
      face: 'old',
      isLogin: true,
      isSeniorMember: 1,
    );
    profile = AccountProfile(
      accounts: selection,
      balances: balances,
      read: () => writes.lastOrNull ?? original,
      write: (data) async => writes.add(data),
      fetch: (_) {
        final next = Completer<LoadingState<UserInfoData>>();
        reads.add(next);
        return next.future;
      },
      expire: (session) async => expired.add(session),
      onFailure: (_) => fail('unexpected failure'),
    );
  });

  test('role watchers see one complete update and detect replacement with an equal UID', () {
    final updates = <Set<AccountType>>[];
    final detach = selection.listenRoles({.main, .heartbeat}, updates.add);
    selection.apply({.recommend: login('2')}, hasLogin: true);
    final next = login('13');
    selection
      ..apply({.main: next, .heartbeat: next}, hasLogin: true)
      ..apply({.heartbeat: next}, hasLogin: true)
      ..apply({.heartbeat: main}, hasLogin: true);
    detach();
    selection.apply({.main: main}, hasLogin: true);
    expect(updates, [
      {AccountType.main, AccountType.heartbeat},
      {AccountType.heartbeat},
    ]);
  });

  test(
    'concurrent refreshes share work and preserve confirmed local edits',
    () async {
      final initial = profile.refreshProfile();
      final duplicate = profile.refreshProfile();
      expect(duplicate, same(initial));
      expect(reads, hasLength(1));
      await profile.updateIdentity(
        main,
        name: 'new',
        avatar: 'avatar',
        spent: 6,
      );
      expect(original.uname, 'old');
      expect(original.money, 8);
      expect(profile.userInfo.value.isSeniorMember, original.isSeniorMember);
      reads.single.complete(
        Success(
          UserInfoData(
            mid: 13,
            isLogin: true,
            vipStatus: 1,
            face: 'old',
            uname: 'old',
            money: 8,
          ),
        ),
      );
      await initial;
      expect(profile.userInfo.value.uname, 'new');
      expect(profile.face.value, 'avatar');
      expect(profile.userInfo.value.vipStatus, 1);
      expect(writes.last.money, 2);
      expect(balances.main.amount, 2);
    },
  );

  test('switches with the same login flag notify exactly once and invalidate old completions', () async {
    final changes = <bool>[];
    final stop = profile.isLogin.listenChanges(changes.add);
    addTearDown(stop);
    final old = profile.refreshProfile();
    selection.apply({.main: login('13')}, hasLogin: true);
    profile.syncMainAccount();
    expect(changes, [true]);
    await profile.updateIdentity(main, name: 'stale');
    reads.single.complete(const Failure('expired', code: -101));
    await old;
    expect(expired, isEmpty);
    expect(writes, isEmpty);
    final current = profile.refreshProfile();
    reads.last.complete(const Failure('expired', code: -101));
    await current;
    expect(expired.single, same(selection.main));
  });
  test('an unrelated response never reaches storage', () async {
    final pending = profile.refreshProfile();
    reads.single.complete(
      Success(UserInfoData(mid: 15, isLogin: true, uname: 'other')),
    );
    await pending;
    expect(profile.userInfo.value, same(original));
    expect(writes, isEmpty);
  });
}
