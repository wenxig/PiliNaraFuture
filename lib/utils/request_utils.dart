import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/http/validate.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models/login/model.dart';
import 'package:pilinarafuture/pages/dynamics_tab/controller.dart';
import 'package:pilinarafuture/pages/login/geetest/geetest_webview_dialog.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

abstract final class RequestUtils {
  // 1：小视频（已弃用）
  // 2：相簿
  // 3：纯文字
  // 4：直播（此类型不常用，见分享其他内容消息）
  // 5：视频
  // 6：专栏
  // 7：番剧（id 为 season_id）
  // 8：音乐
  // 9：国产动画（id 为 AV 号）
  // 10：图片
  // 11：动态
  // 16：番剧（id 为 epid）
  // 17：番剧
  static Future<bool> setVideoLike(String bvid, bool liked) async {
    final result = await VideoHttp.likeVideo(bvid: bvid, type: liked);
    if (result case Success(:final response)) {
      SmartDialog.showToast(
        liked
            ? response
            : tr('pages.video.introduction.ugc.controller.showtoast_341f41d6'),
      );
      return true;
    }
    result.toast();
    return false;
  }

  static Future<void> insertCreatedDyn(dynamic id) async {
    if (id != null) {
      try {
        await Future.pause(const Duration(milliseconds: 450));
        final res = await DynamicsHttp.dynamicDetail(id: id);
        if (res case final Success<DynamicItemModel> e) {
          final ctr = Get.find<DynamicsTabController>(tag: 'all');
          if (ctr.loadingState.value case Success(:final response?)) {
            response.insert(0, e.response);
            ctr.loadingState.notifyMutation();
            return;
          }
          ctr.loadingState.value = Success([e.response]);
        }
      } catch (e) {
        if (kDebugMode) debugPrint('create dyn $e');
      }
    }
  }

  static Future<void> checkCreatedDyn({
    dynamic id,
    String? dynText,
    bool isManual = false,
  }) async {
    if (isManual || Pref.enableCreateDynAntifraud) {
      try {
        if (id != null) {
          if (!isManual) {
            await Future.pause(const Duration(seconds: 5));
          }
          final res = await DynamicsHttp.dynamicDetail(
            id: id,
            clearCookie: true,
          );
          final isSuccess = res.isSuccess;
          if (isSuccess) {
            SmartDialog.showToast(tr('utils.request_utils.showtoast_64555a15'));
            return;
          }
          showDialog(
            context: Get.context!,
            barrierDismissible: isManual,
            builder: (context) {
              final colorScheme = ColorScheme.of(context);
              final color = isSuccess ? colorScheme.primary : colorScheme.error;
              final actions = [
                if (!isSuccess)
                  TextButton(
                    onPressed: () {
                      finishRoute(context);
                      Utils.copyText('https://www.bilibili.com/opus/$id');
                      nav.open(
                        RouteId.webview,
                        parameters: {
                          'url':
                              'https://www.bilibili.com/h5/comment/appeal?${webThemeQuery(colorScheme.isDark)}',
                        },
                      );
                    },
                    child: Text(tr('utils.request_utils.text_559724a3')),
                  ),
                if (!isManual)
                  TextButton(
                    onPressed: () => finishRoute(context),
                    child: Text(
                      tr('utils.request_utils.text_3fd47edc'),
                      style: TextStyle(color: colorScheme.outline),
                    ),
                  ),
              ];
              return AlertDialog(
                title: Text.rich(
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: .middle,
                        child: isSuccess
                            ? Icon(
                                size: 22,
                                color: color,
                                Icons.check_circle_outline_rounded,
                              )
                            : Icon(
                                size: 22,
                                color: color,
                                Icons.highlight_off_outlined,
                              ),
                      ),
                      TextSpan(
                        text: tr('utils.request_utils.text_bf52b197'),
                        style: TextStyle(color: color),
                      ),
                    ],
                  ),
                ),
                content: SelectionText(
                  '${isSuccess ? tr('utils.request_utils.selectiontext_8bd74ec6') : tr('utils.request_utils.selectiontext_de01261b')}${dynText != null ? tr('utils.request_utils.selectiontext_2f06924e', [dynText]) : ''}',
                ),
                actions: actions.isEmpty ? null : actions,
              );
            },
          );
        }
      } catch (e) {
        if (kDebugMode) debugPrint('check dyn error: $e');
      }
    }
  }

  // 动态点赞
  static Future<void> onLikeDynamic(
    DynamicItemModel item,
    bool uiStatus,
    VoidCallback onSuccess,
  ) async {
    feedBack();

    final like = item.modules.moduleStat?.like;
    final status = like?.status ?? false;

    if (status ^ uiStatus) {
      SmartDialog.showToast(
        status
            ? tr('utils.request_utils.showtoast_1b3f994b')
            : tr('utils.request_utils.showtoast_341f41d6'),
      );
      onSuccess();
      return;
    }

    final res = await DynamicsHttp.thumbDynamic(
      dynamicId: item.idStr!,
      up: status ? 2 : 1, // 1 已点赞 2 不喜欢 0 未操作
    );
    if (res.isSuccess) {
      SmartDialog.showToast(
        status
            ? tr('utils.request_utils.showtoast_341f41d6')
            : tr('utils.request_utils.showtoast_1b3f994b'),
      );
      like
        ?..count = (like.count ?? 0) + (status ? -1 : 1)
        ..status = !status;
      onSuccess();
    } else {
      res.toast();
    }
  }

  static Future<void> validate(
    BuildContext context,
    String vVoucher,
    ValueChanged<String> onSuccess,
  ) async {
    final res = await ValidateHttp.gaiaVgateRegister(vVoucher);
    if (!res.isSuccess) {
      res.toast();
      return;
    }

    final resData = res.data;
    if (resData == null) {
      SmartDialog.showToast("null data");
      return;
    }

    CaptchaDataModel captchaData = CaptchaDataModel();

    final geetest = resData['geetest'];
    String? gt = geetest?['gt'];
    String? challenge = geetest?['challenge'];
    captchaData.token = resData['token'];

    bool isGeeArgumentValid() {
      return gt?.isNotEmpty == true &&
          challenge?.isNotEmpty == true &&
          captchaData.token?.isNotEmpty == true;
    }

    if (!isGeeArgumentValid()) {
      SmartDialog.showToast(tr('utils.request_utils.showtoast_5f02d6ee'));
      return;
    }

    Future<void> gaiaVgateValidate() async {
      final res = await ValidateHttp.gaiaVgateValidate(
        challenge: captchaData.geetest?.challenge,
        seccode: captchaData.seccode,
        token: captchaData.token,
        validate: captchaData.validate,
      );
      if (res case Success(:final response?)) {
        if (response['is_valid'] == 1) {
          final griskId = response['grisk_id'];
          if (griskId is String) {
            onSuccess(griskId);
          }
        } else {
          SmartDialog.showToast('invalid');
        }
      } else {
        res.toast();
      }
    }

    if (!context.mounted) return;
    final json = await GeetestWebviewDialog.geetest(context, gt!, challenge!);
    if (context.mounted && json != null) {
      captchaData
        ..validate = json['geetest_validate']
        ..seccode = json['geetest_seccode']
        ..geetest = GeetestData(challenge: json['geetest_challenge'], gt: gt);
      await gaiaVgateValidate();
    }
  }

  static Future<void> showUserRealName(BuildContext context, String mid) async {
    final res = await UserHttp.getUserRealName(mid);
    if (!context.mounted) return;
    if (res case Success(:final response)) {
      final show = !response.name.isNullOrEmpty;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: SelectionText(
            show ? response.name! : response.rejectPage?.title ?? '',
          ),
          content: show ? null : Text(response.rejectPage?.text ?? ''),
          actions: [
            TextButton(
              onPressed: () => finishRoute(context),
              child: Text(tr('utils.request_utils.text_3fd47edc')),
            ),
          ],
        ),
      );
    } else {
      res.toast();
    }
  }
}
