import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/settings_sheet.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/video_fit_type.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/play_pause_btn.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';

class BottomControl extends StatefulWidget {
  const BottomControl({
    super.key,
    required this.plPlayerController,
    required this.liveRoomCtr,
    required this.onRefresh,
    this.subTitleStyle = const TextStyle(fontSize: 12),
    this.titleStyle = const TextStyle(fontSize: 14),
  });

  final PlPlayerController plPlayerController;
  final LiveRoomController liveRoomCtr;
  final VoidCallback onRefresh;

  final TextStyle subTitleStyle;
  final TextStyle titleStyle;

  @override
  State<BottomControl> createState() => _BottomControlState();
}

class _BottomControlState extends State<BottomControl> with HeaderMixin {
  late final LiveRoomController liveRoomCtr = widget.liveRoomCtr;
  @override
  late final PlPlayerController plPlayerController = widget.plPlayerController;
  @override
  ThemeData get theme => appTheme.darkTheme;

  @override
  Widget build(BuildContext context) {
    final isFullScreen = plPlayerController.isFullScreen.value;
    return Padding(
      padding: const .symmetric(horizontal: 14, vertical: 13),
      child: Material(
        type: .transparency,
        child: Row(
          children: [
            plPlayerController.playPauseButton(),
            PlayerControlButton(
              height: 30,
              tooltip: tr(
                'pages.live_room.widgets.bottom_control.tooltip_aee88743',
              ),
              icon: const Icon(Icons.refresh, size: 18, color: Colors.white),
              onTap: widget.onRefresh,
            ),
            const Spacer(),
            PlayerControlButton(
              height: 30,
              tooltip: tr(
                'pages.live_room.widgets.bottom_control.tooltip_5e2a9472',
              ),
              icon: const Icon(size: 18, Icons.block, color: Colors.white),
              onTap: () {
                if (kDebugMode || liveRoomCtr.isMainLogin) {
                  nav.open<void>(
                    RouteId.liveDmBlockPage,
                    parameters: {'roomId': liveRoomCtr.roomId.toString()},
                    arguments: liveRoomCtr.editBlockRules(),
                  );
                } else {
                  SmartDialog.showToast(
                    tr(
                      'pages.live_room.widgets.bottom_control.showtoast_14a2c5dc',
                    ),
                  );
                }
              },
            ),
            const SizedBox(width: 3),
            SignalBuilder(
              builder: (_) {
                final enableShowLiveDanmaku =
                    plPlayerController.enableShowLiveDanmaku.value;
                return PlayerControlButton(
                  height: 30,
                  tooltip: tr(
                    'pages.live_room.widgets.bottom_control.tooltip_4d376ef0',
                    [
                      enableShowLiveDanmaku
                          ? tr(
                              'pages.live_room.widgets.bottom_control.argument_3fd47edc',
                            )
                          : tr(
                              'pages.live_room.widgets.bottom_control.argument_8da97ddd',
                            ),
                    ],
                  ),
                  icon: enableShowLiveDanmaku
                      ? const Icon(
                          size: 18,
                          CustomIcons.dm_on,
                          color: Colors.white,
                        )
                      : const Icon(
                          size: 18,
                          CustomIcons.dm_off,
                          color: Colors.white,
                        ),
                  onTap: () {
                    final newVal = !enableShowLiveDanmaku;
                    plPlayerController.enableShowLiveDanmaku.value = newVal;
                    if (!plPlayerController.tempPlayerConf) {
                      prefs.write(K.enableShowLiveDanmaku.to(newVal));
                    }
                  },
                );
              },
            ),
            PlayerControlButton(
              height: 30,
              tooltip: tr(
                'pages.live_room.widgets.bottom_control.tooltip_316cf8c1',
              ),
              icon: const Icon(
                size: 18,
                CustomIcons.dm_settings,
                color: Colors.white,
              ),
              onTap: () => showSetDanmaku(isLive: true),
            ),
            SignalBuilder(
              builder: (_) => StaticPopupMenuButton<VideoFitType>(
                tooltip: tr(
                  'pages.live_room.widgets.bottom_control.tooltip_5c6d3903',
                ),
                initialValue: plPlayerController.videoFit.value,
                color: Colors.black.withValues(alpha: 0.8),
                menuPadding: EdgeInsets.zero,
                menuItemOuterPadding: EdgeInsets.zero,
                menuItemStateLayerColor: Colors.white,
                itemBuilder: (context) {
                  return VideoFitType.values
                      .map(
                        (boxFit) => PopupMenuItem<VideoFitType>(
                          height: 35,
                          padding: const EdgeInsets.only(left: 30),
                          value: boxFit,
                          onTap: () =>
                              plPlayerController.toggleVideoFit(boxFit),
                          child: Text(
                            boxFit.desc,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                      .toList();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    plPlayerController.videoFit.value.desc,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
            SignalBuilder(
              builder: (_) {
                final quality = liveRoomCtr.currentQn.value;
                if (quality == null) {
                  return const SizedBox.shrink();
                }
                return StaticPopupMenuButton<LiveQuality>(
                  tooltip: tr(
                    'pages.live_room.widgets.bottom_control.tooltip_77ccdb7b',
                  ),
                  padding: .zero,
                  initialValue: quality,
                  onSelected: liveRoomCtr.changeQn,
                  color: Colors.black.withValues(alpha: 0.8),
                  menuPadding: EdgeInsets.zero,
                  menuItemOuterPadding: EdgeInsets.zero,
                  menuItemStateLayerColor: Colors.white,
                  itemBuilder: (context) {
                    return liveRoomCtr.acceptQnList
                        .map(
                          (e) => PopupMenuItem<LiveQuality>(
                            height: 35,
                            padding: const EdgeInsets.only(left: 30),
                            value: e,
                            child: Text(
                              e.desc,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                        .toList();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      quality.desc,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                );
              },
            ),
            if (!plPlayerController.isDesktopPip)
              PlayerControlButton(
                height: 30,
                tooltip: isFullScreen
                    ? tr(
                        'pages.live_room.widgets.bottom_control.tooltip_0f1505b6',
                      )
                    : tr(
                        'pages.live_room.widgets.bottom_control.tooltip_22ea3f47',
                      ),
                icon: isFullScreen
                    ? const Icon(
                        Icons.fullscreen_exit,
                        size: 24,
                        color: Colors.white,
                      )
                    : const Icon(
                        Icons.fullscreen,
                        size: 24,
                        color: Colors.white,
                      ),
                onTap: () =>
                    plPlayerController.triggerFullScreen(status: !isFullScreen),
                onSecondaryTap: () => plPlayerController.triggerFullScreen(
                  status: !isFullScreen,
                  inAppFullScreen: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
