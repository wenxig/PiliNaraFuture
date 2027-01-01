import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:encrypt/encrypt.dart';
import 'package:pointycastle/asymmetric/api.dart' show RSAPublicKey;

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/login_response.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';
import 'package:pilinarafuture/models_new/login_devices/data.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/app_sign.dart';

abstract final class LoginHttp {
  static final String deviceId = ClientIds.genDeviceId();
  static String get _buvid => AnonymousAccount().buvid;
  static final Map<String, String> headers = {
    'buvid': _buvid,
    'env': 'prod',
    'app-key': 'android_hd',
    'user-agent': Constants.userAgent,
    'x-bili-trace-id': Constants.traceId,
    'x-bili-aurora-eid': '',
    'x-bili-aurora-zone': '',
    'bili-http-engine': 'cronet',
    'content-type': 'application/x-www-form-urlencoded; charset=utf-8',
  };

  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<({String authCode, String url})>>
  getHDcode() async {
    final params = {
      // 'local_id': 'Y952A395BB157D305D8A8340FC2AAECECE17',
      'local_id': '0',
      'platform': 'android',
      'mobi_app': 'android_hd',
    };
    AppSign.appSign(params);
    final res = await biliHttp.post(Api.getTVCode, queryParameters: params);

    return res.mapEnvelope((body) {
      final Map<String, dynamic> data = body['data'] as Map<String, dynamic>;
      return (
        authCode: data['auth_code'] as String,
        url: data['url'] as String,
      );
    });
  }

  static Future<LoadingState<LoginAccount>> codePoll(String authCode) async {
    final params = {
      'auth_code': authCode,
      'local_id': '0',
    };
    AppSign.appSign(params);
    final res = await biliHttp.post(Api.qrcodePoll, queryParameters: params);
    return res.payload<LoginAccount, Map<String, dynamic>>(
      (body) => LoginAccount.fromSession(
        body,
        body['cookie_info']['cookies'] as List<dynamic>,
      ),
    );
  }

  // 获取salt与PubKey
  static Future<LoadingState<({String key, String hash})>> getWebKey() async {
    final res = await biliHttp.get(Api.getWebKey);
    //data: {'disable_rcmd': 0, 'local_id': ClientIds.generateBuvid()});
    return res.payload<({String key, String hash}), Map<String, dynamic>>(
      (data) => (
        key: LoginResponse.text(data['key']),
        hash: data['hash'] as String? ?? '',
      ),
    );
  }

  static Future<LoadingState<LoginStep<String>>> sendSmsCode({
    required Object cid,
    required String tel,
    // String? deviceTouristId,
    String? geeChallenge,
    String? geeSeccode,
    String? geeValidate,
    String? recaptchaToken,
  }) async {
    int timestamp = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'build': '2001100',
      'buvid': _buvid,
      'c_locale': 'zh_CN',
      'channel': 'master',
      'cid': cid,
      // if (deviceTouristId != null) 'device_tourist_id': deviceTouristId,
      'disable_rcmd': '0',
      'gee_challenge': ?geeChallenge,
      'gee_seccode': ?geeSeccode,
      'gee_validate': ?geeValidate,
      'local_id': _buvid,
      // https://chinggg.github.io/post/appre/
      'login_session_id': md5
          .convert(ascii.encode(_buvid + timestamp.toString()))
          .toString(),
      'mobi_app': 'android_hd',
      'platform': 'android',
      'recaptcha_token': ?recaptchaToken,
      's_locale': 'zh_CN',
      'statistics': Constants.statistics,
      'tel': tel,
      'ts': (timestamp ~/ 1000).toString(),
    };
    AppSign.appSign(data);

    final res = await biliHttp.post(
      Api.appSmsCode,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: headers,
      ),
    );

    return LoginResponse.sms(res);
  }

  // app端密码登录
  static Future<LoadingState<LoginStep<PasswordResult>>> loginByPwd({
    required String username,
    required String password,
    required String key,
    required String salt,
    String? geeChallenge,
    String? geeSeccode,
    String? geeValidate,
    String? recaptchaToken,
  }) async {
    final publicKey = RSAKeyParser().parse(key) as RSAPublicKey;
    String passwordEncrypted = Encrypter(
      RSA(publicKey: publicKey),
    ).encrypt(salt + password).base64;

    Map<String, String> data = {
      'bili_local_id': deviceId,
      'build': '2001100',
      'buvid': _buvid,
      'c_locale': 'zh_CN',
      'channel': 'master',
      'device': 'phone',
      'device_id': deviceId,
      //'device_meta': '',
      'device_name': 'vivo',
      'device_platform': 'Android14vivo',
      'disable_rcmd': '0',
      'dt': Uri.encodeComponent(
        Encrypter(
          RSA(publicKey: publicKey),
        ).encrypt(ClientIds.nonce(16)).base64,
      ),
      'from_pv': 'main.homepage.avatar-nologin.all.click',
      'from_url': Uri.encodeComponent('bilibili://pegasus/promo'),
      'gee_challenge': ?geeChallenge,
      'gee_seccode': ?geeSeccode,
      'gee_validate': ?geeValidate,
      'local_id': _buvid, //ClientIds.generateBuvid(),
      'mobi_app': 'android_hd',
      'password': passwordEncrypted,
      'permission': 'ALL',
      'platform': 'android',
      'recaptcha_token': ?recaptchaToken,
      's_locale': 'zh_CN',
      'statistics': Constants.statistics,
      'username': username,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.loginByPwdApi,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: headers,
        //responseType: ResponseType.plain
      ),
    );

    return LoginResponse.password(res);
  }

  // app端短信验证码登录
  static Future<LoadingState<LoginAccount>> loginBySms({
    required String captchaKey,
    required String tel,
    required String code,
    required Object cid,
    required String key,
  }) async {
    final publicKey = RSAKeyParser().parse(key) as RSAPublicKey;
    Map<String, Object> data = {
      'bili_local_id': deviceId,
      'build': '2001100',
      'buvid': _buvid,
      'c_locale': 'zh_CN',
      'captcha_key': captchaKey,
      'channel': 'master',
      'cid': cid,
      'code': code,
      'device': 'phone',
      'device_id': deviceId,
      //'device_meta': '',
      'device_name': 'vivo',
      'device_platform': 'Android14vivo',
      // 'device_tourist_id': '',
      'disable_rcmd': '0',
      'dt': Uri.encodeComponent(
        Encrypter(
          RSA(publicKey: publicKey),
        ).encrypt(ClientIds.nonce(16)).base64,
      ),
      'from_pv': 'main.my-information.my-login.0.click',
      'from_url': Uri.encodeComponent('bilibili://user_center/mine'),
      'local_id': _buvid,
      'mobi_app': 'android_hd',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statistics,
      'tel': tel,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.logInByAppSms,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: headers,
        //responseType: ResponseType.plain
      ),
    );

    return res.payload(LoginResponse.account);
  }

  // 密码登录时风控验证手机
  static Future<LoadingState<({String? number, bool supported})>>
  safeCenterGetInfo({
    required String tmpCode,
  }) async {
    final res = await biliHttp.get(
      Api.safeCenterGetInfo,
      queryParameters: {
        'tmp_code': tmpCode,
      },
    );
    return res
        .payload<({String? number, bool supported}), Map<String, dynamic>>((
          data,
        ) {
          final details = data['account_info'] as Map;
          return (
            number: details['hide_tel'] as String?,
            supported: details['tel_verify'] as bool,
          );
        });
  }

  // 检查原生 iOS 验证码配置是否已失效
  static Future<bool> isGeetestConfigUnavailable(String gt) async {
    try {
      final res = await biliHttp.get(
        'https://api.geetest.com/gettype.php',
        queryParameters: {'gt': gt, 'client_type': 'ios', 'pt': 20},
        options: Options(
          responseType: ResponseType.plain,
          extra: {'account': const NoAccount()},
        ),
      );
      return isMissingCaptchaConfig(res.data as String? ?? '');
    } catch (_) {
      // Transport failures do not prove the registration is unavailable.
      return false;
    }
  }

  // 风控验证手机前的极验验证码
  static Future<LoadingState<LoginCaptcha>> preCapture() async {
    final res = await biliHttp.post(Api.preCapture);

    return res.payload<LoginCaptcha, Map<String, dynamic>>(
      (data) => parseLoginCaptcha(data) ?? (throw const FormatException()),
    );
  }

  // 风控验证手机：发送短信验证码
  static Future<LoadingState<String>> safeCenterSmsCode({
    String? smsType,
    required String tmpCode,
    String? geeChallenge,
    String? geeSeccode,
    String? geeValidate,
    String? recaptchaToken,
    required String refererUrl,
  }) async {
    Map<String, String> data = {
      'disable_rcmd': '0',
      'sms_type': smsType ?? 'loginTelCheck',
      'tmp_code': tmpCode,
      'gee_challenge': ?geeChallenge,
      'gee_seccode': ?geeSeccode,
      'gee_validate': ?geeValidate,
      'recaptcha_token': ?recaptchaToken,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.safeCenterSmsCode,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          "Referer": refererUrl,
        },
      ),
    );

    return res.payload<String, Map<String, dynamic>>(
      (data) => LoginResponse.text(data['captcha_key']),
    );
  }

  // 风控验证手机：提交短信验证码
  static Future<LoadingState<String>> safeCenterSmsVerify({
    String? type,
    required String code,
    required String tmpCode,
    required String requestId,
    required String source,
    required String captchaKey,
    required String refererUrl,
  }) async {
    Map<String, String> data = {
      'type': type ?? 'loginTelCheck',
      'code': code,
      'tmp_code': tmpCode,
      'request_id': requestId,
      'source': source,
      'captcha_key': captchaKey,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.safeCenterSmsVerify,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          "Referer": refererUrl,
        },
      ),
    );

    return res.payload<String, Map<String, dynamic>>(
      (data) => LoginResponse.text(data['code']),
    );
  }

  // 风控验证手机：用oauthCode换回accessToken
  static Future<LoadingState<LoginAccount>> oauth2AccessToken({
    required String code,
  }) async {
    final Map<String, String> data = {
      'build': '2001100',
      'buvid': _buvid,
      // 'c_locale': 'zh_CN',
      // 'channel': 'master',
      'code': code,
      // 'device': 'phone',
      // 'device_id': deviceId,
      // 'device_name': 'vivo',
      // 'device_platform': 'Android14vivo',
      'disable_rcmd': '0',
      'grant_type': 'authorization_code',
      'local_id': _buvid,
      'mobi_app': 'android_hd',
      'platform': 'android',
      // 's_locale': 'zh_CN',
      // 'statistics': Constants.statistics,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.oauth2AccessToken,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: headers,
      ),
    );

    return res.payload(LoginResponse.account);
  }

  static Future<LoadingState<void>> logout(LoginAccount account) async {
    final res = await biliHttp.post(
      Api.logout,
      data: {'biliCSRF': account.csrf},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        extra: {'account': account},
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<LoginDevicesData>> loginDevices() async {
    final account = activeAccounts.main;
    final params = {
      'local_id': _buvid,
      'buvid': _buvid,
      'device_name': 'android',
      'device_platform': 'android',
      'csrf': account.csrf,
      'mobi_app': 'android_hd',
      'platform': 'android',
      'access_key': account.accessKey,
      'statistics': Constants.statistics,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.loginDevices,
      queryParameters: params,
    );
    return res.payload(LoginDevicesData.fromJson);
  }
}
