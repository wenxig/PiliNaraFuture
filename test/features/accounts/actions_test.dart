import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

LoginAccount login(String id, [Set<AccountType>? roles]) => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': id,
    'bili_jct': 'test',
    'SESSDATA': 'fixture',
  }),
  null,
  null,
  roles,
  'fixture',
);

void main() {
  final store = AccountRecords();
  late Directory temp;
  late AccountSelection session;
  late AccountActions actions;
  late Future<void> Function(Account) onChange;
  final events = <Account>[];
  var resets = 0;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('pili-account-actions');
    Hive.init(temp.path);
    appStorage.regAdapter();
    await store.open();
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });
  setUp(() async {
    await store.clear();
    session = AccountSelection();
    events.clear();
    resets = 0;
    onChange = (account) async {
      events.add(account);
    };
    actions = AccountActions(
      records: store,
      selection: session,
      onMainChanged: (a) => onChange(a),
      activate: (_) async {},
      resetGuest: () async {
        resets++;
      },
    );
  });
  test(
    'an open picker cannot overwrite a change queued by another screen',
    () async {
      final first = login('33'), second = login('34');
      await actions.acceptLogin(first);
      await actions.acceptLogin(second);
      final revision = session.revision;
      final change = actions.assign({AccountType.main: first});
      final stale = actions.assign({
        AccountType.main: second,
      }, expectedRevision: revision);
      await expectLater(stale, throwsA(isA<StaleAccountSelection>()));
      await change;
      expect(session.main, same(first));
      expect(session.revision, revision + 1);
      expect(store.lookup('33')?.type, contains(AccountType.main));
    },
  );

  test('replacement preserves durable roles while temporary anonymity stays active', () async {
    final old = login('45', {AccountType.main, AccountType.heartbeat});
    await store.saveLogin(old);
    await actions.start();
    session.apply({AccountType.heartbeat: AnonymousAccount()}, hasLogin: true);
    final replacement = login('45');
    await actions.acceptLogin(replacement);
    expect(events.single, same(replacement));
    expect(session.heartbeat, isA<AnonymousAccount>());
    expect(session.anonymity.value, isTrue);
    expect(replacement.type, {AccountType.main, AccountType.heartbeat});
    expect(resets, 1);
    await actions.deleteAll([old]);
    expect(store.owns(replacement), isTrue);
    expect(session.main, same(replacement));
    await actions.acceptLogin(replacement);
    expect(replacement.type, hasLength(2));
    await actions.start();
    expect(session.heartbeat, same(replacement));
    expect(session.anonymity.value, isFalse);
  });
  test('writes follow intent order, and a rejected stale write cannot break the queue', () async {
    final first = login('1'), second = login('2');
    await actions.acceptLogin(first);
    await actions.acceptLogin(second);
    final chosen = {AccountType.main: first, AccountType.video: second};
    final one = actions.assign(chosen);
    chosen[AccountType.video] = first;
    final invalid = actions.assign({AccountType.main: login('2')});
    final last = actions.assign({AccountType.main: second});
    await Future.wait([one, expectLater(invalid, throwsStateError), last]);
    expect(session.main, same(second));
    expect(session.video, same(second));
    expect(first.type, isEmpty);
    final reopened = AccountSelection()..restore(store.values);
    expect(reopened.byUsage, session.byUsage);
  });
  test('expiry may re-enter actions while profile work is pending', () async {
    final user = login('7');
    await actions.acceptLogin(user);
    onChange = (account) async {
      events.add(account);
      if (account.isLogin) await actions.deleteAll([account]);
    };
    await actions
        .assign({AccountType.main: user, AccountType.video: user})
        .timeout(const Duration(seconds: 2));
    expect(store.isEmpty, isTrue);
    expect(session.main.isLogin, isFalse);
    expect(session.video.isLogin, isFalse);
    expect(events, [user, AnonymousAccount()]);
  });
  test('two simultaneous role edits and a late profile finish cannot restore the first user', () async {
    final a = login('11'), b = login('12');
    await actions.acceptLogin(a);
    await actions.acceptLogin(b);
    final pending = Completer<void>(), started = Completer<void>();
    onChange = (account) async {
      if (identical(account, a)) {
        started.complete();
        await pending.future;
      }
    };
    final old = actions.assign({AccountType.main: a});
    await started.future;
    await actions
        .assign({AccountType.main: b})
        .timeout(const Duration(seconds: 2));
    pending.complete();
    await old;
    expect(session.main, same(b));
    expect(a.type, isEmpty);
    expect(b.type, {AccountType.main});
  });
  test('backup replaces existing role owners in one batch and preserves other roles', () async {
    final a = login('1', {AccountType.main, AccountType.video});
    await store.saveLogin(a);
    await actions.start();
    await actions.importJsonAccount({
      '2': login('2', {AccountType.main}).toJson(),
      '3': login('3', {AccountType.main}).toJson(),
    });
    expect(a.type, {AccountType.video});
    expect(store.lookup('2')!.type, isEmpty);
    expect(session.main.mid, 3);
    expect(session.video, same(a));
    expect(
      store.values.where((a) => a.type.contains(AccountType.main)),
      hasLength(1),
    );
    await actions.clear();
    expect(session.byUsage.every((a) => !a.isLogin), isTrue);
    expect(store.isEmpty, isTrue);
    expect(events.map((e) => e.mid), [3, 0]);
  });
}
