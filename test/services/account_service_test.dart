import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late LoginAccount mainAccount;
  late Completer<void> requested;
  late Completer<void> release;

  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('mine-profile-');
    Hive.init(temp.path);
    appStorage.regAdapter();
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.video = await Hive.openBox('video');
    localBoxes.localCache = await Hive.openBox('localCache');
    localBoxes.userInfo = await Hive.openBox<UserInfoData>('userInfo');
    // Exercise only the profile header.
    await localBoxes.setting.put(SettingBoxKey.mineTabs, [-1]);
    Request();
    Request.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final profile = options.path == Api.userInfo;
          if (profile) {
            expect(options.extra['account'], same(mainAccount));
            requested.complete();
            await release.future;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'code': 0,
                'data': profile
                    ? {'mid': 123, 'uname': '测试用户', 'isLogin': true}
                    : {'b_3': 'test', 'b_4': 'test'},
              },
            ),
          );
        },
      ),
    );
    mainAccount = LoginAccount(
      BiliCookieJar.fromJson({
        'DedeUserID': '123',
        'bili_jct': 'csrf',
        'SESSDATA': 'session',
      }),
      null,
      null,
    );
  });
  setUp(() async {
    await localBoxes.userInfo.clear();
    requested = Completer();
    release = Completer();
    activeAccounts.apply({AccountType.main: mainAccount}, hasLogin: true);
  });
  tearDown(Get.reset);
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test(
    'Mine fetches a restored main account even without cached profile data',
    () async {
      final service = Get.put(AccountService());
      final cached = localBoxes.userInfo.watch(key: 'userInfoCache').first;
      final mine = Get.put(MineController());
      expect(service.isLogin.value, isTrue);
      expect(mine.userInfo.value.mid, 123);
      await requested.future;
      release.complete();
      await cached;
      expect(mine.userInfo.value.uname, '测试用户');
      expect(localBoxes.userInfo.get('userInfoCache')?.mid, 123);
    },
  );

  test(
    'ignores another account’s cache and a response arriving after logout',
    () async {
      await localBoxes.userInfo.put(
        'userInfoCache',
        UserInfoData(mid: 456, uname: '旧用户'),
      );
      final service = Get.put(AccountService());
      expect(service.userInfo.value.uname, isNull);
      final pending = service.refreshProfile();
      await requested.future;
      activeAccounts.apply({AccountType.main: AnonymousAccount()}, hasLogin: true);
      service.syncMainAccount();
      release.complete();
      await pending;
      expect(service.isLogin.value, isFalse);
      expect(service.userInfo.value.mid, isNull);
      expect(localBoxes.userInfo.get('userInfoCache')?.mid, 456);
    },
  );
}
