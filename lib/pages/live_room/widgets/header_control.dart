import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/draggable_sheet/dyn.dart';
import 'package:pilinarafuture/common/widgets/marquee.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/setting/models/play_settings.dart'
    show showPlayerVolumeDialog;
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/pages/video/widgets/header_mixin.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/services/shutdown_timer_service.dart'
    show shutdownTimerService;
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/ios/pip_helper.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class LiveHeaderControl extends StatefulWidget {
  const LiveHeaderControl({
    super.key,
    required this.title,
    required this.upName,
    required this.plPlayerController,
    required this.onSendDanmaku,
    required this.onPlayAudio,
    required this.isPortrait,
    required this.liveController,
    required this.onlineWidget,
  });

  final String? title;
  final String? upName;
  final PlPlayerController plPlayerController;
  final VoidCallback onSendDanmaku;
  final VoidCallback onPlayAudio;
  final bool isPortrait;
  final LiveRoomController liveController;
  final Widget onlineWidget;

  @override
  State<LiveHeaderControl> createState() => _LiveHeaderControlState();
}

class _LiveHeaderControlState extends State<LiveHeaderControl>
    with HeaderMixin, TimeBatteryMixin {
  @override
  late final plPlayerController = widget.plPlayerController;

  @override
  bool get horizontalScreen => true;

  @override
  bool get isFullScreen => plPlayerController.isFullScreen.value;

  @override
  bool get isPortrait => widget.isPortrait;

  @override
  Widget build(BuildContext context) {
    final isFullScreen = this.isFullScreen;
    showCurrTimeIfNeeded(isFullScreen);
    final liveController = widget.liveController;
    final showCastButton =
        PlatformUtils.isDesktop ||
        !(MediaQuery.orientationOf(context) == Orientation.portrait);
    Widget child;
    child = SignalBuilder(
      key: titleKey,
      builder: (_) => MarqueeText(
        liveController.title.value,
        spacing: 30,
        velocity: 30,
        strutStyle: const StrutStyle(fontSize: 15, leading: 0),
        style: const TextStyle(fontSize: 15, height: 1, color: Colors.white),
      ),
    );
    if (isFullScreen) {
      child = Column(
        spacing: 5,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          child,
          Row(
            spacing: 10,
            children: [
              if (widget.upName case final upName?)
                Text(
                  upName,
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              liveController.watchedWidget,
              widget.onlineWidget,
              liveController.timeWidget,
            ],
          ),
        ],
      );
    }
    child = Expanded(child: child);

    const btnHeight = 30.0;

    return Padding(
      padding: const .symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          if (isFullScreen || plPlayerController.isDesktopPip)
            PlayerControlButton(
              height: btnHeight,
              tooltip: tr(
                'pages.live_room.widgets.header_control.tooltip_572cf45b',
              ),
              icon: const Icon(FontAwesomeIcons.arrowLeft, size: 15),
              onTap: () {
                if (plPlayerController.isDesktopPip) {
                  plPlayerController.exitDesktopPip();
                } else {
                  plPlayerController.triggerFullScreen(status: false);
                }
              },
            ),
          child,
          ...?timeBatteryWidgets,
          const SizedBox(width: 10),
          if (PlatformUtils.isDesktop && !plPlayerController.isDesktopPip)
            SignalBuilder(
              builder: (_) {
                final isAlwaysOnTop = plPlayerController.isAlwaysOnTop.value;
                return PlayerControlButton(
                  height: btnHeight,
                  tooltip: isAlwaysOnTop
                      ? tr('action.unpin')
                      : tr('action.pin'),
                  icon: isAlwaysOnTop
                      ? const Icon(
                          size: 18,
                          Icons.push_pin,
                          color: Colors.white,
                        )
                      : const Icon(
                          size: 18,
                          Icons.push_pin_outlined,
                          color: Colors.white,
                        ),
                  onTap: () =>
                      plPlayerController.setAlwaysOnTop(!isAlwaysOnTop),
                );
              },
            ),
          if (isFullScreen || PlatformUtils.isDesktop)
            PlayerControlButton(
              height: btnHeight,
              tooltip: tr(
                'pages.live_room.widgets.header_control.tooltip_cc6c505f',
              ),
              icon: const Icon(
                size: 18,
                Icons.comment_outlined,
                color: Colors.white,
              ),
              onTap: widget.onSendDanmaku,
            ),
          if ((PlatformUtils.isAndroid && PiliAndroidHelper.isPipAvailable) ||
              (PlatformUtils.isIOS && IOSPipHelper.isAvailable) ||
              (PlatformUtils.isDesktop && !isFullScreen))
            PlayerControlButton(
              height: btnHeight,
              tooltip: tr(
                'pages.live_room.widgets.header_control.tooltip_850875a7',
              ),
              onTap: () {
                if (PlatformUtils.isDesktop) {
                  plPlayerController.toggleDesktopPip();
                } else {
                  plPlayerController.enterPip();
                }
              },
              icon: const Icon(
                size: 18,
                Icons.picture_in_picture_outlined,
                color: Colors.white,
              ),
            ),
          if (showCastButton)
            PlayerControlButton(
              height: 30,
              tooltip: tr(
                'pages.live_room.widgets.header_control.tooltip_f842e7a3',
              ),
              onTap: liveController.onCast,
              icon: const Icon(size: 18, Icons.cast, color: Colors.white),
            ),
          SignalBuilder(
            builder: (_) => PlayerControlButton(
              height: btnHeight,
              tooltip: tr(
                'pages.live_room.widgets.header_control.tooltip_466c1c53',
              ),
              onTap: () {
                plPlayerController.onlyPlayAudio.invert();
                plPlayerController.markManualOnlyPlayAudio(
                  plPlayerController.onlyPlayAudio.value,
                );
                widget.onPlayAudio();
              },
              icon: plPlayerController.onlyPlayAudio.value
                  ? const Icon(
                      size: 18,
                      MdiIcons.musicCircle,
                      color: Colors.white,
                    )
                  : const Icon(
                      size: 18,
                      MdiIcons.musicCircleOutline,
                      color: Colors.white,
                    ),
            ),
          ),
          if (PlatformUtils.isMobile)
            SignalBuilder(
              builder: (_) {
                final continuePlayInBackground =
                    plPlayerController.continuePlayInBackground.value;
                return PlayerControlButton(
                  height: btnHeight,
                  tooltip: tr(
                    'pages.live_room.widgets.header_control.tooltip_0d873e55',
                    [
                      continuePlayInBackground
                          ? tr(
                              'pages.live_room.widgets.header_control.argument_3fd47edc',
                            )
                          : '',
                    ],
                  ),
                  onTap: plPlayerController.setContinuePlayInBackground,
                  icon: continuePlayInBackground
                      ? const Icon(
                          size: 18,
                          Icons.play_circle,
                          color: Colors.white,
                        )
                      : const Icon(
                          size: 18,
                          Icons.play_circle_outline,
                          color: Colors.white,
                        ),
                );
              },
            ),
          PlayerControlButton(
            height: btnHeight,
            tooltip: tr(
              'pages.live_room.widgets.header_control.tooltip_8e4a4f2e',
            ),
            onTap: () => shutdownTimerService.showScheduleExitDialog(
              context,
              isFullScreen: isFullScreen,
              isLive: true,
            ),
            icon: const Icon(size: 18, Icons.schedule, color: Colors.white),
          ),
          if (plPlayerController.videoPlayerController case final player?)
            SizedBox.square(
              dimension: 30,
              child: StaticPopupMenuButton(
                iconSize: 18,
                padding: .zero,
                menuPadding: EdgeInsets.zero,
                menuItemOuterPadding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert, color: Colors.white),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    height: 42,
                    onTap: _showLiveStreamDialog,
                    child: Row(
                      spacing: 8,
                      children: [
                        const Icon(Icons.alt_route, size: 20),
                        Text(
                          tr(
                            'pages.live_room.widgets.header_control.text_25255078',
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  if (!showCastButton)
                    PopupMenuItem(
                      height: 42,
                      onTap: liveController.onCast,
                      child: Row(
                        spacing: 8,
                        children: [
                          const Icon(Icons.cast, size: 20),
                          Text(
                            tr(
                              'pages.live_room.widgets.header_control.text_f842e7a3',
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  // 全屏下也能进入（点击后先退全屏再收起）；系统 PiP 中没有控制栏，排除
                  // 桌面小窗形态下不能 pop 本页，不提供入口
                  if (!plPlayerController.isDesktopPip &&
                      !plPlayerController.isPipMode)
                    PopupMenuItem(
                      height: 42,
                      onTap: () => liveController.onRequestInAppPip?.call(),
                      child: Row(
                        spacing: 8,
                        children: [
                          const Icon(
                            Icons.picture_in_picture_alt_outlined,
                            size: 20,
                          ),
                          Text(
                            tr(
                              'pages.live_room.widgets.header_control.text_001777b0',
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    height: 42,
                    child: Row(
                      spacing: 8,
                      children: [
                        const Icon(Icons.info_outline, size: 20),
                        Text(
                          tr(
                            'pages.live_room.widgets.header_control.text_e3c4de28',
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    onTap: () => HeaderControlState.showPlayerInfo(
                      context,
                      player: player,
                    ),
                  ),
                  PopupMenuItem(
                    height: 42,
                    onTap: showLoudnessBalanceSheet,
                    child: Row(
                      spacing: 8,
                      children: [
                        const Icon(Icons.graphic_eq, size: 20),
                        Text(
                          tr(
                            'pages.live_room.widgets.header_control.text_5431dc7b',
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  if (!plPlayerController.onlyPlayAudio.value)
                    PopupMenuItem(
                      height: 42,
                      onTap: showVideoPictureParameters,
                      child: Row(
                        spacing: 8,
                        children: [
                          const Icon(Icons.tune, size: 20),
                          Text(
                            tr(
                              'pages.live_room.widgets.header_control.text_9f1e237d',
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  if (PlatformUtils.isMobile)
                    PopupMenuItem(
                      height: 42,
                      child: Row(
                        spacing: 8,
                        children: [
                          const Icon(Icons.volume_up, size: 20),
                          Text(
                            Pref.enableAppVolume
                                ? tr(
                                    'pages.live_room.widgets.header_control.text_38a1a702',
                                  )
                                : tr(
                                    'pages.live_room.widgets.header_control.text_82739fb1',
                                    [Pref.playerVolume.toStringAsFixed(0)],
                                  ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                      onTap: () => showPlayerVolumeDialog(
                        context,
                        () {},
                        onChanged: (v) => plPlayerController.setVolumeCapped(
                          player,
                          v / 100,
                          reapplyFilters:
                              plPlayerController.applyAudioNormalization,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showLiveStreamDialog() {
    final controller = widget.liveController;
    if (controller.stream == null) {
      SmartDialog.showToast(
        tr('pages.live_room.widgets.header_control.showtoast_0f2559d7'),
      );
      return;
    }
    showAppSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: math.min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        final maxChildSize =
            PlatformUtils.isMobile &&
                !(MediaQuery.orientationOf(context) == Orientation.portrait)
            ? 1.0
            : 0.7;
        return DynDraggableScrollableSheet(
          minChildSize: 0,
          maxChildSize: maxChildSize,
          snap: true,
          expand: false,
          snapSizes: [maxChildSize],
          initialChildSize: maxChildSize,
          builder: (context, scrollController) {
            final colorScheme = ColorScheme.of(context);
            final secondary = colorScheme.secondary;
            final onSurfaceVariant = colorScheme.onSurfaceVariant;
            final currStyle = TextStyle(fontSize: 14, color: secondary);
            return Column(
              children: [
                InkWell(
                  onTap: () => finishRoute(context),
                  borderRadius: Style.bottomSheetRadius,
                  child: SizedBox(
                    height: 35,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 3,
                        decoration: BoxDecoration(
                          color: colorScheme.outline,
                          borderRadius: const .all(.circular(1.5)),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: .only(
                      bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
                    ),
                    children: controller.stream!.mapIndexed((si, stream) {
                      final isCurrStream = si == controller.streamIndex;
                      final streamColor = isCurrStream
                          ? secondary
                          : onSurfaceVariant;
                      return _ExpansionTile(
                        initiallyExpanded: isCurrStream,
                        iconColor: streamColor,
                        collapsedIconColor: streamColor,
                        title: Text(
                          stream.protocolName ?? si.toString(),
                          style: isCurrStream
                              ? currStyle
                              : const TextStyle(fontSize: 14),
                        ),
                        children: stream.format.mapIndexed((fi, format) {
                          final isCurrFormat =
                              isCurrStream && fi == controller.formatIndex;
                          final formatColor = isCurrFormat
                              ? secondary
                              : onSurfaceVariant;
                          return _ExpansionTile(
                            initiallyExpanded: isCurrFormat,
                            iconColor: formatColor,
                            collapsedIconColor: formatColor,
                            title: Text(
                              format.formatName ?? fi.toString(),
                              style: isCurrFormat
                                  ? currStyle
                                  : const TextStyle(fontSize: 14),
                            ),
                            children: format.codec.mapIndexed((ci, codec) {
                              final isCurrCodec =
                                  isCurrFormat && ci == controller.codecIndex;
                              final codecColor = isCurrCodec
                                  ? secondary
                                  : onSurfaceVariant;
                              return _ExpansionTile(
                                initiallyExpanded: isCurrCodec,
                                iconColor: codecColor,
                                collapsedIconColor: codecColor,
                                title: Text(
                                  '${codec.codecName ?? ci.toString()} (${codec.currentQn.desc})',
                                  style: isCurrCodec
                                      ? currStyle
                                      : const TextStyle(fontSize: 14),
                                ),
                                children: codec.urlInfo.mapIndexed((ui, url) {
                                  final isCurrUrl =
                                      isCurrCodec &&
                                      ui == controller.liveUrlIndex;
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      '${url.host}...',
                                      style: isCurrUrl
                                          ? const TextStyle(fontSize: 14)
                                          : TextStyle(
                                              fontSize: 14,
                                              color: onSurfaceVariant,
                                            ),
                                    ),
                                    selected: isCurrUrl,
                                    onTap: isCurrUrl
                                        ? null
                                        : () {
                                            finishRoute(context);
                                            controller.initLiveUrl(
                                              streamIndex: si,
                                              formatIndex: fi,
                                              codecIndex: ci,
                                              liveUrlIndex: ui,
                                            );
                                            prefs.write(
                                              K.liveStream.to([
                                                stream.protocolName!,
                                                format.formatName!,
                                                codec.codecName!,
                                              ]),
                                            );
                                          },
                                  );
                                }).toList(),
                              );
                            }).toList(),
                          );
                        }).toList(),
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ExpansionTile extends MorphExpansionTile {
  const _ExpansionTile({
    required super.title,
    super.initiallyExpanded,
    super.iconColor,
    super.collapsedIconColor,
    super.children,
  }) : super(dense: true, childrenPadding: const .only(left: 20));
}
