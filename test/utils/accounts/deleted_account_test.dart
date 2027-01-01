import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

LoginAccount _account() => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': '123',
    'bili_jct': 'csrf',
  }),
  'access-key',
  'refresh-token',
);

LoginAccount _login(String id, Set<AccountType> roles) => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': id,
    'bili_jct': 'csrf',
    'SESSDATA': 'session',
  }),
  null,
  null,
  roles,
);

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'pilinarafuture-account-test-',
    );
    Hive.init(tempDir.path);
    appStorage.regAdapter();
    // LoginAccountAdapter.write 会经 LoginAccount.buvid 读取本地设置，
    // 取不到时回退到 localCache 的指纹缓存，两个盒都要开
    localBoxes.setting = await Hive.openBox('test_setting_deleted_account');
    localBoxes.localCache = await Hive.openBox(
      'test_local_cache_deleted_account',
    );
    await accountRecords.open();
  });

  setUp(accountRecords.clear);

  test(
    'anonymous identity migrates only after the new value is stored',
    () async {
      await prefs.remove(K.buvid);
      await localBoxes.localCache.put(K.buvid.address, 'from-cache');
      final removed = localBoxes.localCache.watch(key: K.buvid.address).first;
      expect(AnonymousAccount().buvid, 'from-cache');
      expect((await removed).deleted, isTrue);
      expect(prefs.stored(K.buvid), 'from-cache');
      await localBoxes.localCache.put(K.buvid.address, 'old');
      expect(AnonymousAccount().buvid, 'from-cache');
      expect(localBoxes.localCache.get(K.buvid.address), 'old');
      await localBoxes.localCache.delete(K.buvid.address);
      await prefs.remove(K.buvid);
    },
  );

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('late account changes cannot recreate a deleted account', () async {
    final account = _account();
    await accountRecords.saveLogin(account);
    expect(accountRecords.snapshot().containsKey('123'), isTrue);

    final lateResponse = Completer<void>();
    final persistLateResponse = lateResponse.future.then((_) {
      account.cookieJar.saveFromResponse(
        Uri.parse('https://www.bilibili.com'),
        [Cookie('SESSDATA', 'late-cookie')..setBiliDomain()],
      );
      return accountRecords.persist(account);
    });

    await accountRecords.remove(account);
    lateResponse.complete();
    await persistLateResponse;

    expect(accountRecords.snapshot().containsKey('123'), isFalse);
  });

  test(
    'delete tombstone is active before asynchronous deletion completes',
    () async {
      final account = _account();
      await accountRecords.saveLogin(account);

      final deletion = accountRecords.remove(account);
      await accountRecords.persist(account);
      await deletion;

      expect(accountRecords.snapshot().containsKey('123'), isFalse);
    },
  );

  test('a previous login cannot overwrite or delete its replacement', () async {
    final old = _account();
    final fresh = _account();
    expect(old, fresh);
    await accountRecords.saveLogin(old);
    await accountRecords.saveLogin(fresh);
    await accountRecords.persist(old);
    await accountRecords.remove(old);
    expect(accountRecords.owns(old), isFalse);
    expect(accountRecords.owns(fresh), isTrue);
    expect(accountRecords.snapshot()['123'], same(fresh));
    await accountRecords.clear();
    await accountRecords.persist(fresh);
    expect(accountRecords.isEmpty, isTrue);
  });

  test(
    'a mixed or ambiguous backup cannot partially replace a login',
    () async {
      final current = _account();
      await accountRecords.saveLogin(current);
      final valid = LoginAccount(
        BiliCookieJar.fromJson({
          'DedeUserID': '123',
          'bili_jct': 'csrf',
          'SESSDATA': 'session',
        }),
        null,
        null,
      ).toJson();
      for (final second in [current.toJson(), valid]) {
        await expectLater(
          accountRecords.restore({'123': valid, '456': second}),
          throwsFormatException,
        );
        expect(accountRecords.owns(current), isTrue);
        expect(accountRecords.snapshot().keys, ['123']);
      }
      await accountRecords.restore({'123': valid});
      expect(accountRecords.owns(current), isFalse);
      expect(accountRecords.values.single.isValid, isTrue);
    },
  );

  test('temporary privacy mode leaves saved roles alone, permanent mode survives restore', () async {
    final session = AccountSelection();
    final user = _login('123', AccountType.values.toSet());
    await accountRecords.saveLogin(user);
    session.restore(accountRecords.values);
    expect(session.main, same(user));
    expect(session.anonymity.value, isFalse);
    expect(session.canRecordSearch(enabled: true), isTrue);
    expect(session.canRecordSearch(enabled: false), isFalse);

    final change = {AccountType.heartbeat: AnonymousAccount()};
    session.apply(change, hasLogin: true);
    expect(session.anonymity.value, isTrue);
    expect(session.history, same(user));
    expect(session.canRecordSearch(enabled: true), isFalse);
    expect(user.type, contains(AccountType.heartbeat));
    session.restore(accountRecords.values);
    expect(session.anonymity.value, isFalse);

    session.apply(change, hasLogin: true);
    await accountRecords.assign(change);
    final restored = AccountSelection()..restore(accountRecords.values);
    expect(restored.anonymity.value, isTrue);
    expect(restored.heartbeat, isA<AnonymousAccount>());
    expect(restored.video, same(user));
    expect(restored.get(AccountType.recommend), same(user));
    expect(user.type, isNot(contains(AccountType.heartbeat)));
  });

  test(
    'one role update sees the whole batch and cannot select a stale login',
    () async {
      final first = _login('123', AccountType.values.toSet());
      final second = _login('456', {});
      await accountRecords.saveLogin(first);
      await accountRecords.saveLogin(second);
      final changes = <AccountType, Account>{
        AccountType.main: second,
        AccountType.heartbeat: AnonymousAccount(),
        AccountType.video: second,
      };
      final session = AccountSelection()..restore(accountRecords.values);
      var notifications = 0;
      session.anonymity.addListener(() {
        notifications++;
        expect(session.main, same(second));
        expect(session.video, same(second));
        expect(session.get(AccountType.recommend), same(first));
      });
      await accountRecords.assign(changes);
      session.apply(changes, hasLogin: true);
      expect(notifications, 1);
      expect(first.type, {AccountType.recommend});
      expect(second.type, {AccountType.main, AccountType.video});
      await accountRecords.saveLogin(_login('123', {AccountType.recommend}));
      await expectLater(
        accountRecords.assign({AccountType.main: first}),
        throwsStateError,
      );
      expect(second.type, {AccountType.main, AccountType.video});
      expect(() => session.byUsage.clear(), throwsUnsupportedError);
    },
  );

  test('quarantines damaged records and retains valid logins', () async {
    final damaged = _account();
    final valid = LoginAccount(
      BiliCookieJar.fromJson({
        'DedeUserID': '456',
        'bili_jct': 'csrf',
        'SESSDATA': 'session',
      }),
      null,
      null,
    );
    await accountRecords.saveLogin(damaged);
    await accountRecords.saveLogin(valid);

    await accountRecords.quarantineInvalid();

    final quarantine = Hive.box<LoginAccount>('accountQuarantine');
    expect(quarantine.keys, ['123']);
    expect(accountRecords.snapshot().keys, ['456']);
    await accountRecords.clear();
    expect(quarantine.isEmpty, isTrue);
  });
}
