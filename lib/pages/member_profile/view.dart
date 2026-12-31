import 'dart:async';
import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/endpoint.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/models_new/account_myinfo/data.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/app_sign.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  LoadingState<AccountMyInfoData> _loadingState =
      LoadingState<AccountMyInfoData>.loading();
  late final TextEditingController _textController;
  late final _imagePicker = ImagePicker();
  AccountService accountService = Get.find<AccountService>();
  late ThemeData theme;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _getInfo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.member_profile.view.text_adcaa05b')),
      ),
      body: _buildBody(),
    );
  }

  Future<void> _getInfo() async {
    Map<String, String> data = {
      'build': '2001100',
      'c_locale': 'zh_CN',
      'channel': 'master',
      'mobi_app': 'android_hd',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statistics,
    };
    biliHttp
        .get(
          '${HttpString.appBaseUrl}/x/v2/account/myinfo',
          queryParameters: data,
        )
        .then((res) {
          if (mounted) {
            setState(() {
              if (res.data['code'] == 0) {
                AccountMyInfoData data = AccountMyInfoData.fromJson(
                  res.data['data'],
                );
                _loadingState = Success(data);
                accountService.face.value = data.face!;
                try {
                  UserInfoData userInfo = Pref.userInfoCache!
                    ..uname = data.name
                    ..face = data.face;
                  localBoxes.userInfo.put('userInfoCache', userInfo);
                } catch (_) {}
                try {
                  Get.find<MineController>().userInfo
                    ..value.uname = data.name
                    ..value.face = data.face
                    ..notifyMutation();
                } catch (_) {}
              } else {
                _loadingState = Failure(res.data['message']);
              }
            });
          }
        });
  }

  Widget _buildBody() {
    late final divider = Divider(
      height: 1,
      color: theme.dividerColor.withValues(alpha: 0.1),
    );

    late final divider1 = Divider(
      thickness: 16,
      color: theme.dividerColor.withValues(alpha: 0.1),
    );

    return switch (_loadingState) {
      Loading() => m3eLoading,
      Success(:final response) => ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(context).bottom + 25,
        ),
        children: [
          divider1,
          _item(
            title: tr('pages.member_profile.view.title_3ea2d23c'),
            widget: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: PendantAvatar(
                response.face,
                size: 55,
                mid: response.mid,
              ),
            ),
            onTap: () => EasyThrottle.throttle(
              'imagePicker',
              const Duration(milliseconds: 500),
              _pickImg,
            ),
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_7a1e2b96'),
            text: response.name,
            onTap: () {
              if (response.coins! < 6) {
                SmartDialog.showToast(
                  tr('pages.member_profile.view.showtoast_54e5e114'),
                );
              } else {
                _editDialog(
                  type: ProfileType.uname,
                  title: tr('pages.member_profile.view.title_7a1e2b96'),
                  text: response.name!,
                );
              }
            },
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_a752a7d8'),
            text: _sex(response.sex!),
            onTap: () => showDialog(
              context: context,
              builder: (context_) => _sexDialog(response.sex!),
            ),
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_e05ac109'),
            text: response.birthday,
            onTap: () =>
                showDatePicker(
                  context: context,
                  initialDate: DateTime.parse(response.birthday!),
                  firstDate: DateTime(0001, 1, 1),
                  lastDate: DateTime.now(),
                ).then((res) {
                  if (res != null) {
                    _update(
                      type: ProfileType.birthday,
                      datum: DateFormatUtils.longFormat.format(res),
                    );
                  }
                }),
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_cfc6a3ef'),
            text: response.sign,
            onTap: () => _editDialog(
              type: ProfileType.sign,
              title: tr('pages.member_profile.view.title_cfc6a3ef'),
              text: response.sign ?? '',
            ),
          ),
          divider1,
          _item(
            title: tr('pages.member_profile.view.title_0c932d09'),
            onTap: () => PageUtils.inAppWebview(
              'https://www.bilibili.com/h5/mall/pendant/home',
            ),
          ),
          divider1,
          _item(
            title: 'UID',
            needIcon: false,
            text: response.mid.toString(),
            onTap: () => Utils.copyText(response.mid.toString()),
          ),
          divider1,
          _item(
            title: tr('pages.member_profile.view.title_18acba72'),
            onTap: () => PageUtils.inAppWebview(
              'https://account.bilibili.com/official/mobile/home',
            ),
          ),
          divider1,
        ],
      ),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _getInfo,
      ),
    };
  }

  Widget _sexDialog(int current) {
    return SimpleDialog(
      clipBehavior: Clip.hardEdge,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        _sexDialogItem(
          1,
          current,
          tr('pages.member_profile.view.sexdialogitem_4e79758a'),
        ),
        _sexDialogItem(
          0,
          current,
          tr('pages.member_profile.view.sexdialogitem_d97ca182'),
        ),
        _sexDialogItem(
          2,
          current,
          tr('pages.member_profile.view.sexdialogitem_0ab4610b'),
        ),
      ],
    );
  }

  Widget _sexDialogItem(int sex, int current, String text) {
    return ListTile(
      dense: true,
      enabled: current != sex,
      title: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Text(text, style: const TextStyle(fontSize: 14)),
      ),
      trailing: current == sex ? const Icon(size: 22, Icons.check) : null,
      onTap: () {
        Get.back();
        _update(type: ProfileType.sex, datum: sex);
      },
    );
  }

  void _editDialog({
    required ProfileType type,
    required String title,
    required String text,
  }) {
    _textController.text = text;
    final lines = type == ProfileType.uname ? 1 : 4;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: Text(tr('pages.member_profile.view.text_d609b484', [title])),
          content: TextField(
            controller: _textController,
            minLines: lines,
            maxLines: lines,
            autofocus: true,
            style: const TextStyle(fontSize: 14),
            textInputAction: type == ProfileType.sign
                ? TextInputAction.newline
                : null,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                type == ProfileType.uname ? 16 : 70,
              ),
            ],
            decoration: InputDecoration(
              hintText: text,
              hintStyle: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: Get.back,
              child: Text(
                tr('pages.member_profile.view.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                if (_textController.text == text) {
                  SmartDialog.showToast(
                    tr('pages.member_profile.view.showtoast_329e3605', [title]),
                  );
                } else {
                  _update(type: type);
                }
              },
              child: Text(tr('pages.member_profile.view.text_fac2a67a')),
            ),
          ],
        );
      },
    ).whenComplete(_textController.clear);
  }

  Future<void> _update({required ProfileType type, dynamic datum}) async {
    final accessKey = activeAccounts.main.accessKey;
    if (accessKey == null || accessKey.isEmpty) {
      SmartDialog.showToast(tr('pages.member_profile.view.showtoast_4b746560'));
      return;
    }
    final data = <String, String>{
      'access_key': accessKey,
      'build': '2001100',
      'c_locale': 'zh_CN',
      'channel': 'master',
      'mobi_app': 'android_hd',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statistics,
      if (type == ProfileType.uname)
        'uname': _textController.text
      else if (type == ProfileType.sign)
        'user_sign': _textController.text
      else if (type == ProfileType.birthday)
        'birthday': datum
      else if (type == ProfileType.sex)
        'sex': datum.toString(),
    };
    AppSign.appSign(data);
    biliHttp
        .post(
          type.updatePath,
          data: data,
          options: Options(contentType: Headers.formUrlEncodedContentType),
        )
        .then((res) {
          if (res.data['code'] == 0) {
            AccountMyInfoData data = _loadingState.data;
            if (type == ProfileType.uname) {
              data
                ..name = _textController.text
                ..coins = data.coins! - 6;
              try {
                UserInfoData userInfo = Pref.userInfoCache!
                  ..uname = _textController.text;
                localBoxes.userInfo.put('userInfoCache', userInfo);
              } catch (_) {}
              try {
                Get.find<MineController>().userInfo
                  ..value.uname = _textController.text
                  ..notifyMutation();
              } catch (_) {}
            } else if (type == ProfileType.sign) {
              data.sign = _textController.text;
            } else if (type == ProfileType.birthday) {
              data.birthday = datum;
            } else if (type == ProfileType.sex) {
              data.sex = datum;
            }
            SmartDialog.showToast(
              tr('pages.member_profile.view.showtoast_3602152b'),
            );
            if (mounted) {
              setState(() {});
            }
            if (type == ProfileType.uname || type == ProfileType.sign) {
              Get.back();
            }
          } else {
            SmartDialog.showToast(res.data['message']);
          }
        });
  }

  String _sex(int sex) {
    return switch (sex) {
      0 => tr('pages.member_profile.view.sex_d97ca182'),
      1 => tr('pages.member_profile.view.sex_4e79758a'),
      2 => tr('pages.member_profile.view.sex_0ab4610b'),
      _ => tr('pages.member_profile.view.sex_4d8c1c5b'),
    };
  }

  Widget _item({
    required String title,
    Widget? widget,
    String? text,
    GestureTapCallback? onTap,
    bool needIcon = true,
  }) {
    return ListTile(
      onTap: onTap,
      dense: title != '头像',
      leading: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (text != null)
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                  color: theme.colorScheme.outline,
                ),
              ),
            )
          else
            ?widget,
          if (needIcon)
            Icon(Icons.keyboard_arrow_right, color: theme.colorScheme.outline)
          else
            const SizedBox(width: 24),
        ],
      ),
    );
  }

  Future<void> _pickImg() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
        requestFullMetadata: false,
      );
      if (pickedFile != null && mounted) {
        String? imagePath = pickedFile.path;
        String? mimeType = (pickedFile.mimeType ?? lookupMimeType(imagePath))
            ?.split('/')
            .elementAtOrNull(1);
        if (mimeType == 'gif') {
          SmartDialog.showToast(
            tr('pages.member_profile.view.showtoast_5ae32087'),
          );
          return;
        }
        if (PlatformUtils.isMobile) {
          final croppedFile = await ImageCropper.platform.cropImage(
            sourcePath: imagePath,
            uiSettings: [
              AndroidUiSettings(
                toolbarTitle: tr(
                  'pages.member_profile.view.toolbartitle_18450630',
                ),
                toolbarColor: theme.colorScheme.secondaryContainer,
                toolbarWidgetColor: theme.colorScheme.onSecondaryContainer,
                statusBarLight: theme.isLight,
                aspectRatioPresets: const [CropAspectRatioPresetCustom()],
                lockAspectRatio: true,
                hideBottomControls: true,
                cropStyle: CropStyle.circle,
                initAspectRatio: const CropAspectRatioPresetCustom(),
              ),
              IOSUiSettings(
                title: tr('pages.member_profile.view.title_18450630'),
                aspectRatioPresets: const [CropAspectRatioPresetCustom()],
                cropStyle: CropStyle.circle,
                aspectRatioLockEnabled: true,
                resetAspectRatioEnabled: false,
                aspectRatioPickerButtonHidden: true,
              ),
            ],
          );
          File(imagePath).tryDel();
          imagePath = croppedFile?.path;
        }
        if (imagePath != null) {
          biliHttp
              .post(
                Api.updateFace,
                queryParameters: {'csrf': activeAccounts.main.csrf},
                data: FormData.fromMap({
                  'dopost': 'save',
                  'DisplayRank': 10000,
                  'face': await MultipartFile.fromFile(imagePath),
                }),
              )
              .then((res) {
                if (res.data['code'] == 0) {
                  SmartDialog.showToast(
                    tr('pages.member_profile.view.showtoast_3602152b'),
                  );
                  Timer(const Duration(milliseconds: 500), () {
                    if (mounted) {
                      _getInfo();
                    }
                  });
                } else {
                  SmartDialog.showToast(res.data['message']);
                }
                if (PlatformUtils.isMobile && imagePath != null) {
                  File(imagePath).tryDel();
                }
              });
        }
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }
}

class CropAspectRatioPresetCustom implements CropAspectRatioPresetData {
  const CropAspectRatioPresetCustom();

  @override
  (int, int) get data => const (1, 1);

  @override
  String get name => '1x1 (customized)';
}
