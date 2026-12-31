import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide TextField;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/toolbar_icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';
import 'package:pilinarafuture/pages/fans_medal/medal_setting_mixin.dart';
import 'package:pilinarafuture/pages/live_emote/controller.dart';
import 'package:pilinarafuture/pages/live_emote/view.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/medal/medal_mixin.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';

class LiveSendDmPanel extends CommonRichTextPubPage {
  final LiveRoomController liveRoomController;

  const LiveSendDmPanel({
    super.key,
    super.items,
    super.onSave,
    super.autofocus,
    super.panelType,
    required this.liveRoomController,
  });

  @override
  State<LiveSendDmPanel> createState() => _ReplyPageState();
}

class _ReplyPageState extends CommonRichTextPubPageState<LiveSendDmPanel>
    with MedalSettingMixin, LiveMedalMixin {
  @override
  late final LiveRoomController liveController = widget.liveRoomController;
  @override
  FansMedalController get medalController => liveController.medalController;
  @override
  ColorScheme get colorScheme => theme.colorScheme;

  @override
  void dispose() {
    Get.delete<LiveEmotePanelController>(tag: liveController.roomId.toString());
    super.dispose();
  }

  Widget get fansMedalBtn {
    if (!liveController.isMainLogin) return const SizedBox.shrink();
    return SignalBuilder(
      builder: (_) {
        final medal = liveController.medal.value;
        if (medal == null) {
          return ToolbarIconButton(
            tooltip: tr('pages.live_room.send_danmaku.view.tooltip_c466d326'),
            selected: false,
            icon: const Icon(Icons.workspace_premium_outlined, size: 22),
            onPressed: showMedalDialog,
          );
        }
        return Tooltip(
          message: tr('pages.live_room.send_danmaku.view.message_c466d326'),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: Style.mdRadius,
            child: InkWell(
              borderRadius: Style.mdRadius,
              onTap: showMedalDialog,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: MedalWidget.fromMedalInfo(
                  medal: medal,
                  padding: MedalWidget.mediumPadding,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ViewSafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            color: theme.colorScheme.surface,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...buildInputView(theme),
              Flexible(child: buildPanelContainer(Colors.transparent)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget? get customPanel => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
    ),
    child: LiveEmotePanel(
      onChoose: onChooseEmote,
      roomId: liveController.roomId,
      onSendEmoticonUnique: (emote) {
        onCustomPublish(
          message: emote.emoticonUnique!,
          dmType: 1,
          emoticonOptions: '[object Object]',
        );
      },
    ),
  );

  List<Widget> buildInputView(ThemeData theme) {
    return [
      Padding(
        padding: const EdgeInsets.only(
          top: 12,
          right: 15,
          left: 15,
          bottom: 10,
        ),
        child: Listener(
          onPointerUp: (event) {
            if (panelType.value != .keyboard) {
              updatePanelType(.keyboard);
            }
          },
          child: RichTextField(
            key: key,
            controller: editController,
            minLines: 1,
            maxLines: 2,
            autofocus: false,
            textInputAction: TextInputAction.send,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            focusNode: focusNode,
            decoration: InputDecoration(
              hintText: tr(
                'pages.live_room.send_danmaku.view.hinttext_135e6199',
              ),
              border: InputBorder.none,
              hintStyle: const TextStyle(fontSize: 14),
            ),
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ),
      Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.1)),
      Container(
        height: 52,
        padding: const .symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [emojiBtn, const SizedBox(width: 4), fansMedalBtn],
            ),
            SignalBuilder(
              builder: (_) => FilledButton.tonal(
                onPressed: enablePublish.value ? onPublishThrottle : null,
                style: FilledButton.styleFrom(
                  visualDensity: .compact,
                  padding: const .symmetric(horizontal: 20, vertical: 10),
                ),
                child: Text(
                  tr('pages.live_room.send_danmaku.view.text_edecf0ae'),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  @override
  Future<void> onCustomPublish({
    String? message,
    List? pictures,
    int? dmType,
    emoticonOptions,
  }) async {
    int replyMid = 0;
    String replyDmid = '';
    if (message == null) {
      final buffer = StringBuffer();
      for (final e in editController.items) {
        if (e.type == .at) {
          replyMid = int.parse(e.rawText);
          replyDmid = e.id!;
        } else {
          buffer.write(e.rawText);
        }
      }
      message = buffer.toString();
    }
    final res = await LiveHttp.sendLiveMsg(
      roomId: liveController.roomId,
      msg: message,
      dmType: dmType,
      emoticonOptions: emoticonOptions,
      replyMid: replyMid,
      replayDmid: replyDmid,
    );
    if (res.isSuccess) {
      hasPub = true;
      Get.back();
      liveController
        ..savedDanmaku?.clear()
        ..savedDanmaku = null;
      SmartDialog.showToast(
        tr('pages.live_room.send_danmaku.view.showtoast_34c680fe'),
      );
    } else {
      res.toast();
    }
  }

  @override
  Future<void>? onMention([bool fromClick = false]) => null;
}
