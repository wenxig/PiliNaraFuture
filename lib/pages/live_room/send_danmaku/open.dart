import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/toolbar_icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';
import 'package:pilinarafuture/pages/fans_medal/medal_setting_mixin.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/medal/medal_mixin.dart';
import 'package:pilinarafuture/pages/live_room/send_danmaku/view.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

extension LiveComposer on LiveRoomController {
  void onSendDanmaku(BuildContext context, [bool fromEmote = false]) =>
      _open(context, fromEmote);
  void _open(
    BuildContext context,
    bool fromEmote, {
    List<RichTextItem>? initial,
  }) {
    if (kReleaseMode && !isMainLogin) {
      toastNotLogin();
      return;
    }
    if (!context.mounted || isControllerClosed) return;
    final target = roomId;
    final actor = activeAccounts.main;
    final editor = chatDraft.begin(
      target,
      actor,
      initial: initial,
      active: () =>
          !isControllerClosed &&
          roomId == target &&
          identical(activeAccounts.main, actor),
    );
    getUserMedal();
    Navigator.of(context).push(
      PublishRoute<void>(
        barrierColor: Colors.transparent,
        pageBuilder: (context, animation, secondaryAnimation) {
          return Theme(
            data: appTheme.darkTheme,
            child: LiveSendDmPanel(
              roomId: target,
              editor: editor,
              medal: _ComposerMedal(this),
              autofocus: !fromEmote,
              panelType: fromEmote ? .emoji : .none,
              send: (message) => LiveHttp.sendLiveMsg(
                roomId: target,
                msg: message.text,
                replyMid: message.replyMid,
                replayDmid: message.replyId,
                dmType: message.emote ? 1 : null,
                emoticonOptions: message.emote ? '[object Object]' : null,
              ),
            ),
          );
        },
        transitionDuration: fromEmote
            ? const Duration(milliseconds: 400)
            : PlatformUtils.isDesktop
            ? const Duration(milliseconds: 350)
            : const Duration(milliseconds: 400),
      ),
    );
  }

  void onAtUser(BuildContext context, DanmakuMsg item) {
    _open(
      context,
      false,
      initial: [
        RichTextItem.fromStart(
          '@${item.name} ',
          rawText: item.extra.mid.toString(),
          type: .at,
          id: item.extra.id.toString(),
        ),
      ],
    );
  }
}

class _ComposerMedal extends StatefulWidget {
  const _ComposerMedal(this.controller);
  final LiveRoomController controller;
  @override
  State<_ComposerMedal> createState() => _ComposerMedalState();
}

class _ComposerMedalState extends State<_ComposerMedal>
    with MedalSettingMixin, LiveMedalMixin {
  @override
  LiveRoomController get liveController => widget.controller;
  @override
  FansMedalController get medalController => liveController.medalController;
  @override
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  @override
  Widget build(BuildContext context) {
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
}
