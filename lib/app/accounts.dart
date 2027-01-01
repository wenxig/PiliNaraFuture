import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/app/network_feedback.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/device_credentials.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/platform/web_cookies.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/accounts/account_manager/account_mgr.dart';
import 'package:pilinarafuture/utils/accounts/api_type.dart';

/// Restore the selection synchronously, before any feature can issue a request.
void installAccountSession() {
  _installInterceptors(biliHttp.api);
  _installInterceptors(biliHttp.resources);
  if (!kIsWeb) {
    networkSession.watch(
      Connectivity().onConnectivityChanged.skip(1),
      (error, stack) => unawaited(
        LoggerUtils.recordDiagnostic('网络状态监听失败', {
          'errorType': error.runtimeType.toString(),
        }, enabled: prefs.read(K.enableLog)),
      ),
    );
  }
  final devices = DeviceCredentials(
    biliHttp,
    AnonymousAccount(),
    onRejected: (status) => LoggerUtils.recordDiagnostic(
      '账号设备激活被拒绝',
      {'statusCode': status},
      enabled: prefs.read(K.enableLog),
    ),
  );

  accountActions = AccountActions(
    records: accountRecords,
    selection: activeAccounts,
    activate: devices.activate,
    resetGuest: () => devices.refreshGuest(reset: true),
    onMainChanged: _changeMain,
  );
  unawaited(accountActions.start());
  mainProfile = createMainProfile();
  unawaited(devices.refreshGuest());
  unawaited(_syncBrowser(activeAccounts.main, startup: true));
  unawaited(syncHistoryStatus());
  unawaited(_restoreCoins(activeAccounts.main));
}

AccountProfile createMainProfile() => AccountProfile(
  accounts: activeAccounts,
  balances: coinBalances,
  read: () => localBoxes.cachedProfile,
  write: localBoxes.cacheProfile,
  fetch: (main) => UserHttp.userInfo(account: main),
  expire: (main) => accountActions.deleteAll({main}),
  onFailure: (error) => error.toast(),
  onCacheFailure: (type) => unawaited(
    LoggerUtils.recordDiagnostic('资料缓存写入失败', {
      'errorType': type.toString(),
    }, enabled: prefs.read(K.enableLog)),
  ),
);

Future<void> _restoreCoins(Account account) async {
  if (!account.isLogin) return;
  final cache = localBoxes.cachedProfile;
  if (cache?.mid == account.mid && cache?.money != null) {
    coinBalances.main.seed(cache!.money);
    return;
  }
  final balance = coinBalances.main;
  final revision = balance.revision;
  final res = await UserHttp.getCoin(account: account);
  if (!identical(account, activeAccounts.main)) return;
  if (res case Success(:final response)) {
    balance.update(response, revision: revision);
  }
}

Future<void> _syncBrowser(Account account, {bool startup = false}) async {
  try {
    await (account.isLogin || startup
        ? WebCookies.sync(account, startup: startup)
        : WebCookies.clear());
  } catch (error) {
    await LoggerUtils.recordDiagnostic('浏览器登录状态同步失败', {
      'errorType': error.runtimeType.toString(),
    }, enabled: prefs.read(K.enableLog));
  }
}

Future<void> _changeMain(Account account) async {
  ReplyFilter.accountChanged();
  mainProfile.syncMainAccount();
  final browser = _syncBrowser(account);
  if (!account.isLogin) {
    await Future.wait([browser, localBoxes.clearProfile()]);
    return;
  }
  await Future.wait([
    ?archiveSession.current?.resumeAfterLogin(),
    browser,
    syncHistoryStatus(),
    mainProfile.refreshProfile(),
  ]);
}

void _installInterceptors(Dio client) {
  final accountManager = AccountManager(
    resolve: (path) => switch (ApiType.forPath(
      path,
      anonymous: activeAccounts.anonymity.value,
    )) {
      final type? => activeAccounts.get(type),
      null => AnonymousAccount(),
    },
    persist: accountRecords.persist,
    onCookieFailure: () => unawaited(
      LoggerUtils.recordDiagnostic(
        '账号 Cookie 保存失败',
        const {},
        enabled: prefs.read(K.enableLog),
      ),
    ),
  );
  client.interceptors.addAll([
    accountManager,
    RetryInterceptor(
      client,
      prefs.read(K.retryCount),
      prefs.read(K.retryDelay),
    ),
    InterceptorsWrapper(
      onError: (error, handler) {
        if (error.type != DioExceptionType.cancel && prefs.read(K.enableLog)) {
          unawaited(
            LoggerUtils.recordDiagnostic('网络请求失败', {
              'method': error.requestOptions.method,
              'statusCode': error.response?.statusCode,
              'errorType': error.type.name,
            }),
          );
        }
        handler.next(error);
        showNetworkFailure(error);
      },
    ),
  ]);
}
