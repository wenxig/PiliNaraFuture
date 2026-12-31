import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class AccountService extends GetxService {
  final userInfo = signal(UserInfoData());
  final Signal<String> face = signal('');
  final Signal<bool> isLogin = signal(false);

  @override
  void onInit() {
    super.onInit();
    syncMainAccount();
  }

  void syncMainAccount() {
    final main = activeAccounts.main;
    final cache = Pref.userInfoCache;
    userInfo.value = main.isLogin && cache?.mid == main.mid
        ? cache!
        : UserInfoData(mid: main.isLogin ? main.mid : null);
    coinBalances.main.seed(userInfo.value.money);
    face.value = userInfo.value.face ?? '';
    if (main.isLogin && isLogin.value) {
      isLogin.notifyMutation();
    } else {
      isLogin.value = main.isLogin;
    }
  }

  Future<void> refreshProfile() async {
    final main = activeAccounts.main;
    if (!main.isLogin) return;
    final balance = coinBalances.main;
    final revision = balance.revision;
    final result = await UserHttp.userInfo(account: main);
    if (!identical(main, activeAccounts.main)) return;
    switch (result) {
      case Success(:final response) when response.isLogin == true:
        if (response.mid != main.mid) return;
        userInfo.value = response;
        face.value = response.face ?? '';
        balance.update(response.money, revision: revision);
        if (response != Pref.userInfoCache) {
          await localBoxes.userInfo.put('userInfoCache', response);
        }
      case Success() || Failure(code: -101):
        await accountActions.deleteAll({main});
      default:
        SmartDialog.showToast(result.toString());
    }
  }
}

mixin AccountMixin on GetLifeCycleBase {
  EffectCleanup? _listener;

  AccountService get accountService => Get.find<AccountService>();

  void onChangeAccount(bool isLogin);

  @override
  void onInit() {
    super.onInit();
    _listener = accountService.isLogin.listenChanges(onChangeAccount);
  }

  @override
  void onClose() {
    _listener?.call();
    _listener = null;
    super.onClose();
  }
}
