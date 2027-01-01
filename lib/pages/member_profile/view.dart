import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/profile_requests.dart';
import 'package:pilinarafuture/features/accounts/presentation/editor.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/utils.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> with ModelOwner {
  late final _imagePicker = ImagePicker();
  late final ProfileRequests _requests;
  late final ProfileEditor _editor;
  ThemeData get theme => Theme.of(context);

  @override
  void initState() {
    super.initState();
    _requests = ProfileRequests(activeAccounts.main);
    _editor = own(
      ProfileEditor(
        profile: mainProfile,
        accounts: activeAccounts,
        read: _requests.load,
        save: _requests.update,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.member_profile.view.text_adcaa05b')),
      ),
      body: SignalBuilder(builder: (_) => _buildBody()),
    );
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

    return switch (_editor.state.value) {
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
            onTap: () => _submit(_editor.avatar(_pickImg)),
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_7a1e2b96'),
            text: response.name,
            onTap: () {
              if (!response.canRename) {
                SmartDialog.showToast(
                  tr('pages.member_profile.view.showtoast_54e5e114'),
                );
              } else {
                _editDialog(
                  type: ProfileType.uname,
                  title: tr('pages.member_profile.view.title_7a1e2b96'),
                  text: response.name ?? '',
                );
              }
            },
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_a752a7d8'),
            text: _sex(response.sex),
            onTap: () => _chooseSex(response.sex),
          ),
          divider,
          _item(
            title: tr('pages.member_profile.view.title_e05ac109'),
            text: response.birthday,
            onTap: () => _chooseBirthday(response.birthday),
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
            onTap: () => nav.links.web(
              'https://www.bilibili.com/h5/mall/pendant/home',
            ),
          ),
          divider1,
          _item(
            title: 'UID',
            needIcon: false,
            text: response.mid?.toString(),
            onTap: response.mid == null
                ? null
                : () => Utils.copyText(response.mid.toString()),
          ),
          divider1,
          _item(
            title: tr('pages.member_profile.view.title_18acba72'),
            onTap: () => nav.links.web(
              'https://account.bilibili.com/official/mobile/home',
            ),
          ),
          divider1,
        ],
      ),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _editor.load,
      ),
    };
  }

  Future<void> _chooseBirthday(String? current) async {
    final date = DateTime.tryParse(current ?? '');
    final first = DateTime(1);
    final last = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: date != null && !date.isBefore(first) && !date.isAfter(last)
          ? date
          : last,
      firstDate: first,
      lastDate: last,
    );
    if (selected != null && mounted) {
      await _submit(
        _editor.edit(.birthday, DateFormatUtils.longFormat.format(selected)),
      );
    }
  }

  Future<void> _chooseSex(int? current) async {
    final selected = await showAppDialog<int>(
      context: context,
      builder: (dialog) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final sex in const [1, 0, 2])
            ListTile(
              dense: true,
              enabled: current != sex,
              title: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Text(_sex(sex), style: const TextStyle(fontSize: 14)),
              ),
              trailing: current == sex
                  ? const Icon(size: 22, Icons.check)
                  : null,
              onTap: () => finishRoute(dialog, sex),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _submit(_editor.edit(.sex, selected.toString()));
    }
  }

  void _editDialog({
    required ProfileType type,
    required String title,
    required String text,
  }) {
    var draft = text;
    final lines = type == ProfileType.uname ? 1 : 4;
    showAppDialog<void>(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: Text(tr('pages.member_profile.view.text_d609b484', [title])),
          content: TextFormField(
            initialValue: text,
            onChanged: (value) => draft = value,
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
              onPressed: () => dismissRoute(context),
              child: Text(
                tr('pages.member_profile.view.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            SignalBuilder(
              builder: (_) => TextButton(
                onPressed: _editor.busy.value
                    ? null
                    : () async {
                        if (draft == text) {
                          SmartDialog.showToast(
                            tr('pages.member_profile.view.showtoast_329e3605', [
                              title,
                            ]),
                          );
                        } else if (await _submit(_editor.edit(type, draft)) &&
                            context.mounted) {
                          dismissRoute(context);
                        }
                      },
                child: Text(tr('pages.member_profile.view.text_fac2a67a')),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _submit(Future<LoadingState<void>> pending) async {
    final result = await pending;
    if (!mounted) return false;
    if (!result.isSuccess) {
      result.toast();
      return false;
    }
    SmartDialog.showToast(tr('pages.member_profile.view.showtoast_3602152b'));
    return true;
  }

  String _sex(int? sex) {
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
      onTap: _editor.busy.value ? null : onTap,
      dense: widget == null,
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

  Future<LoadingState<void>?> _pickImg(bool Function() active) async {
    File? temporary;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
        requestFullMetadata: false,
      );
      if (pickedFile != null && active()) {
        var imagePath = pickedFile.path;
        String? mimeType =
            (pickedFile.mimeType ?? lookupMimeType(pickedFile.name))
                ?.split('/')
                .elementAtOrNull(1);
        if (mimeType?.toLowerCase() == 'gif') {
          SmartDialog.showToast(
            tr('pages.member_profile.view.showtoast_5ae32087'),
          );
          return null;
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
          if (croppedFile == null) return null;
          imagePath = croppedFile.path;
          if (imagePath != pickedFile.path) temporary = File(imagePath);
        }
        if (!active()) return null;
        final image = kIsWeb
            ? MultipartFile.fromBytes(
                await pickedFile.readAsBytes(),
                filename: pickedFile.name,
              )
            : await MultipartFile.fromFile(imagePath);
        if (!active()) return null;
        return await _requests.upload(image);
      }
      return null;
    } catch (_) {
      return Failure(tr('settings.error'));
    } finally {
      await temporary?.tryDel();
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
