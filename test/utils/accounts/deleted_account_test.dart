import 'package:pilinarafuture/features/accounts/data/records.dart';

import 'dart:async';
import 'dart:io';

import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

LoginAccount _account() => LoginAccount(
  BiliCookieJar.fromJson({
    'DedeUserID': '123',
    'bili_jct': 'csrf',
  }),
  'access-key',
  'refresh-token',
);

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'pilinarafuture-account-test-',
    );
    Hive.init(tempDir.path);
    appStorage.regAdapter();
    // LoginAccountAdapter.write 会经 LoginAccount.buvid 读 Pref，
    // 取不到时回退到 localCache 的指纹缓存，两个盒都要开
    localBoxes.setting = await Hive.openBox('test_setting_deleted_account');
    localBoxes.localCache = await Hive.openBox(
      'test_local_cache_deleted_account',
    );
    await accountRecords.open();
  });

  setUp(accountRecords.clear);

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
