import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;
import 'package:url_launcher/url_launcher.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/dial_prefix.dart';
import 'package:pilinarafuture/common/widgets/entry_fade.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_insets_safe_area.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/features/accounts/application/qr_login.dart';
import 'package:pilinarafuture/features/accounts/presentation/switcher.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';
import 'package:pilinarafuture/pages/login/controller.dart';
import 'package:pilinarafuture/pages/login/geetest/geetest_webview_dialog.dart';
import 'package:pilinarafuture/pages/login/phone_verification.dart';
import 'package:pilinarafuture/pages/login/web_login_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin, ModelOwner {
  late final _loginPageCtr = own(
    LoginPageController(
      vsync: this,
      onLoggedIn: _close,
      chooseRoles: () => showAccountSwitcher(context),
      captcha: _showCaptcha,
      checkPhone: (check, number, challenges) => showDialog<LoginAccount>(
        context: context,
        builder: (_) => PhoneVerification(
          check: check,
          number: number,
          challenges: challenges,
        ),
      ),
    ),
  );

  Future<CaptchaProof?> _showCaptcha(LoginCaptcha registration) async {
    Map<String, dynamic>? result;
    try {
      result = await GeetestWebviewDialog.geetest(
        context,
        registration.gt,
        registration.challenge,
      );
    } catch (_) {
      if (mounted) {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_30a3b20e'));
      }
      return null;
    }
    if (!mounted || result == null) return null;
    if (result
        case {
          'geetest_validate': final String validate,
          'geetest_seccode': final String seccode,
          'geetest_challenge': final String challenge,
        }
        when validate.isNotEmpty &&
            seccode.isNotEmpty &&
            challenge.isNotEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_498b04f0'));
      return (
        challenge: challenge,
        validate: validate,
        seccode: seccode,
        token: registration.token,
      );
    }
    SmartDialog.showToast(tr('pages.login.controller.showtoast_75e221c9'));
    return null;
  }

  Widget _loginButton(VoidCallback action) => SignalBuilder(
    builder: (_) => OutlinedButton.icon(
      onPressed: _loginPageCtr.busy ? null : action,
      icon: const Icon(Icons.login),
      label: Text(tr('pages.login.view.text_1e2df9c3')),
    ),
  );

  void _close() {
    if (mounted) finishRoute(context);
  }

  // 二维码生成时间
  bool showPassword = false;
  final _qrBoundary = GlobalKey();
  late bool isPortrait;
  late ThemeData theme;
  late EdgeInsets padding;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
    isPortrait = (MediaQuery.orientationOf(context) == Orientation.portrait);
    padding =
        MediaQuery.viewPaddingOf(context).copyWith(top: 0) +
        const EdgeInsets.only(bottom: 25);
  }

  Future<void> _saveCode(LoginCode code) async {
    final boundary = _qrBoundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.attached) return;
    SmartDialog.showLoading(msg: tr('pages.login.view.msg_0674f458'));
    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? data;
      try {
        data = await image.toByteData(format: .png);
      } finally {
        image.dispose();
      }
      if (!mounted || _loginPageCtr.qr.code.value.dataOrNull != code) {
        SmartDialog.dismiss();
        return;
      }
      if (data == null) throw StateError('QR export failed');
      await ImageUtils.saveByteImg(
        bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        fileName:
            "${Constants.appName}_loginQRCode_${DateTime.now().millisecondsSinceEpoch}",
        showLoading: false,
      );
    } catch (_) {
      SmartDialog.dismiss();
      SmartDialog.showToast(tr('people.saveFailed'));
    }
  }

  Widget loginByQRCode() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(tr('pages.login.view.text_732042f6')),
        const SizedBox(height: 20),
        SignalBuilder(
          builder: (_) => Text(
            tr('pages.login.view.text_29237ff3', [
              _loginPageCtr.qr.remaining.value,
            ]),
            style: TextStyle(
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.primaryFixedDim,
            ),
          ),
        ),
        const SizedBox(height: 5),
        SignalBuilder(
          builder: (_) {
            final qr = _loginPageCtr.qr;
            final current = qr.code.value.dataOrNull;
            final usable =
                current != null &&
                qr.remaining.value > 0 &&
                qr.state.value != ScanState.accepted;
            return Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: qr.refresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(tr('pages.login.view.text_20cc23f0')),
                ),
                TextButton.icon(
                  onPressed: usable ? () => _saveCode(current) : null,
                  icon: const Icon(Icons.save),
                  label: Text(tr('pages.login.view.text_c2e9aff5')),
                ),
                if (kDebugMode || PlatformUtils.isMobile)
                  TextButton.icon(
                    onPressed: usable
                        ? () => LinkOpener.open(
                            'bilibili://browser?url=${Uri.encodeComponent(current.url)}',
                            mode: LaunchMode.externalNonBrowserApplication,
                          )
                        : null,
                    icon: const Icon(Icons.open_in_browser_outlined),
                    label: Text(tr('pages.login.view.text_f7155052')),
                  ),
              ],
            );
          },
        ),
        SignalBuilder(
          builder: (_) => LoginQrDisplay(
            state: _loginPageCtr.qr.code.value,
            boundaryKey: _qrBoundary,
            onReload: _loginPageCtr.qr.refresh,
          ),
        ),
        const SizedBox(height: 10),
        SignalBuilder(
          builder: (_) => Text(
            switch (_loginPageCtr.qr.state.value) {
              ScanState.waiting => _loginPageCtr.qr.message.value,
              ScanState.expired => tr('login.qrExpired'),
              ScanState.accepted => tr('login.scanned'),
              ScanState.failed => tr(
                'pages.login.controller.requesterrortoast_e4343921',
              ),
            },
            style: TextStyle(color: theme.colorScheme.secondaryFixedDim),
          ),
        ),
        SignalBuilder(
          builder: (_) {
            final url = _loginPageCtr.qr.code.value.dataOrNull?.url ?? '';
            return GestureDetector(
              onTap: url.isEmpty
                  ? null
                  : () => Utils.copyText(
                      url,
                      toastText: tr('login.clipboard'),
                    ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Text(
                  url,
                  style: theme.textTheme.labelSmall!.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            tr('pages.login.view.text_d173eb2a', [Constants.appName]),
            style: theme.textTheme.labelSmall!.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget loginByCookie() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        Text(tr('pages.login.view.text_71b01ad6')),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            tr('pages.login.view.text_a421ade1'),
            style: theme.textTheme.labelMedium!.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: TextField(
            minLines: 1,
            maxLines: 10,
            controller: _loginPageCtr.cookieTextController,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r"\s"))],
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.cookie_outlined),
              border: const UnderlineInputBorder(),
              labelText: tr('pages.login.view.labeltext_45823eaa'),
              suffixIcon: IconButton(
                onPressed: _loginPageCtr.cookieTextController.clear,
                icon: const Icon(Icons.clear),
              ),
            ),
          ),
        ),
        _loginButton(_loginPageCtr.loginByCookie),
        if (PlatformUtils.isAndroid) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _openWebLogin,
            icon: const Icon(Icons.language_outlined),
            label: Text(tr('pages.login.view.text_1df1146c')),
          ),
        ],
      ],
    );
  }

  Future<void> _openWebLogin() async {
    final account = await showModalBottomSheet<LoginAccount>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.92,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.language_outlined),
              title: Text(tr('pages.login.view.text_658333c8')),
              trailing: IconButton(
                tooltip: tr('pages.login.view.tooltip_3fd47edc'),
                icon: const Icon(Icons.close),
                onPressed: () => finishRoute(context),
              ),
            ),
            Expanded(
              child: WebLoginView(
                padding: MediaQuery.viewPaddingOf(context).copyWith(top: 0),
              ),
            ),
          ],
        ),
      ),
    );
    if (account != null && mounted) {
      await _loginPageCtr.complete(account);
    }
  }

  Widget loginByPassword() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(tr('pages.login.view.text_be4ece4b')),
        const SizedBox(height: 20),
        Padding(
          padding: const .symmetric(horizontal: 20),
          child: AutofillGroup(
            child: Column(
              spacing: 10,
              children: [
                TextField(
                  controller: _loginPageCtr.usernameTextController,
                  autofillHints: const [
                    AutofillHints.telephoneNumber,
                    AutofillHints.email,
                  ],
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r"\s")),
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.account_box),
                    border: const UnderlineInputBorder(),
                    labelText: tr('pages.login.view.labeltext_311bb313'),
                    hintText: tr('pages.login.view.hinttext_c473188f'),
                    suffixIcon: IconButton(
                      onPressed: _loginPageCtr.usernameTextController.clear,
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                ),
                TextField(
                  obscureText: !showPassword,
                  keyboardType: TextInputType.visiblePassword,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r"\s")),
                  ],
                  controller: _loginPageCtr.passwordTextController,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.password),
                    border: const UnderlineInputBorder(),
                    labelText: tr('pages.login.view.labeltext_a621ab60'),
                    suffixIcon: IconButton(
                      onPressed: _loginPageCtr.passwordTextController.clear,
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Row(
          children: [
            const SizedBox(width: 10),
            Checkbox(
              value: showPassword,
              onChanged: (value) => setState(() => showPassword = value!),
            ),
            Text(tr('pages.login.view.text_ffe21a67')),
            const Spacer(),
            TextButton(
              onPressed: () {
                //https://passport.bilibili.com/h5-app/passport/login/findPassword
                //https://passport.bilibili.com/passport/findPassword
                showDialog(
                  context: context,
                  builder: (context) => SimpleDialog(
                    clipBehavior: Clip.hardEdge,
                    title: Text(tr('pages.login.view.text_1d02d7f1')),
                    contentPadding: const .only(top: 2, bottom: 16),
                    children: [
                      Padding(
                        padding: const .fromLTRB(25, 0, 25, 10),
                        child: Text(tr('pages.login.view.text_9f48d216')),
                      ),
                      ListTile(
                        title: Text(tr('pages.login.view.text_6e85b9e7')),
                        leading: const Icon(Icons.smartphone_outlined),
                        subtitle: Text(tr('pages.login.view.text_30ade2c0')),
                        dense: false,
                        onTap: () {
                          finishRoute(context);
                          nav.open(
                            RouteId.webview,
                            parameters: {
                              'url': 'https://passport.bilibili.com/h5-app/passport/login/findPassword',
                              'type': 'url',
                              'pageTitle': tr('login.forgot'),
                            },
                          );
                        },
                      ),
                      ListTile(
                        title: Text(tr('pages.login.view.text_f24bb2ab')),
                        leading: const Icon(Icons.desktop_windows_outlined),
                        subtitle: Text(tr('pages.login.view.text_99bccaee')),
                        dense: false,
                        onTap: () {
                          finishRoute(context);
                          nav.open(
                            RouteId.webview,
                            parameters: {
                              'url': 'https://passport.bilibili.com/pc/passport/findPassword',
                              'type': 'url',
                              'pageTitle': tr('login.forgot'),
                              'uaType': 'pc',
                            },
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
              child: Text(tr('pages.login.view.text_d832a978')),
            ),
            const SizedBox(width: 20),
          ],
        ),
        _loginButton(_loginPageCtr.loginByPassword),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            tr('pages.login.view.text_a2488573', [Constants.appName]),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall!.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget loginBySmS() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(tr('pages.login.view.text_413dc0a1')),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: DecoratedBox(
            decoration: UnderlineTabIndicator(
              borderSide: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                SignalBuilder(
                  builder: (context) {
                    return StaticPopupMenuButton(
                      padding: EdgeInsets.zero,
                      tooltip: tr('pages.login.view.tooltip_f008c235', [
                        _loginPageCtr.country.value.cname,
                        _loginPageCtr.country.value.countryId,
                      ]),
                      onSelected: _loginPageCtr.selectCountry,
                      initialValue: _loginPageCtr.country.value,
                      itemBuilder: (_) => Login.dialPrefix.map((item) {
                        return PopupMenuItem(
                          value: item,
                          child: Row(
                            children: [
                              Text(item.cname),
                              const Spacer(),
                              Text("+${item.countryId}"),
                            ],
                          ),
                        );
                      }).toList(),
                      child: Row(
                        children: [
                          Icon(
                            Icons.phone,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "+${_loginPageCtr.country.value.countryId}",
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: 24,
                  child: VerticalDivider(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _loginPageCtr.telTextController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      labelText: tr('pages.login.view.labeltext_6f52cc94'),
                      suffixIcon: IconButton(
                        onPressed: _loginPageCtr.telTextController.clear,
                        icon: const Icon(Icons.clear),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: DecoratedBox(
            decoration: UnderlineTabIndicator(
              borderSide: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _loginPageCtr.smsCodeTextController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.sms_outlined),
                      border: InputBorder.none,
                      labelText: tr('pages.login.view.labeltext_bb015c60'),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                ),
                SignalBuilder(
                  builder: (_) => TextButton.icon(
                    onPressed:
                        _loginPageCtr.busy ||
                            _loginPageCtr.smsSendCooldown.value > 0
                        ? null
                        : _loginPageCtr.sendSmsCode,
                    icon: const Icon(Icons.send),
                    label: Text(
                      _loginPageCtr.smsSendCooldown.value > 0
                          ? tr('pages.login.view.text_2d5dc52c', [
                              _loginPageCtr.smsSendCooldown.value,
                            ])
                          : tr('pages.login.view.text_3b91d186'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _loginButton(_loginPageCtr.loginBySmsCode),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            tr('pages.login.view.text_83488977', [Constants.appName]),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall!.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: tr('pages.login.view.tooltip_3fd47edc'),
          icon: const Icon(Icons.close_outlined),
          onPressed: _close,
        ),
        title: Row(
          children: [
            Text(tr('pages.login.view.text_1e2df9c3')),
            if (!isPortrait)
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TabBar(
                    isScrollable: true,
                    dividerHeight: 0,
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.password),
                            Text(tr('pages.login.view.text_99cb50c1')),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.sms_outlined),
                            Text(tr('pages.login.view.text_d1ad0611')),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.qr_code),
                            Text(tr('pages.login.view.text_06e7f943')),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.cookie_outlined),
                            Text(tr('pages.login.view.text_79f7dd7d')),
                          ],
                        ),
                      ),
                    ],
                    controller: _loginPageCtr.tabController,
                  ),
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (isPortrait)
            TabBar(
              tabs: [
                Tab(
                  icon: const Icon(Icons.password),
                  text: tr('pages.login.view.text_a621ab60'),
                ),
                Tab(
                  icon: const Icon(Icons.sms_outlined),
                  text: tr('pages.login.view.text_81a4ceb7'),
                ),
                Tab(
                  icon: const Icon(Icons.qr_code),
                  text: tr('pages.login.view.text_0e5a6b3f'),
                ),
                Tab(
                  icon: const Icon(Icons.cookie_outlined),
                  text: tr('pages.login.view.text_45823eaa'),
                ),
              ],
              controller: _loginPageCtr.tabController,
            ),
          Expanded(
            child: NotificationListener<ScrollStartNotification>(
              onNotification: (notification) {
                if (notification.metrics.axis == Axis.horizontal) {
                  FocusScope.of(context).unfocus();
                }
                return false;
              },
              child: ViewInsetsSafeArea(
                child: tabBarView(
                  controller: _loginPageCtr.tabController,
                  children: [
                    tabViewOuter(loginByPassword()),
                    tabViewOuter(loginBySmS()),
                    tabViewOuter(loginByQRCode()),
                    tabViewOuter(loginByCookie()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget tabViewOuter(Widget child) {
    return SingleChildScrollView(
      padding: padding,
      child: child.constraintWidth(),
    );
  }
}

class LoginQrDisplay extends StatelessWidget {
  const LoginQrDisplay({
    super.key,
    required this.state,
    required this.boundaryKey,
    required this.onReload,
  });
  final LoadingState<({String authCode, String url})> state;
  final GlobalKey boundaryKey;
  final VoidCallback onReload;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 200,
    child: KeyedSubtree(
      key: ValueKey((state.runtimeType, state.dataOrNull?.url)),
      child: EntryFade(
        duration: AppMotion.title,
        child: RepaintBoundary(
          key: boundaryKey,
          child: switch (state) {
            Loading() => const SizedBox(
              height: 200,
              width: 200,
              child: m3eLoading,
            ),
            Success(:final response) => Container(
              width: 200,
              height: 200,
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: PrettyQrView.data(
                data: response.url,
                decoration: const PrettyQrDecoration(
                  shape: PrettyQrSquaresSymbol(color: Colors.black87),
                ),
              ),
            ),
            Failure(:final errMsg) => SingleChildScrollView(
              child: HttpError(
                isSliver: false,
                errMsg: errMsg,
                onReload: onReload,
              ),
            ),
          },
        ),
      ),
    ),
  );
}
