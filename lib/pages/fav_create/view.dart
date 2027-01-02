import 'dart:io' show File;

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/data/folders.dart';
import 'package:pilinarafuture/features/favorites/presentation/folder_editor.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';

enum _CoverAction { replace, remove }

class CreateFavPage extends StatefulWidget {
  const CreateFavPage({super.key, this.mediaId});

  final String? mediaId;

  @override
  State<CreateFavPage> createState() => _CreateFavPageState();
}

class _CreateFavPageState extends State<CreateFavPage> with ModelOwner {
  late final _editor = own(FolderEditor(widget.mediaId));
  late final _imagePicker = ImagePicker();
  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) => SimpleScaffold(
    appBar: AppBar(
      title: Text(
        widget.mediaId != null
            ? tr('pages.fav_create.view.text_05183656')
            : tr('pages.fav_create.view.text_cde2cd07'),
      ),
      actions: [
        SignalBuilder(
          builder: (_) => TextButton(
            onPressed: _editor.editable ? _submit : null,
            child: Text(tr('pages.fav_create.view.text_c0b3fbff')),
          ),
        ),
        const SizedBox(width: 16),
      ],
    ),
    body: SignalBuilder(
      builder: (_) => switch (_editor.state.value) {
        Loading() => m3eLoading,
        Failure error => scrollErrorWidget(
          errMsg: error.toString(),
          onReload: _editor.load,
        ),
        Success() => _buildBody(),
      },
    ),
  );

  Future<void> _submit() async {
    if (_editor.title.text.isEmpty) {
      SmartDialog.showToast(tr('pages.fav_create.view.showtoast_e8365416'));
      return;
    }
    final result = await _editor.submit();
    if (!mounted) return;
    if (result case Success(:final response)) {
      SmartDialog.showToast(
        tr('pages.fav_create.view.showtoast_ca3b64a6', [
          widget.mediaId != null
              ? tr('pages.fav_create.view.argument_05183656')
              : tr('pages.fav_create.view.argument_cde2cd07'),
        ]),
      );
      finishRoute(context, response);
    } else if (result case Failure()) {
      result.toast();
    }
  }

  Future<void> _editCover() async {
    try {
      final failure = await _editor.selectCover(_chooseCover);
      if (mounted) failure?.toast();
    } catch (e) {
      if (mounted) SmartDialog.showToast(e.toString());
    }
  }

  Future<LoadingState<String>?> _chooseCover() async {
    if (_editor.cover.peek().isNotEmpty) {
      final action = await showAppDialog<_CoverAction>(
        context: context,
        builder: (context) => SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const .symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () => finishRoute(context, _CoverAction.replace),
              child: Text(
                tr('pages.fav_create.view.text_033f84f7'),
                style: leadingStyle,
              ),
            ),
            DialogOption(
              onPressed: () => finishRoute(context, _CoverAction.remove),
              child: Text(
                tr('pages.fav_create.view.text_de2e34c3'),
                style: leadingStyle,
              ),
            ),
          ],
        ),
      );
      if (!mounted || action == null) return null;
      if (action == _CoverAction.remove) return const Success('');
    }
    final file = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
      requestFullMetadata: false,
    );
    if (file == null || !mounted) return null;
    if (!PlatformUtils.isMobile) return Folders.upload(file.path);
    final croppedFile = await ImageCropper.platform.cropImage(
      sourcePath: file.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: tr('pages.fav_create.view.toolbartitle_18450630'),
          toolbarColor: theme.colorScheme.secondaryContainer,
          toolbarWidgetColor: theme.colorScheme.onSecondaryContainer,
          statusBarLight: theme.isLight,
          aspectRatioPresets: [CropAspectRatioPreset.ratio16x9],
          lockAspectRatio: true,
          hideBottomControls: true,
          initAspectRatio: CropAspectRatioPreset.ratio16x9,
        ),
        IOSUiSettings(
          title: tr('pages.fav_create.view.title_18450630'),
          // aspectRatioPresets: [CropAspectRatioPreset.ratio16x9],
          // aspectRatioLockEnabled: false,
          // resetAspectRatioEnabled: false,
          // aspectRatioPickerButtonHidden: true,
        ),
      ],
    );

    if (croppedFile == null) return null;
    try {
      if (!mounted) return null;
      return await Folders.upload(croppedFile.path);
    } finally {
      if (croppedFile.path != file.path) await File(croppedFile.path).tryDel();
    }
  }

  static const leadingStyle = TextStyle(fontSize: 14);

  Widget _buildBody() => ViewInsetsSafeArea(
    child: SingleChildScrollView(
      padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom + 25),
      child: Column(
        spacing: 12,
        children: [
          if (!_editor.isDefault)
            SignalBuilder(
              builder: (context) {
                return ListTile(
                  visualDensity: .standard,
                  tileColor: theme.colorScheme.onInverseSurface,
                  onTap: _editor.editable ? _editCover : null,
                  leading: Text(
                    tr('pages.fav_create.view.text_ccbb5ee6'),
                    style: leadingStyle,
                  ),
                  trailing: Row(
                    spacing: 10,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_editor.cover.value.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: NetworkImgLayer(
                            src: _editor.cover.value,
                            height: 55,
                            width: 88,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(6),
                            ),
                          ),
                        ),
                      Icon(
                        Icons.keyboard_arrow_right,
                        color: theme.colorScheme.outline,
                      ),
                    ],
                  ),
                );
              },
            ),
          ListTile(
            tileColor: theme.colorScheme.onInverseSurface,
            title: Row(
              children: [
                SizedBox(
                  width: 55,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '*',
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        TextSpan(
                          text: tr('pages.fav_create.view.text_d44e9b3d'),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TextField(
                    autofocus: true,
                    readOnly: _editor.isDefault,
                    controller: _editor.title,
                    style: TextStyle(
                      fontSize: 14,
                      color: _editor.isDefault
                          ? theme.colorScheme.outline
                          : null,
                    ),
                    inputFormatters: [LengthLimitingTextInputFormatter(20)],
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: tr('pages.fav_create.view.hinttext_d44e9b3d'),
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.outline,
                      ),
                      border: const OutlineInputBorder(
                        borderSide: BorderSide.none,
                        gapPadding: 0,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!_editor.isDefault)
            ListTile(
              tileColor: theme.colorScheme.onInverseSurface,
              title: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 55,
                    child: Text(
                      tr('pages.fav_create.view.text_8131eafd'),
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      minLines: 6,
                      maxLines: 6,
                      controller: _editor.intro,
                      style: const TextStyle(fontSize: 14),
                      inputFormatters: [LengthLimitingTextInputFormatter(200)],
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: tr('pages.fav_create.view.hinttext_bf867240'),
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.outline,
                        ),
                        border: const OutlineInputBorder(
                          borderSide: BorderSide.none,
                          gapPadding: 0,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SignalBuilder(
            builder: (context) {
              final onTap = _editor.editable ? _editor.isPublic.invert : null;

              return ListTile(
                onTap: onTap,
                tileColor: theme.colorScheme.onInverseSurface,
                leading: Text(
                  tr('pages.fav_create.view.text_7a73baf0'),
                  style: leadingStyle,
                ),
                trailing: Transform.scale(
                  alignment: Alignment.centerRight,
                  scale: 0.8,
                  child: Switch(
                    value: _editor.isPublic.value,
                    onChanged: onTap == null ? null : (_) => onTap(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}
