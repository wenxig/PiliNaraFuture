import 'package:pilinarafuture/features/accounts/data/device_credentials.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';

import 'dart:async';
import 'dart:io';

import 'package:pilinarafuture/common/dial_prefix.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/radio_widget.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';
import 'package:pilinarafuture/models/login/model.dart';
import 'package:pilinarafuture/pages/login/geetest/geetest_webview_dialog.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/login_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as web;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class LoginPageController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController telTextController = TextEditingController();
  final TextEditingController usernameTextController = TextEditingController();
  final TextEditingController passwordTextController = TextEditingController();
  final TextEditingController smsCodeTextController = TextEditingController();
  final TextEditingController cookieTextController = TextEditingController();

  late final codeInfo =
      LoadingState<({String authCode, String url})>.loading().obs;

  late final TabController tabController;

  late final CaptchaDataModel captchaData = CaptchaDataModel();
  late final RxInt qrCodeLeftTime = 180.obs;
  late final RxString statusQRCode = ''.obs;

  late var selectedCountryCodeId = Login.dialPrefix.first;
  late String captchaKey = '';
  late final RxInt smsSendCooldown = 0.obs;
  late int smsSendTimestamp = 0;

  // 定时器
  Timer? qrCodeTimer;
  Timer? smsSendCooldownTimer;

  bool _isReq = false;
  bool _isImportingWebLogin = false;

  static const Set<String> _requiredWebLoginCookies = {
    'SESSDATA',
    'DedeUserID',
    'bili_jct',
  };
  bool _isVerifyingCaptcha = false;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 4, vsync: this)
      ..addListener(_handleTabChange);
  }

  @override
  void onClose() {
    tabController
      ..removeListener(_handleTabChange)
      ..dispose();
    qrCodeTimer?.cancel();
    smsSendCooldownTimer?.cancel();
    telTextController.dispose();
    usernameTextController.dispose();
    passwordTextController.dispose();
    smsCodeTextController.dispose();
    cookieTextController.dispose();
    super.onClose();
  }

  Future<void> refreshQRCode() async {
    final res = await LoginHttp.getHDcode();
    if (res case Success(:final response)) {
      qrCodeTimer?.cancel();
      codeInfo.value = res;
      qrCodeTimer = Timer.periodic(const Duration(milliseconds: 1000), (t) {
        final left = 180 - t.tick;
        if (left <= 0) {
          t.cancel();
          statusQRCode.value = tr('login.qrExpired');
          qrCodeLeftTime.value = 0;
          return;
        }
        qrCodeLeftTime.value = left;
        if (_isReq || tabController.index != 2) return;

        _isReq = true;
        LoginHttp.codePoll(response.authCode).then((value) async {
          _isReq = false;
          if (value['status']) {
            t.cancel();
            statusQRCode.value = tr('login.scanned');
            await setAccount(
              value['data'],
              value['data']['cookie_info']['cookies'],
            );
            Get.back();
          } else if (value['code'] == 86038) {
            t.cancel();
            qrCodeLeftTime.value = 0;
          } else {
            statusQRCode.value = value['msg'];
          }
        });
      });
    }
  }

  void _handleTabChange() {
    if (tabController.index == 2) {
      if (qrCodeTimer == null || !qrCodeTimer!.isActive) {
        refreshQRCode();
      }
    }
  }

  // 申请极验验证码
  Future<void> getCaptcha(
    String geeGt,
    String geeChallenge,
    VoidCallback onSuccess, {
    bool canRefreshRegistration = false,
  }) async {
    if (_isVerifyingCaptcha || isClosed) return;
    _isVerifyingCaptcha = true;
    var succeeded = false;
    try {
      captchaData
        ..validate = null
        ..seccode = null
        ..geetest = null;
      LoginCaptcha session = (
        gt: geeGt,
        challenge: geeChallenge,
        token: captchaData.token,
      );
      if (PlatformUtils.isIOS && canRefreshRegistration) {
        // Only SMS verification supports a new registration from preCapture.
        final resolved = await resolveLoginCaptcha(
          session,
          isUnavailable: LoginHttp.isGeetestConfigUnavailable,
          refresh: () async {
            if (isClosed) return null;
            final res = await LoginHttp.preCapture();
            return res['status'] == true
                ? parseLoginCaptcha(res['data'])
                : null;
          },
        );
        if (isClosed) return;
        if (resolved == null) {
          SmartDialog.showToast(
            tr('pages.login.controller.showtoast_8edae208'),
          );
          return;
        }
        session = resolved;
      }

      final res = await GeetestWebviewDialog.geetest(
        session.gt,
        session.challenge,
      );
      if (res == null || isClosed) return;
      final validate = res['geetest_validate'];
      final seccode = res['geetest_seccode'];
      final challenge = res['geetest_challenge'];
      if (validate is! String ||
          validate.isEmpty ||
          seccode is! String ||
          seccode.isEmpty ||
          challenge is! String ||
          challenge.isEmpty) {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_75e221c9'));
        return;
      }
      captchaData
        ..token = session.token
        ..validate = validate
        ..seccode = seccode
        ..geetest = GeetestData(challenge: challenge, gt: session.gt);
      succeeded = true;
      SmartDialog.showToast(tr('pages.login.controller.showtoast_498b04f0'));
    } catch (_) {
      if (!isClosed) {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_30a3b20e'));
      }
    } finally {
      _isVerifyingCaptcha = false;
    }
    if (succeeded && !isClosed) onSuccess();
  }

  static String validateCookie(String cookie) {
    return cookie
        .split(';')
        .where((e) {
          try {
            Cookie.fromSetCookieValue(e.trim());
          } catch (_) {
            return false;
          }
          return true;
        })
        .join(';');
  }

  // cookie登录
  Future<void> loginByCookie() async {
    if (cookieTextController.text.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_030933f9'));
      return;
    }
    final cookieMap = _cookieMapFromText(cookieTextController.text);
    final verified = await _verifyCookieAccount(
      cookieMap,
      invalidToast: tr('pages.login.controller.invalidtoast_48d57ba4'),
      requestErrorToast: tr(
        'pages.login.controller.requesterrortoast_24ca4b1c',
      ),
    );
    if (!verified) {
      return;
    }
    final saved = await _persistCookieAccount(cookieMap);
    if (saved) {
      await _completeLogin();
      Get.back();
    }
  }

  static Map<String, String> _cookieMapFromText(String cookieText) {
    final map = <String, String>{};
    for (final item in validateCookie(cookieText).split(';')) {
      final trimmed = item.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final cookie = Cookie.fromSetCookieValue(trimmed);
      if (cookie.value.isNotEmpty) {
        map[cookie.name] = cookie.value;
      }
    }
    return map;
  }

  static String _cookieHeader(Map<String, String> cookieMap) {
    return cookieMap.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('; ');
  }

  Future<bool> _verifyCookieAccount(
    Map<String, String> cookieMap, {
    required String invalidToast,
    required String requestErrorToast,
    bool appendRequestError = false,
  }) async {
    if (cookieMap.isEmpty) {
      SmartDialog.showToast(invalidToast);
      return false;
    }
    try {
      final result = await Request().get(
        Api.memberWebAccount,
        options: Options(
          headers: {"cookie": _cookieHeader(cookieMap)},
          extra: {'account': AnonymousAccount()},
        ),
      );
      if (result.data['code'] == 0) {
        return true;
      }
      SmartDialog.showToast(invalidToast);
    } catch (e) {
      SmartDialog.showToast(
        appendRequestError ? '$requestErrorToast: $e' : requestErrorToast,
      );
    }
    return false;
  }

  Future<bool> _persistCookieAccount(
    Map<String, String> cookieMap, {
    String saveErrorToast = '登录失败',
  }) async {
    try {
      await _saveAccount(
        LoginAccount(BiliCookieJar.fromJson(cookieMap), null, null),
      );
      return true;
    } catch (e) {
      SmartDialog.showToast('$saveErrorToast: $e');
      return false;
    }
  }

  Future<bool> importWebLoginAccount({bool showResultToast = false}) async {
    if (!PlatformUtils.isAndroid || _isImportingWebLogin) {
      return false;
    }
    _isImportingWebLogin = true;
    try {
      final cookieManager = web.CookieManager.instance(
        webViewEnvironment: webViewEnvironment,
      );
      final cookiesByName = <String, web.Cookie>{};
      for (final url in const [
        'https://www.bilibili.com',
        'https://passport.bilibili.com',
        'https://api.bilibili.com',
      ]) {
        final cookies = await cookieManager.getCookies(url: web.WebUri(url));
        for (final cookie in cookies) {
          if (_webCookieValue(cookie).isNotEmpty) {
            cookiesByName[cookie.name] = cookie;
          }
        }
      }
      return await _importWebLoginAccountFromCookies(
        cookiesByName.values.toList(),
        showResultToast: showResultToast,
      );
    } catch (e) {
      if (showResultToast) {
        SmartDialog.showToast(
          tr('pages.login.controller.showtoast_a8811799', [e]),
        );
      }
      return false;
    } finally {
      _isImportingWebLogin = false;
    }
  }

  Future<bool> _importWebLoginAccountFromCookies(
    List<web.Cookie> cookies, {
    required bool showResultToast,
  }) async {
    final cookieMap = {
      for (final cookie in cookies)
        if (_webCookieValue(cookie).isNotEmpty)
          cookie.name: _webCookieValue(cookie),
    };
    final missing = _requiredWebLoginCookies.difference(cookieMap.keys.toSet());
    if (missing.isNotEmpty) {
      if (showResultToast) {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_581c5bfa'));
      }
      return false;
    }

    final verified = await _verifyCookieAccount(
      cookieMap,
      invalidToast: tr('pages.login.controller.invalidtoast_581c5bfa'),
      requestErrorToast: tr(
        'pages.login.controller.requesterrortoast_e4343921',
      ),
      appendRequestError: true,
    );
    if (!verified) {
      return false;
    }
    final saved = await _persistCookieAccount(cookieMap);
    if (saved) {
      await _completeLogin();
      return true;
    }
    return false;
  }

  static String _webCookieValue(web.Cookie cookie) =>
      cookie.value?.toString() ?? '';

  // app端密码登录
  Future<void> loginByPassword() async {
    String username = usernameTextController.text;
    String password = passwordTextController.text;
    if (username.isEmpty || password.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_d34e3bd4'));
      return;
    }
    // if ((passwordFormKey.currentState as FormState).validate()) {
    final webKeyRes = await LoginHttp.getWebKey();
    if (!webKeyRes['status']) {
      SmartDialog.showToast(webKeyRes['msg']);
      return;
    }
    String salt = webKeyRes['data']['hash'];
    String key = webKeyRes['data']['key'];
    final res = await LoginHttp.loginByPwd(
      username: username,
      password: password,
      key: key,
      salt: salt,
      geeValidate: captchaData.validate,
      geeSeccode: captchaData.seccode,
      geeChallenge: captchaData.geetest?.challenge,
      recaptchaToken: captchaData.token,
    );
    if (res['status']) {
      final data = res['data'];
      if (data == null) {
        SmartDialog.showToast(
          tr('pages.login.controller.showtoast_bceabb2e', [res["msg"]]),
        );
        return;
      }
      if (data['status'] == 2) {
        SmartDialog.showToast(data['message']);
        // return;
        //{"code":0,"message":"0","ttl":1,"data":{"status":2,"message":"本次登录环境存在风险, 需使用手机号进行验证或绑定","url":"https://passport.bilibili.com/h5-app/passport/risk/verify?tmp_token=9e785433940891dfa78f033fb7928181&request_id=e5a6d6480df04097870be56c6e60f7ef&source=risk","token_info":null,"cookie_info":null,"sso":null,"is_new":false,"is_tourist":false}}
        String url = data['url']!;
        Uri currentUri = Uri.parse(url);
        final safeCenterRes = await LoginHttp.safeCenterGetInfo(
          tmpCode: currentUri.queryParameters['tmp_token']!,
        );
        //{"code":0,"message":"0","ttl":1,"data":{"account_info":{"hide_tel":"111*****111","hide_mail":"aaa*****aaaa.aaa","bind_mail":true,"bind_tel":true,"tel_verify":true,"mail_verify":true,"unneeded_check":false,"bind_safe_question":false,"mid":1111111},"member_info":{"nickname":"xxxxxxx","face":"https://i0.hdslb.com/bfs/face/xxxxxxx.jpg","realname_status":false},"sns_info":{"bind_google":false,"bind_fb":false,"bind_apple":false,"bind_qq":true,"bind_weibo":true,"bind_wechat":false},"account_safe":{"score":80}}}
        if (!safeCenterRes['status']) {
          SmartDialog.showToast(
            tr('pages.login.controller.showtoast_d9f952f6', [
              safeCenterRes['code'],
              safeCenterRes['msg'],
            ]),
          );
          return;
        }
        Map<String, String> accountInfo = {
          "hindTel": safeCenterRes['data']['account_info']!["hide_tel"],
          "hindMail": safeCenterRes['data']['account_info']!["hide_mail"],
        };
        if (!safeCenterRes['data']['account_info']!['tel_verify']) {
          SmartDialog.showToast(
            tr('pages.login.controller.showtoast_67b08286'),
          );
          return;
        }

        TextEditingController textFieldController = TextEditingController();
        String captchaKey = '';
        showDialog(
          context: Get.context!,
          builder: (context) => AlertDialog(
            titlePadding: const .only(left: 16, top: 18, right: 16, bottom: 12),
            contentPadding: const .symmetric(horizontal: 16),
            actionsPadding: const .symmetric(horizontal: 16, vertical: 12),
            title: Text(
              tr('pages.login.controller.text_48d54df7'),
              textAlign: .center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  accountInfo['hindTel'] ??
                      tr('pages.login.controller.text_4588cfc1'),
                  style: const TextStyle(fontSize: 18),
                ),
                // 带有清空按钮的输入框
                TextField(
                  style: const TextStyle(fontSize: 15),
                  controller: textFieldController,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    hintText: tr('pages.login.controller.hinttext_0f570300'),
                    hintStyle: const TextStyle(fontSize: 15),
                    suffixIcon: iconButton(
                      icon: const Icon(Icons.clear),
                      size: 32,
                      onPressed: textFieldController.clear,
                    ),
                    suffixIconConstraints: const BoxConstraints(
                      maxHeight: 32,
                      maxWidth: 32,
                    ),
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                child: Text(tr('pages.login.controller.text_4656fed5')),
                onPressed: () async {
                  final preCaptureRes = await LoginHttp.preCapture();
                  if (!preCaptureRes['status'] ||
                      preCaptureRes['data'] == null) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_d54f2b79', [
                        preCaptureRes['code'],
                        preCaptureRes['msg'],
                        preCaptureRes['data'],
                      ]),
                    );
                    return;
                  }
                  String geeGt = preCaptureRes['data']['gee_gt'];
                  String geeChallenge = preCaptureRes['data']['gee_challenge'];
                  captchaData.token = preCaptureRes['data']['recaptcha_token'];
                  if (!isGeeArgumentValid(geeGt, geeChallenge)) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_9b37d4e5', [
                        preCaptureRes['code'],
                        preCaptureRes['msg'],
                        preCaptureRes['data'],
                      ]),
                    );
                    return;
                  }

                  getCaptcha(geeGt, geeChallenge, () async {
                    final safeCenterSendSmsCodeRes =
                        await LoginHttp.safeCenterSmsCode(
                          tmpCode: currentUri.queryParameters['tmp_token']!,
                          geeChallenge: captchaData.geetest?.challenge,
                          geeSeccode: captchaData.seccode,
                          geeValidate: captchaData.validate,
                          recaptchaToken: captchaData.token,
                          refererUrl: url,
                        );
                    if (!safeCenterSendSmsCodeRes['status']) {
                      SmartDialog.showToast(
                        tr('pages.login.controller.showtoast_0b8b2247', [
                          safeCenterSendSmsCodeRes['code'],
                          safeCenterSendSmsCodeRes['msg'],
                        ]),
                      );
                      return;
                    }
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_f376f468'),
                    );
                    captchaKey =
                        safeCenterSendSmsCodeRes['data']['captcha_key'];
                  }, canRefreshRegistration: true);
                },
              ),
              TextButton(
                onPressed: Get.back,
                child: Text(
                  tr('pages.login.controller.text_2cd0f3be'),
                  style: TextStyle(color: appTheme.theme.colorScheme.outline),
                ),
              ),
              TextButton(
                onPressed: () async {
                  String? code = textFieldController.text;
                  if (code.isEmpty) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_0f570300'),
                    );
                    return;
                  }
                  final safeCenterSmsVerifyRes =
                      await LoginHttp.safeCenterSmsVerify(
                        code: code,
                        tmpCode: currentUri.queryParameters['tmp_token']!,
                        requestId: currentUri.queryParameters['request_id']!,
                        source: currentUri.queryParameters['source']!,
                        captchaKey: captchaKey,
                        refererUrl: url,
                      );
                  if (!safeCenterSmsVerifyRes['status']) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_f57c8ecd', [
                        safeCenterSmsVerifyRes['code'],
                        safeCenterSmsVerifyRes['msg'],
                      ]),
                    );
                    return;
                  }
                  SmartDialog.showToast(
                    tr('pages.login.controller.showtoast_e1f60909'),
                  );
                  final oauth2AccessTokenRes =
                      await LoginHttp.oauth2AccessToken(
                        code: safeCenterSmsVerifyRes['data']['code'],
                      );
                  if (!oauth2AccessTokenRes['status']) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_6d4f6960', [
                        oauth2AccessTokenRes['code'],
                        oauth2AccessTokenRes['msg'],
                      ]),
                    );
                    return;
                  }
                  final data = oauth2AccessTokenRes['data'];
                  if (data['token_info'] == null ||
                      data['cookie_info'] == null) {
                    SmartDialog.showToast(
                      tr('pages.login.controller.showtoast_14d597eb', [
                        oauth2AccessTokenRes["msg"],
                        data,
                      ]),
                    );
                    return;
                  }
                  Get.back();
                  SmartDialog.showToast(
                    tr('pages.login.controller.showtoast_63f2550e'),
                  );
                  TextInput.finishAutofillContext();
                  await setAccount(
                    data['token_info'],
                    data['cookie_info']['cookies'],
                  );
                  Get.back();
                },
                child: Text(tr('pages.login.controller.text_36f33ada')),
              ),
            ],
          ),
        ).whenComplete(textFieldController.dispose);

        return;
      }
      if (data['token_info'] == null || data['cookie_info'] == null) {
        SmartDialog.showToast(
          tr('pages.login.controller.showtoast_14d597eb', [res["msg"], data]),
        );
        return;
      }
      SmartDialog.showToast(tr('pages.login.controller.showtoast_63f2550e'));
      TextInput.finishAutofillContext();
      await setAccount(data['token_info'], data['cookie_info']['cookies']);
      Get.back();
    } else {
      // handle login result
      switch (res['code']) {
        case 0:
          // login success
          break;
        case -105:
          String captureUrl = res['data']['url'];
          Uri captureUri = Uri.parse(captureUrl);
          captchaData.token = captureUri.queryParameters['recaptcha_token']!;
          String geeGt = captureUri.queryParameters['gee_gt']!;
          String geeChallenge = captureUri.queryParameters['gee_challenge']!;

          getCaptcha(geeGt, geeChallenge, loginByPassword);
          break;
        default:
          SmartDialog.showToast(res['msg']);
          // login failed
          break;
      }
    }
    // }
  }

  // 短信验证码登录
  Future<void> loginBySmsCode() async {
    if (telTextController.text.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_b26cdd37'));
      return;
    }
    if (captchaKey.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_19bc556a'));
      return;
    }
    if (smsCodeTextController.text.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_db0b98dd'));
      return;
    }
    if (DateTime.now().millisecondsSinceEpoch - smsSendTimestamp >
        1000 * 60 * 5) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_fa17d917'));
      return;
    }
    final webKeyRes = await LoginHttp.getWebKey();
    if (!webKeyRes['status']) {
      SmartDialog.showToast(webKeyRes['msg']);
      return;
    }
    String key = webKeyRes['data']['key'];
    final res = await LoginHttp.loginBySms(
      tel: telTextController.text,
      code: smsCodeTextController.text,
      captchaKey: captchaKey,
      cid: selectedCountryCodeId.countryId,
      key: key,
    );
    if (res['status']) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_645b934d'));
      final data = res['data'];
      await setAccount(data['token_info'], data['cookie_info']['cookies']);
      Get.back();
    } else {
      SmartDialog.showToast(res['msg']);
    }
  }

  // app端验证码
  Future<void> sendSmsCode() async {
    if (telTextController.text.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_b26cdd37'));
      return;
    }
    final res = await LoginHttp.sendSmsCode(
      tel: telTextController.text,
      cid: selectedCountryCodeId.countryId,
      geeValidate: captchaData.validate,
      geeSeccode: captchaData.seccode,
      geeChallenge: captchaData.geetest?.challenge,
      recaptchaToken: captchaData.token,
    );
    if (res['status']) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_34c680fe'));
      smsSendTimestamp = DateTime.now().millisecondsSinceEpoch;
      smsSendCooldown.value = 60;
      captchaKey = res['data']['captcha_key'];
      smsSendCooldownTimer = Timer.periodic(const Duration(seconds: 1), (
        timer,
      ) {
        smsSendCooldown.value = 60 - timer.tick;
        if (smsSendCooldown <= 0) {
          smsSendCooldownTimer?.cancel();
          smsSendCooldown.value = 0;
        }
      });
    } else {
      // handle login result
      switch (res['code']) {
        case 0:
        case -105:
          String? captureUrl = res['data']?['recaptcha_url'];
          String? geeGt;
          String? geeChallenge;
          if (captureUrl != null && captureUrl.isNotEmpty) {
            Uri captureUri = Uri.parse(captureUrl);
            captchaData.token = captureUri.queryParameters['recaptcha_token'];
            geeGt = captureUri.queryParameters['gee_gt'];
            geeChallenge = captureUri.queryParameters['gee_challenge'];
          }

          if (!isGeeArgumentValid(geeGt, geeChallenge)) {
            if (kDebugMode) {
              debugPrint(
                '验证信息错误：${res["msg"]}\n返回内容：${res["data"]}，尝试另一个验证码接口',
              );
            }
            final preCaptureRes = await LoginHttp.preCapture();
            if (!preCaptureRes['status'] || preCaptureRes['data'] == null) {
              SmartDialog.showToast(
                tr('pages.login.controller.showtoast_d54f2b79', [
                  preCaptureRes['code'],
                  preCaptureRes['msg'],
                  preCaptureRes['data'],
                ]),
              );
              return;
            }
            geeGt = preCaptureRes['data']['gee_gt'];
            geeChallenge = preCaptureRes['data']['gee_challenge'];
            captchaData.token = preCaptureRes['data']['recaptcha_token'];
          }

          if (!isGeeArgumentValid(geeGt, geeChallenge)) {
            SmartDialog.showToast(
              tr('pages.login.controller.showtoast_38b5e04a'),
            );
            return;
          }

          getCaptcha(
            geeGt!,
            geeChallenge!,
            sendSmsCode,
            canRefreshRegistration: true,
          );
          break;
        default:
          SmartDialog.showToast(res['msg']);
          break;
      }
    }
  }

  bool isGeeArgumentValid(String? geeGt, String? geeChallenge) {
    return geeGt?.isNotEmpty == true &&
        geeChallenge?.isNotEmpty == true &&
        captchaData.token?.isNotEmpty == true;
  }

  Future<void> setAccount(Map tokenInfo, List cookieInfo) async {
    final account = LoginAccount(
      BiliCookieJar.fromList(cookieInfo),
      tokenInfo['access_token'],
      tokenInfo['refresh_token'],
    );
    await _saveAccount(account);
    await _completeLogin();
  }

  Future<void> _completeLogin() async {
    if (activeAccounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_645b934d'));
    } else {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_155e6725'));
      await switchAccountDialog(Get.context!);
    }
  }

  Future<void> _saveAccount(LoginAccount account) async {
    for (final type in AccountType.values) {
      if (activeAccounts.get(type).mid == account.mid) {
        account.type.add(type);
      }
    }
    await Future.wait([
      accountRecords.saveLogin(account),
      deviceCredentials.refreshGuest(reset:true),
    ]);
    activeAccounts.apply({
      for (final type in account.type)
        if (activeAccounts.get(type).mid == account.mid) type: account,
    }, hasLogin: true);
    if (identical(activeAccounts.main, account)) {
      await LoginUtils.onLoginMain();
    }
  }

  static Future<void>? switchAccountDialog(BuildContext parentContext) {
    final selectAccount = List.of(activeAccounts.byUsage);
    final options = {
      AnonymousAccount(): '0',
      ...accountRecords.snapshot().map((k, v) => MapEntry(v, k)),
    };
    bool quickSelect = selectAccount.every((e) => e == selectAccount.first);
    return showDialog(
      context: parentContext,
      builder: (context) {
        final colorScheme = ColorScheme.of(context);
        return AlertDialog(
          title: Row(
            crossAxisAlignment: .start,
            children: [
              Text.rich(
                style: const TextStyle(height: 1.5),
                TextSpan(
                  children: [
                    TextSpan(text: tr('pages.login.controller.text_02f0fea7')),
                    TextSpan(
                      text: tr('pages.login.controller.text_83005825'),
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: .compact,
                  tapTargetSize: .shrinkWrap,
                ),
                onPressed: () {
                  quickSelect = !quickSelect;
                  (context as Element).markNeedsBuild();
                },
                child: Text(
                  quickSelect
                      ? tr('pages.login.controller.text_ca3634c7')
                      : tr('pages.login.controller.text_db945cfe'),
                ),
              ),
              IconButton(
                visualDensity: .compact,
                tooltip: tr('pages.login.controller.tooltip_1e2df9c3'),
                onPressed: () async {
                  Get.back();
                  await nav.open(RouteId.loginPage);
                  if (parentContext.mounted) {
                    switchAccountDialog(parentContext);
                  }
                },
                iconSize: 18,
                icon: Icon(Icons.login_outlined, color: colorScheme.secondary),
              ),
            ],
          ),
          titlePadding: const .only(left: 22, top: 16, right: 22, bottom: 3),
          contentPadding: const .symmetric(vertical: 5),
          actionsPadding: const .only(left: 16, right: 16, bottom: 10),
          content: SingleChildScrollView(
            child: AnimatedSize(
              curve: AppMotion.out,
              alignment: .topCenter,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.standard,
              child: quickSelect
                  ? Builder(
                      builder: (context) => RadioGroup<Account>(
                        groupValue: selectAccount[0],
                        onChanged: (v) {
                          selectAccount.fillRange(0, selectAccount.length, v);
                          (context as Element).markNeedsBuild();
                        },
                        child: Column(
                          crossAxisAlignment: .start,
                          children: options.entries
                              .map(
                                (entry) => RadioWidget<Account>(
                                  value: entry.key,
                                  title: entry.value,
                                  mainAxisSize: .max,
                                  padding: PlatformUtils.isDesktop
                                      ? const .only(left: 12)
                                      : const .only(
                                          left: 12,
                                          top: 2,
                                          bottom: 2,
                                        ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: .start,
                      children: AccountType.values
                          .map(
                            (e) => Builder(
                              builder: (context) => RadioGroup<Account>(
                                groupValue: selectAccount[e.index],
                                onChanged: (v) {
                                  selectAccount[e.index] = v!;
                                  (context as Element).markNeedsBuild();
                                },
                                child: WrapRadioOptionsGroup<Account>(
                                  groupTitle: e.title,
                                  options: options,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: Get.back,
              child: Text(
                tr('pages.login.controller.text_2cd0f3be'),
                style: TextStyle(color: colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                Get.back();
                final changes = <AccountType, Account>{};
                for (final type in AccountType.values) {
                  final account = quickSelect
                      ? selectAccount.first
                      : selectAccount[type.index];
                  if (!identical(account, activeAccounts.get(type))) {
                    changes[type] = account;
                  }
                }
                Accounts.assign(changes);
              },
              child: Text(tr('pages.login.controller.text_fac2a67a')),
            ),
          ],
        );
      },
    );
  }
}
