import 'dart:async';
import 'dart:io' show File;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' hide TextField;
import 'package:mime/mime.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/flutter/chat_list_view.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformAlwaysClampingPhysics;
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/menu/transition.dart';
import 'package:pilinarafuture/design/menu_position.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart' show Msg;
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/emote/view.dart';
import 'package:pilinarafuture/pages/whisper_detail/controller.dart';
import 'package:pilinarafuture/pages/whisper_detail/widget/chat_item.dart';
import 'package:pilinarafuture/pages/whisper_link_setting/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

const _kMaxExtent = 625.0;
const _kConstraints = BoxConstraints(maxWidth: _kMaxExtent);

class WhisperDetailPage extends CommonRichTextPubPage {
  final Conversation input;

  const WhisperDetailPage({
    required this.input,
    super.key,
    super.autofocus = false,
  });

  @override
  State<WhisperDetailPage> createState() => _WhisperDetailPageState();
}

class _WhisperDetailPageState
    extends CommonRichTextPubPageState<WhisperDetailPage>
    with ModelOwner {
  int _revision = 0;
  @override
  void onChanged(String value) {
    _revision++;
    super.onChanged(value);
  }

  late final _whisperDetailController = own(
    WhisperDetailController(widget.input),
  );

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    late final containerColor = ElevationOverlay.colorWithOverlay(
      theme.colorScheme.surface,
      theme.hoverColor,
      1,
    );
    return SimpleScaffold(
      appBar: AppBar(
        title: PressTarget(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_whisperDetailController.mid != null) {
              feedBack();
              nav.space(_whisperDetailController.mid);
            }
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PendantAvatar(
                _whisperDetailController.face,
                size: 34,
                mid: _whisperDetailController.mid,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _whisperDetailController.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1, fontSize: 16),
                  strutStyle: const StrutStyle(
                    leading: 0,
                    height: 1,
                    fontSize: 16,
                  ),
                ),
              ),
              if (_whisperDetailController.isLive) ...[
                const SizedBox(width: 10),
                Image.asset(
                  Assets.livingRect,
                  height: 16,
                  cacheHeight: 16.cacheSize(context),
                  filterQuality: FilterQuality.low,
                ),
              ],
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr('pages.whisper_detail.view.tooltip_df3d58c7'),
            onPressed: () => openPage<void>(
              context,
              (_) => WhisperLinkSettingPage(
                talkerUid: _whisperDetailController.talkerId,
              ),
            ),
            icon: Icon(
              size: 22,
              Icons.settings,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(left: padding.left, right: padding.right),
        child: Column(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: hidePanel,
                behavior: .opaque,
                child: LoadView(
                  source: _whisperDetailController.loadingState,
                  builder: (_, state) => _buildBody(state),
                ),
              ),
            ),
            if (_whisperDetailController.mid != null) ...[
              ConstrainedBox(
                constraints: _kConstraints,
                child: _buildInputView(containerColor),
              ),
              ConstrainedBox(
                constraints: _kConstraints,
                child: buildPanelContainer(containerColor),
              ),
            ] else
              SizedBox(height: padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<Msg>?> loadingState) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? ChatListView.separated(
                maxExtent: _kMaxExtent,
                itemCount: response.length,
                padding: const .all(kChatListPadding),
                physics: platformAlwaysClampingPhysics,
                controller: _whisperDetailController.scrollController,
                itemBuilder: (context, int index) {
                  if (index == response.length - 1) {
                    _whisperDetailController.onLoadMore();
                  }
                  final item = response[index];
                  final isOwner =
                      item.senderUid.toInt() ==
                      _whisperDetailController.account.mid;
                  return ChatItem(
                    item: item,
                    eInfos: _whisperDetailController.eInfos,
                    onLongPress: () => onLongPress(index, item, isOwner),
                    onSecondaryTapUp: PlatformUtils.isDesktop
                        ? (e) =>
                              _showMenu(e.globalPosition, index, item, isOwner)
                        : null,
                    isOwner: isOwner,
                  );
                },
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
              )
            : scrollErrorWidget(onReload: _whisperDetailController.onReload),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _whisperDetailController.onReload,
      ),
    };
  }

  void _showMenu(Offset offset, int index, Msg item, bool isOwner) {
    showMorphMenu(
      context: context,
      position: menuPosition(offset),
      clipBehavior: Clip.antiAlias,
      items: [
        if (isOwner)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => _whisperDetailController.sendMsg(
              message: '${item.msgKey}',

              msgType: .EN_MSG_TYPE_DRAW_BACK,
              index: index,
            ),
            child: Text(
              tr('pages.whisper_detail.view.text_6b581989'),
              style: const TextStyle(fontSize: 14),
            ),
          )
        else
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => onReport(item),
            child: Text(
              tr('pages.whisper_detail.view.text_d2433b5a'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
      ],
    );
  }

  void onReport(Msg item) {
    autoWrapReportDialog(
      context,
      ReportOptions.imMsgReport,
      (reasonType, reasonDesc, banUid) => _whisperDetailController.onReport(
        item,
        reasonType,
        reasonDesc ?? ReportOptions.imMsgReport['']![reasonType]!,
      ),
    );
  }

  void onLongPress(int index, Msg item, bool isOwner) {
    Feedback.forLongPress(context);
    showAppDialog(
      context: context,
      builder: (context) => AlertDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        content: isOwner
            ? ListTile(
                onTap: () {
                  finishRoute(context);
                  _whisperDetailController.sendMsg(
                    message: '${item.msgKey}',

                    msgType: .EN_MSG_TYPE_DRAW_BACK,
                    index: index,
                  );
                },
                dense: true,
                title: Text(
                  tr('pages.whisper_detail.view.text_6b581989'),
                  style: const TextStyle(fontSize: 14),
                ),
              )
            : ListTile(
                onTap: () {
                  finishRoute(context);
                  onReport(item);
                },
                dense: true,
                title: Text(
                  tr('pages.whisper_detail.view.text_d2433b5a'),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
      ),
    );
  }

  Widget _buildInputView(Color containerColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            onPressed: () =>
                updatePanelType(panelType.value == .emoji ? .keyboard : .emoji),
            icon: const Icon(Icons.emoji_emotions),
            tooltip: tr('pages.whisper_detail.view.tooltip_c762ed73'),
          ),
          Expanded(
            child: RichTextField(
              key: key,
              focusNode: focusNode,
              controller: editController,
              minLines: 1,
              maxLines: 4,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                filled: true,
                hintText: tr('pages.whisper_detail.view.hinttext_2f7ff585'),
                fillColor: theme.colorScheme.surface,
                border: const OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.all(Radius.circular(6)),
                  gapPadding: 0,
                ),
                contentPadding: const EdgeInsets.all(10),
              ),
              // inputFormatters: [LengthLimitingTextInputFormatter(500)],
            ),
          ),
          SignalBuilder(
            builder: (_) {
              if (_whisperDetailController.sending.value) {
                return const SizedBox.square(
                  dimension: 48,
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              final enablePublish = this.enablePublish.value;
              return IconButton(
                onPressed: () async {
                  if (enablePublish) {
                    final sent = editController.rawText;
                    final revision = _revision;
                    _whisperDetailController.sendMsg(
                      message: sent,
                      onClearText: () {
                        if (!mounted ||
                            revision != _revision ||
                            editController.rawText != sent) {
                          return;
                        }
                        editController.clear();
                        this.enablePublish.value = false;
                      },
                    );
                  } else {
                    try {
                      final pickedFile = await imagePicker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 100,
                        requestFullMetadata: false,
                      );
                      if (pickedFile != null) {
                        final path = pickedFile.path;
                        SmartDialog.showLoading(
                          msg: tr('pages.whisper_detail.view.msg_ac3831f6'),
                        );
                        final result = await MsgHttp.uploadBfs(
                          path: path,
                          biz: 'im',
                        );
                        if (result case Success(:final response)) {
                          final mimeType =
                              lookupMimeType(path)
                                  ?.split('/')
                                  .elementAtOrNull(1) ??
                              'jpg';
                          final picMsg = {
                            'url': response.imageUrl,
                            'height': response.imageHeight,
                            'width': response.imageWidth,
                            'imageType': mimeType,
                            'original': 1,
                            'size': response.imgSize,
                          };
                          SmartDialog.showLoading(
                            msg: tr('pages.whisper_detail.view.msg_2d88d503'),
                          );
                          await _whisperDetailController
                              .sendMsg(
                                picMsg: picMsg,
                              )
                              .whenComplete(() {
                                if (PlatformUtils.isMobile) {
                                  File(path).tryDel();
                                }
                              });
                        } else {
                          SmartDialog.dismiss();
                          result.toast();
                          return;
                        }
                      }
                    } catch (e) {
                      SmartDialog.showToast(e.toString());
                    }
                  }
                },
                icon: Icon(
                  enablePublish
                      ? Icons.send
                      : Icons.add_photo_alternate_outlined,
                ),
                tooltip: enablePublish
                    ? tr('pages.whisper_detail.view.tooltip_edecf0ae')
                    : tr('pages.whisper_detail.view.tooltip_d24c10d3'),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget? get customPanel => EmotePanel(onChoose: onChooseEmote);

  @override
  Future<void> onCustomPublish({List? pictures}) {
    throw UnimplementedError();
  }

  @override
  Future<void>? onMention([bool fromClick = false]) => null;

  @override
  void onSave() {}
}
