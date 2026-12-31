import 'dart:io' show File, HttpException;

import 'package:dio/dio.dart' show CancelToken;
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/button/toolbar_icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart'
    hide CacheManager;
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/common/publish_panel_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart'
    show PicModel, FilePicModel, OpusPicModel;
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/models_new/emote/emote.dart' as e;
import 'package:pilinarafuture/models_new/live/live_emote/emoticon.dart';
import 'package:pilinarafuture/pages/common/publish/common_publish_page.dart';
import 'package:pilinarafuture/pages/dynamics_mention/view.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

abstract class CommonRichTextPubPage
    extends CommonPublishPage<List<RichTextItem>> {
  const CommonRichTextPubPage({
    super.key,
    this.items,
    this.pics,
    super.onSave,
    super.autofocus,
    super.panelType,
    super.imageLengthLimit,
  });

  final List<RichTextItem>? items;
  final List<PicModel>? pics;
}

abstract class CommonRichTextPubPageState<T extends CommonRichTextPubPage>
    extends CommonPublishPageState<T> {
  final key = GlobalKey<RichTextFieldState>();
  late final imagePicker = ImagePicker();
  late final ListSignal<PicModel> imageList;
  int get limit => widget.imageLengthLimit;

  @override
  late final RichTextEditingController editController;

  @override
  void initPubState() {
    editController = RichTextEditingController(
      items: widget.items,
      onMention: onMention,
    );
    if (editController.rawText.trim().isNotEmpty) {
      enablePublish.value = true;
    }
    imageList = ListSignal<PicModel>(widget.pics ?? <PicModel>[]);
  }

  @override
  void dispose() {
    if (PlatformUtils.isMobile) {
      for (final img in imageList) {
        if (img is FilePicModel) {
          File(img.path).tryDel();
        }
      }
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    editController.richStyle = null;
    super.didChangeDependencies();
  }

  Widget buildImage(int index, double height) {
    final color = Theme.of(context).colorScheme.secondaryContainer
        .withValues(alpha: 0.5);

    void onClear() {
      final image = imageList.removeAt(index);
      if (PlatformUtils.isMobile) {
        if (image is FilePicModel) {
          File(image.path).tryDel();
        }
      }
      if (imageList.isEmpty && editController.rawText.trim().isEmpty) {
        enablePublish.value = false;
      }
    }

    final image = imageList[index];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => showGallery(
            imgList: imageList
                .map(
                  (img) => switch (img) {
                    FilePicModel e => SourceModel(
                      url: e.path,
                      sourceType: .fileImage,
                    ),
                    OpusPicModel e => SourceModel(
                      url: e.url!,
                      sourceType: .networkImage,
                    ),
                  },
                )
                .toList(),
            initialPage: index,
          ),
          onLongPress: () {
            Feedback.forLongPress(context);
            onClear();
          },
          onSecondaryTap: PlatformUtils.isMobile ? null : onClear,
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(4)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 42),
              child: switch (image) {
                FilePicModel e => Image.file(
                  File(e.path),
                  height: height,
                  filterQuality: .low,
                  cacheHeight: height.cacheSize(context),
                ),
                OpusPicModel e => CachedNetworkImage(
                  imageUrl: thumbnailUrl(e.url!),
                  height: height,
                  filterQuality: .low,
                  memCacheHeight: height.cacheSize(context),
                  fadeInDuration: .zero,
                  fadeOutDuration: .zero,
                  placeholder: (_, _) => const SizedBox(width: 42),
                ),
              },
            ),
          ),
        ),
        if (kDebugMode || PlatformUtils.isMobile)
          Positioned(
            top: 34,
            right: 5,
            child: iconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => onCropImage(index, image),
              size: 24,
              iconSize: 14,
              bgColor: color,
            ),
          ),
        Positioned(
          top: 5,
          right: 5,
          child: iconButton(
            icon: const Icon(Icons.clear),
            onPressed: onClear,
            size: 24,
            iconSize: 14,
            bgColor: color,
          ),
        ),
      ],
    );
  }

  Future<void> onCropImage(int index, PicModel image) async {
    String? path;
    switch (image) {
      case FilePicModel e:
        path = e.path;
      case OpusPicModel e:
        SmartDialog.showLoading();
        path = (await CacheManager.manager.getSingleFile(e.url.http2https))
            .path;
        await SmartDialog.dismiss();
    }
    if (!mounted || path.isEmpty) return;
    late final colorScheme = ColorScheme.of(context);
    final croppedFile = await ImageCropper.platform.cropImage(
      sourcePath: path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: tr(
            'pages.common.publish.common_rich_text_pub_page.toolbartitle_18450630',
          ),
          toolbarColor: colorScheme.secondaryContainer,
          toolbarWidgetColor: colorScheme.onSecondaryContainer,
          statusBarLight: colorScheme.isLight,
        ),
        IOSUiSettings(
          title: tr(
            'pages.common.publish.common_rich_text_pub_page.title_18450630',
          ),
        ),
      ],
    );
    if (croppedFile != null) {
      if (image is FilePicModel) {
        File(image.path).tryDel();
      }
      imageList[index] = FilePicModel(path: croppedFile.path);
    }
  }

  void onPickImageThrottle([VoidCallback? callback]) {
    EasyThrottle.throttle(
      'imagePicker',
      const Duration(milliseconds: 500),
      () => _onPickImage(callback),
    );
  }

  Future<void> _onPickImage([VoidCallback? callback]) async {
    try {
      final pickedFiles = await imagePicker.pickMultiImage(
        limit: limit,
        imageQuality: 100,
        requestFullMetadata: false,
      );
      if (pickedFiles.isNotEmpty) {
        for (int i = 0; i < pickedFiles.length; i++) {
          if (imageList.length == limit) {
            SmartDialog.showToast(
              tr(
                'pages.common.publish.common_rich_text_pub_page.showtoast_75fb5435',
                [limit],
              ),
            );
            break;
          } else {
            imageList.add(FilePicModel(path: pickedFiles[i].path));
          }
        }
        callback?.call();
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  void onChooseEmote(dynamic emote, double? width, double? height) {
    if (emote is e.Emote) {
      final isTextEmote = width == null;
      onInsertText(
        isTextEmote ? emote.text! : Style.placeHolder,
        .emoji,
        rawText: emote.text!,
        emote: isTextEmote
            ? null
            : Emote(url: emote.url!, width: width, height: height),
      );
    } else if (emote is Emoticon) {
      onInsertText(
        Style.placeHolder,
        .emoji,
        rawText: emote.emoji!,
        emote: Emote(url: emote.url!, width: width!, height: height),
      );
    }
  }

  List<Map<String, dynamic>>? getRichContent() {
    if (editController.items.isEmpty) return null;
    final list = <Map<String, dynamic>>[];
    for (final e in editController.items) {
      switch (e.type) {
        case .text || .composing || .common || .latex:
          list.add({"raw_text": e.text, "type": 1, "biz_id": ""});
        case .at:
          list
            ..add({"raw_text": '@${e.rawText}', "type": 2, "biz_id": e.id})
            ..add({"raw_text": ' ', "type": 1, "biz_id": ""});
        case .emoji:
          list.add({"raw_text": e.rawText, "type": 9, "biz_id": ""});
        case .vote:
          list
            ..add({"raw_text": e.rawText, "type": 4, "biz_id": e.id})
            ..add({"raw_text": ' ', "type": 1, "biz_id": ""});
      }
    }
    return list;
  }

  late double _mentionOffset = 0;
  MentionItem? get topMentionItem => null;
  Future<void>? onMention([bool fromClick = false]) async {
    final res = await DynMentionPanel.onDynMention(
      context,
      offset: _mentionOffset,
      onCachePos: (offset) => _mentionOffset = offset,
      top: topMentionItem,
    );
    if (res != null) {
      if (res is MentionItem) {
        _onInsertUser(res, fromClick);
      } else if (res is Set<MentionItem>) {
        for (final e in res) {
          _onInsertUser(e, fromClick);
          fromClick = true;
        }
      }
    }
  }

  void _onInsertUser(MentionItem e, bool fromClick) {
    onInsertText(
      '@${e.name} ',
      .at,
      rawText: e.name,
      id: e.uid,
      fromClick: fromClick,
    );
  }

  void onInsertText(
    String text,
    RichTextType type, {
    String? rawText,
    Emote? emote,
    String? id,
    bool? fromClick,
  }) {
    if (text.isEmpty) {
      return;
    }

    enablePublish.value = true;

    final oldValue = editController.value;
    final selection = oldValue.selection;

    if (selection.isValid) {
      TextEditingDelta delta;

      if (selection.isCollapsed) {
        if (type == .at && fromClick == false) {
          delta = RichTextEditingDeltaReplacement(
            oldText: oldValue.text,
            replacementText: text,
            replacedRange: TextRange(
              start: selection.start - 1,
              end: selection.end,
            ),
            selection: TextSelection.collapsed(
              offset: selection.start - 1 + text.length,
            ),
            composing: TextRange.empty,
            rawText: rawText,
            type: type,
            emote: emote,
            id: id,
          );
        } else {
          delta = RichTextEditingDeltaInsertion(
            oldText: oldValue.text,
            textInserted: text,
            insertionOffset: selection.start,
            selection: TextSelection.collapsed(
              offset: selection.start + text.length,
            ),
            composing: TextRange.empty,
            rawText: rawText,
            type: type,
            emote: emote,
            id: id,
          );
        }
      } else {
        delta = RichTextEditingDeltaReplacement(
          oldText: oldValue.text,
          replacementText: text,
          replacedRange: selection,
          selection: TextSelection.collapsed(
            offset: selection.start + text.length,
          ),
          composing: TextRange.empty,
          rawText: rawText,
          type: type,
          emote: emote,
          id: id,
        );
      }

      final newValue = delta.apply(oldValue);

      if (oldValue == newValue) {
        return;
      }

      editController
        ..syncRichText(delta)
        ..value = newValue;
    } else {
      editController.items
        ..clear()
        ..add(
          RichTextItem(
            type: type,
            text: text,
            rawText: rawText,
            range: TextRange(start: 0, end: text.length),
            emote: emote,
            id: id,
          ),
        );
      editController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }

    key.currentState?.scheduleShowCaretOnScreen(withAnimation: true);
  }

  @override
  void onSave() => widget.onSave?.call(editController.items);

  Widget get emojiBtn => SignalBuilder(
    builder: (_) {
      final isEmoji = panelType.value == PanelType.emoji;
      return ToolbarIconButton(
        tooltip: isEmoji
            ? tr(
                'pages.common.publish.common_rich_text_pub_page.tooltip_2087c777',
              )
            : tr(
                'pages.common.publish.common_rich_text_pub_page.tooltip_c762ed73',
              ),
        onPressed: () => updatePanelType(isEmoji ? .keyboard : .emoji),
        icon: isEmoji
            ? const Icon(Icons.keyboard, size: 22)
            : const Icon(Icons.emoji_emotions, size: 22),
        selected: isEmoji,
      );
    },
  );

  Widget get atBtn => ToolbarIconButton(
    onPressed: () => onMention(true),
    icon: const Icon(Icons.alternate_email, size: 22),
    tooltip: '@',
    selected: false,
  );

  Widget get moreBtn => SignalBuilder(
    builder: (_) {
      final isMore = panelType.value == PanelType.more;
      return ToolbarIconButton(
        tooltip: isMore
            ? tr(
                'pages.common.publish.common_rich_text_pub_page.tooltip_2087c777',
              )
            : tr(
                'pages.common.publish.common_rich_text_pub_page.tooltip_38844b13',
              ),
        onPressed: () => updatePanelType(isMore ? .keyboard : .more),
        icon: isMore
            ? const Icon(Icons.keyboard, size: 22)
            : const Icon(Icons.add_circle_outline, size: 22),
        selected: isMore,
      );
    },
  );

  @override
  Future<void> onPublish() async {
    feedBack();
    List<Map<String, dynamic>>? pictures;
    if (imageList.isNotEmpty) {
      SmartDialog.showLoading(
        msg: tr('pages.common.publish.common_rich_text_pub_page.msg_86e2c1b4'),
      );
      final cancelToken = CancelToken();
      try {
        pictures = await Future.wait<Map<String, dynamic>>(
          imageList.map((img) async {
            switch (img) {
              case FilePicModel e:
                final result = await MsgHttp.uploadBfs(
                  path: e.path,
                  category: 'daily',
                  biz: 'new_dyn',
                  cancelToken: cancelToken,
                );
                final data = result.data;
                return {
                  'img_width': data.imageWidth,
                  'img_height': data.imageHeight,
                  'img_size': data.imgSize,
                  'img_src': data.imageUrl,
                };
              case OpusPicModel e:
                return e.toJson();
            }
          }),
          eagerError: true,
        );
        SmartDialog.dismiss();
      } on HttpException catch (e) {
        cancelToken.cancel();
        SmartDialog.dismiss();
        SmartDialog.showToast(e.message);
        return;
      }
    }
    return onCustomPublish(pictures: pictures);
  }
}
