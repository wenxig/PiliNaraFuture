import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:async' show StreamSubscription, Timer;
import 'dart:convert' show jsonDecode, utf8;
import 'dart:io' show File;
import 'dart:typed_data' show Uint8List;

import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/marquee.dart';
import 'package:pilinarafuture/common/widgets/player_bar.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/http/danmaku_block.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/danmaku/danmaku_model.dart';
import 'package:pilinarafuture/pages/setting/models/play_settings.dart'
    show showPlayerVolumeDialog;
import 'package:pilinarafuture/pages/setting/widgets/cdn_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/popup_item.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/local/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/menu_row.dart';
import 'package:pilinarafuture/pages/video/widgets/header_mixin.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_source.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_layout.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/fullscreen_layout_editor.dart';
import 'package:pilinarafuture/services/shutdown_timer_service.dart'
    show shutdownTimerService, ShutdownPanel;
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/ios/pip_helper.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';
import 'package:pilinarafuture/utils/subtitle_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:collection/collection.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide showBottomSheet;
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show NativePlayer;

class _BatteryInfo {
  const _BatteryInfo({required this.level, required this.state});

  final int level;
  final BatteryState state;

  IconData? get icon => switch (state) {
    BatteryState.charging => Icons.battery_charging_full,
    BatteryState.connectedNotCharging => Icons.power,
    BatteryState.full => Icons.battery_full,
    _ => null,
  };
}

mixin TimeBatteryMixin<T extends StatefulWidget> on State<T> {
  PlPlayerController get plPlayerController;
  late final titleKey = GlobalKey();
  ContextSingleTicker? provider;
  ContextSingleTicker get effectiveProvider => provider ??= ContextSingleTicker(
    context,
    autoStart: () =>
        plPlayerController.showControls.value &&
        !plPlayerController.controlsLock.value,
  );

  bool get isPortrait;
  bool get isFullScreen;
  bool get horizontalScreen;

  Timer? _clock;
  StreamSubscription? _layoutSubscription;
  StreamSubscription? _fullscreenSubscription;
  RxString now = ''.obs;

  static final _format = DateFormat('HH:mm');

  @override
  void initState() {
    super.initState();
    _layoutSubscription = plPlayerController.fullscreenLayout.listen((_) {
      if (mounted) {
        setState(() {});
        _refreshLayout();
      }
    });
    _fullscreenSubscription = plPlayerController.isFullScreen.listen((_) {
      if (mounted) _refreshLayout();
    });
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshLayout();
  }

  void onFullscreenLayoutChanged() {}

  void _refreshLayout() {
    showCurrTimeIfNeeded(isFullScreen);
    if (plPlayerController.showControls.value &&
        !plPlayerController.controlsLock.value) {
      if (_showClock) {
        startClock();
      } else {
        stopClock();
      }
      updateBatteryInfoIfNeeded();
    }
    onFullscreenLayoutChanged();
  }

  @override
  void dispose() {
    _layoutSubscription?.cancel();
    _fullscreenSubscription?.cancel();
    stopBatteryInfoListener();
    stopClock();
    super.dispose();
  }

  void startClock() {
    if (!_showClock) return;
    if (_clock == null) {
      now.value = _format.format(DateTime.now());
      _clock ??= Timer.periodic(const Duration(seconds: 1), (Timer t) {
        if (!mounted) {
          stopClock();
          return;
        }
        now.value = _format.format(DateTime.now());
      });
    }
  }

  void stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  bool _showCurrTime = false;
  bool get _showClock =>
      _showCurrTime &&
      (!plPlayerController.usesFullscreenLayout ||
          plPlayerController.fullscreenLayout.value.shows(
            PlayerLayoutControl.clock,
          ));
  void showCurrTimeIfNeeded(bool isFullScreen) {
    _showCurrTime = !isPortrait && (isFullScreen || !horizontalScreen);
    if (!_showCurrTime) {
      stopClock();
      stopBatteryInfoListener();
    }
  }

  late final _battery = Battery();
  late final Rxn<_BatteryInfo> _batteryInfo = Rxn<_BatteryInfo>();
  StreamSubscription<BatteryState>? _batterySubscription;
  bool get _showBatteryLevel => plPlayerController.usesFullscreenLayout
      ? plPlayerController.fullscreenLayout.value.shows(
          PlayerLayoutControl.battery,
        )
      : Pref.showBatteryLevel;

  Future<void> _updateBatteryInfo([BatteryState? state]) async {
    try {
      final batteryState = state ?? await _battery.batteryState;
      final batteryLevel = await _battery.batteryLevel;
      if (mounted && _showCurrTime && _showBatteryLevel) {
        _batteryInfo.value = _BatteryInfo(
          level: batteryLevel,
          state: batteryState,
        );
      }
    } catch (_) {}
  }

  bool _startBatteryInfoListenerIfNeeded() {
    if (!_showCurrTime || !_showBatteryLevel) {
      stopBatteryInfoListener();
      return false;
    }
    if (_batterySubscription != null) return false;
    _batterySubscription = _battery.onBatteryStateChanged.listen((state) {
      if (mounted) {
        _updateBatteryInfo(state);
      }
    }, onError: (_) {});
    _updateBatteryInfo();
    return true;
  }

  void stopBatteryInfoListener() {
    _batterySubscription?.cancel();
    _batterySubscription = null;
  }

  void updateBatteryInfoIfNeeded() {
    if (!_showCurrTime || !_showBatteryLevel) {
      stopBatteryInfoListener();
      return;
    }
    if (_startBatteryInfoListenerIfNeeded()) return;
    if (_batteryInfo.value == null) {
      _updateBatteryInfo();
      return;
    }
    EasyThrottle.throttle(
      'updateBatteryInfo$hashCode',
      const Duration(seconds: 30),
      _updateBatteryInfo,
    );
  }

  Widget _batteryStatusIcon(_BatteryInfo batteryInfo) {
    final icon = batteryInfo.icon;
    if (icon == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Icon(icon, color: Colors.white, size: 13),
    );
  }

  List<Widget>? get timeBatteryWidgets {
    if (_showCurrTime) {
      return [
        if (_showBatteryLevel) ...[
          Obx(() {
            final batteryInfo = _batteryInfo.value;
            if (batteryInfo == null) {
              return const SizedBox.shrink();
            }
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _batteryStatusIcon(batteryInfo),
                Text(
                  '${batteryInfo.level}%',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            );
          }),
          if (_showClock) const SizedBox(width: 10),
        ],
        if (_showClock)
          Obx(
            () => Text(
              now.value,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
      ];
    }
    return null;
  }
}

class HeaderControl extends StatefulWidget {
  const HeaderControl({
    required this.isPortrait,
    required this.controller,
    required this.videoDetailCtr,
    required this.heroTag,
    this.canAdjustPageRatio,
    this.onAdjustPageRatio,
    super.key,
  });

  final bool isPortrait;
  final PlPlayerController controller;
  final VideoDetailController videoDetailCtr;
  final String heroTag;
  final bool Function()? canAdjustPageRatio;
  final VoidCallback? onAdjustPageRatio;

  @override
  State<HeaderControl> createState() => HeaderControlState();

  static Future<bool> likeDanmaku(VideoDanmaku extra, int cid) async {
    if (!Accounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_48144f96'),
      );
      return false;
    }
    final isLike = !extra.isLike;
    final res = await DanmakuHttp.danmakuLike(
      isLike: isLike,
      cid: cid,
      id: extra.id,
    );
    if (res.isSuccess) {
      final delta = isLike == extra.isLike ? 0 : (isLike ? 1 : -1);
      extra.setLike(isLike, extra.like + delta);
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_a6ac9e74', [
          isLike
              ? ''
              : tr('pages.video.widgets.header_control.argument_2cd0f3be'),
        ]),
      );
      return true;
    } else {
      res.toast();
      if (res case Error(:final code)) {
        if (code == 65006) {
          extra.setLike(true, extra.like);
          return true;
        }
        if (code == 65004) {
          extra.setLike(false, extra.like);
          return true;
        }
      }
      return false;
    }
  }

  static Future<bool> deleteDanmaku(int id, int cid) async {
    final res = await DanmakuHttp.danmakuRecall(cid: cid, id: id);
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_5223f91b'),
      );
      return true;
    } else {
      res.toast();
      return false;
    }
  }

  static Future<void> reportDanmaku(
    BuildContext context, {
    required VideoDanmaku extra,
    required PlPlayerController ctr,
  }) {
    if (Accounts.main.isLogin) {
      return autoWrapReportDialog(
        context,
        mid: () => int.parse(extra.mid),
        ReportOptions.danmakuReport,
        withContent: ReportOptions.danmakuReportCheck,
        contentRequired: ReportOptions.danmakuReportCheck,
        (reasonType, reasonDesc, banUid) {
          if (banUid) {
            final filter = ctr.filters;
            if (filter.addUid(extra.mid)) {
              GStorage.localCache.put(LocalCacheKey.danmakuFilterRules, filter);
            }
            DanmakuFilterHttp.danmakuFilterAdd(filter: extra.mid, type: 2);
          }
          return DanmakuHttp.danmakuReport(
            reason: reasonType,
            cid: ctr.cid!,
            id: extra.id,
            content: reasonDesc,
          );
        },
      );
    } else {
      return SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_48144f96'),
      );
    }
  }

  static Future<void> reportLiveDanmaku(
    BuildContext context, {
    required int roomId,
    required String msg,
    required LiveDanmaku extra,
  }) {
    if (Accounts.main.isLogin) {
      return autoWrapReportDialog(
        context,
        ReportOptions.liveDanmakuReport,
        withContent: ReportOptions.liveDanmakuReportCheck,
        contentRequired: ReportOptions.liveDanmakuReportCheck,
        (reasonType, reasonDesc, banUid) {
          // if (banUid) {
          //   final filter = ctr.filters;
          //   if (filter.addUid(extra.mid)) {
          //     GStorage.localCache.put(
          //       LocalCacheKey.danmakuFilterRules,
          //       filter,
          //     );
          //   }
          //   DanmakuFilterHttp.danmakuFilterAdd(
          //     filter: extra.mid,
          //     type: 2,
          //   );
          // }
          return LiveHttp.liveDmReport(
            roomId: roomId,
            mid: extra.mid,
            msg: msg,
            reason: ReportOptions.liveDanmakuReport['']![reasonType]!,
            reasonId: reasonType,
            dmType: extra.dmType,
            idStr: extra.id,
            ts: extra.ts,
            sign: extra.ct,
          );
        },
      );
    } else {
      return SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_48144f96'),
      );
    }
  }
}

class HeaderControlState extends State<HeaderControl>
    with HeaderMixin, TimeBatteryMixin {
  @override
  late final PlPlayerController plPlayerController = widget.controller;
  late final VideoDetailController videoDetailCtr = widget.videoDetailCtr;
  late final PlayUrlModel videoInfo = videoDetailCtr.data;
  static const TextStyle subTitleStyle = TextStyle(fontSize: 12);
  static const TextStyle titleStyle = TextStyle(fontSize: 14);

  String get heroTag => widget.heroTag;
  late final UgcIntroController ugcIntroController;
  late final PgcIntroController pgcIntroController;
  late final LocalIntroController localIntroController;
  late CommonIntroController introController = isFileSource
      ? localIntroController
      : videoDetailCtr.isUgc
      ? ugcIntroController
      : pgcIntroController;

  @override
  bool get isPortrait => widget.isPortrait;
  @override
  late final horizontalScreen = videoDetailCtr.horizontalScreen;

  Box setting = GStorage.setting;

  @override
  void initState() {
    super.initState();
    if (isFileSource) {
      introController = Get.find<LocalIntroController>(tag: heroTag);
    } else if (videoDetailCtr.isUgc) {
      introController = Get.find<UgcIntroController>(tag: heroTag);
    } else {
      introController = Get.find<PgcIntroController>(tag: heroTag);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onFullscreenLayoutChanged();
    });
  }

  @override
  void onFullscreenLayoutChanged() {
    if (introController.isClosed || videoDetailCtr.isClosed) return;
    final layout = plPlayerController.usesFullscreenLayout
        ? plPlayerController.fullscreenLayout.value
        : null;
    introController.setFullscreenOnlineTotal(
      !isFileSource && (layout?.shows(PlayerLayoutControl.online) ?? false),
    );
    if (layout?.shows(PlayerLayoutControl.dmCount) ?? false) {
      videoDetailCtr.ensureDmCount();
    }
  }

  @override
  void dispose() {
    if (!introController.isClosed)
      introController.setFullscreenOnlineTotal(false);
    super.dispose();
  }

  Future<void> _editFullscreenLayout() async {
    final controller = plPlayerController;
    if (!controller.usesFullscreenLayout || controller.editingFullscreenLayout)
      return;
    final player = controller.videoPlayerController;
    final source = controller.dataSource;
    final resume = controller.playerStatus.isPlaying;
    controller.editingFullscreenLayout = true;
    try {
      if (resume) await controller.pause();
      if (!mounted) return;
      await showGeneralDialog<void>(
        context: context,
        requestFocus: true,
        transitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullscreenLayoutEditor(
              initial: controller.fullscreenLayout.value,
              title:
                  introController.videoDetail.value.title ??
                  tr('pages.video.widgets.header_control.title_d2447d7d'),
              removeSafeArea: controller.removeSafeArea,
              isMobile: PlatformUtils.isMobile,
              supportsPip:
                  (PlatformUtils.isAndroid &&
                      PiliAndroidHelper.isPipAvailable) ||
                  (PlatformUtils.isIOS && IOSPipHelper.isAvailable),
              onSave: controller.saveFullscreenLayout,
            ),
      );
    } finally {
      final sameSession =
          mounted &&
          !videoDetailCtr.isClosed &&
          identical(player, controller.videoPlayerController) &&
          identical(source, controller.dataSource);
      final isResumed =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      controller.finishFullscreenLayoutEditing(
        applyOrientation:
            sameSession &&
            isResumed &&
            controller.usesFullscreenLayout &&
            !controller.isNativePip.value,
      );
      if (sameSession) {
        controller.controls = true;
        if (resume && isResumed) {
          await controller.play(hideControls: false);
        }
      }
    }
  }

  /// 设置面板
  void showSettingSheet() {
    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      final owner = introController.videoDetail.value.owner;

      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.antiAlias,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 14),
            children: [
              if (widget.canAdjustPageRatio?.call() ?? false)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.vertical_split_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_6afd199c'),
                    style: titleStyle,
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onAdjustPageRatio?.call();
                  },
                ),
              if (plPlayerController.usesFullscreenLayout)
                ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.dashboard_customize_outlined,
                    size: 20,
                  ),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_019129af'),
                    style: titleStyle,
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _editFullscreenLayout();
                  },
                ),
              ListTile(
                dense: true,
                onTap: () {
                  Get.back();
                  introController.viewLater();
                },
                leading: const Icon(Icons.watch_later_outlined, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_8cb6c73b'),
                  style: titleStyle,
                ),
              ),
              if (videoDetailCtr.epId == null)
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    videoDetailCtr.showNoteList(context);
                  },
                  leading: const Icon(Icons.note_alt_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_2945da54'),
                    style: titleStyle,
                  ),
                ),
              if (!isFileSource)
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    videoDetailCtr.onDownload(this.context);
                  },
                  leading: const Icon(MdiIcons.folderDownloadOutline, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_ed068529'),
                    style: titleStyle,
                  ),
                ),
              if (widget.videoDetailCtr.cover.value.isNotEmpty)
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    ImageUtils.downloadImg([widget.videoDetailCtr.cover.value]);
                  },
                  leading: const Icon(Icons.image_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_76be3496'),
                    style: titleStyle,
                  ),
                ),
              ListTile(
                dense: true,
                onTap: () {
                  Get.back();
                  shutdownTimerService.showScheduleExitDialog(
                    this.context,
                    isFullScreen: isFullScreen,
                  );
                },
                leading: const Icon(Icons.hourglass_top_outlined, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_8e4a4f2e'),
                  style: titleStyle,
                ),
                subtitle: shutdownTimerService.isActive
                    ? ShutdownPanel(
                        buildCountdownText: (text) => Text(
                          text == null
                              ? tr(
                                  'pages.video.widgets.header_control.text_d79b1d0e',
                                )
                              : tr(
                                  'pages.video.widgets.header_control.text_05122b0c',
                                  [text],
                                ),
                        ),
                        builder: (context, countdown, onCountdown, setState) =>
                            countdown,
                      )
                    : null,
              ),
              // 全屏下也提供入口（点击后先退全屏再收起）；系统 PiP 中没有控制栏，
              // 排除。非全屏时仍按 canPopPage 收口，不摆出点了只会 toast 的入口
              if (!plPlayerController.isDesktopPip &&
                  !plPlayerController.isPipMode &&
                  (isFullScreen ||
                      videoDetailCtr.canPopPage(isPortrait: isPortrait)))
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    videoDetailCtr.onRequestInAppPip?.call();
                  },
                  leading: const Icon(
                    Icons.picture_in_picture_alt_outlined,
                    size: 20,
                  ),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_001777b0'),
                    style: titleStyle,
                  ),
                ),
              if (!isFileSource) ...[
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    videoDetailCtr.editPlayUrl();
                  },
                  leading: const Icon(Icons.link, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_7fd2e035'),
                    style: titleStyle,
                  ),
                ),
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    videoDetailCtr.queryVideoUrl(fromReset: true);
                  },
                  leading: const Icon(Icons.refresh_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_13201fb2'),
                    style: titleStyle,
                  ),
                ),
              ],
              if (owner?.mid != null)
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    _showAuthorSpeedDialog(owner!);
                  },
                  leading: const Icon(Icons.speed_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_b9c001b4'),
                    style: titleStyle,
                  ),
                  subtitle: () {
                    final existing = Pref.authorPlaySpeeds[owner!.mid!];
                    final authorName =
                        owner.name ??
                        tr(
                          'pages.video.widgets.header_control.authorname_bc23331f',
                        );
                    return Text(
                      existing != null
                          ? tr(
                              'pages.video.widgets.header_control.text_8c388de7',
                              [authorName, existing.speed],
                            )
                          : tr(
                              'pages.video.widgets.header_control.text_ae3f83f2',
                              [authorName],
                            ),
                      style: subTitleStyle,
                    );
                  }(),
                ),
              PopupListTile<SuperResolutionType>(
                dense: true,
                leading: const Icon(
                  Icons.stay_current_landscape_outlined,
                  size: 20,
                ),
                title: Text(
                  tr('pages.video.widgets.header_control.text_909e8c29'),
                  style: titleStyle,
                ),
                titleStyle: theme.textTheme.bodyLarge,
                value: () {
                  final value = plPlayerController.superResolutionType.value;
                  return (value, value.label);
                },
                itemBuilder: (_) => enumItemBuilder(SuperResolutionType.values),
                onSelected: (value, setState) {
                  plPlayerController.setShader(value);
                  setState();
                },
                descPosType: .subtitle,
                descStyle: subTitleStyle,
              ),
              if (PlatformUtils.isMobile)
                if (plPlayerController.videoPlayerController case final player?)
                  Builder(
                    builder: (context) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.volume_up, size: 20),
                      title: Text(
                        tr('pages.video.widgets.header_control.text_c82f4236'),
                      ),
                      subtitle: Text(
                        Pref.enableAppVolume
                            ? tr(
                                'pages.video.widgets.header_control.text_38a1a702',
                              )
                            : tr(
                                'pages.video.widgets.header_control.text_e5295eef',
                                [Pref.playerVolume.toStringAsFixed(0)],
                              ),
                      ),
                      onTap: () => showPlayerVolumeDialog(
                        context,
                        () => (context as Element).markNeedsBuild(),
                        onChanged: (v) => plPlayerController.setVolumeCapped(
                          player,
                          v / 100,
                          reapplyFilters:
                              plPlayerController.applyAudioNormalization,
                        ),
                      ),
                    ),
                  ),
              if (plPlayerController.videoPlayerController != null)
                Obx(() {
                  final summary = plPlayerController.loudnessActiveSummary;
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.graphic_eq, size: 20),
                    title: Text(
                      tr('pages.video.widgets.header_control.text_5431dc7b'),
                      style: titleStyle,
                    ),
                    subtitle: Text(
                      summary.shortStatusText,
                      style: subTitleStyle,
                    ),
                    onTap: () {
                      Get.back();
                      showLoudnessBalanceSheet();
                    },
                  );
                }),
              if (!isFileSource)
                ListTile(
                  dense: true,
                  title: Text(
                    tr('pages.video.widgets.header_control.text_7121f01e'),
                    style: titleStyle,
                  ),
                  leading: const Icon(MdiIcons.cloudPlusOutline, size: 20),
                  subtitle: Text(
                    tr('pages.video.widgets.header_control.text_486c274a', [
                      VideoUtils.effectiveCdnDesc(),
                    ]),
                    style: subTitleStyle,
                  ),
                  onTap: () async {
                    Get.back();
                    final result = await showDialog<CdnSelectResult>(
                      context: context,
                      builder: (context) => CdnSelectDialog(
                        sample: videoInfo.dash?.video?.firstOrNull,
                      ),
                    );
                    if (result != null) {
                      await applyCdnSelectResult(
                        result,
                        toastSuffix: tr(
                          'pages.video.widgets.header_control.toastsuffix_54225ba4',
                        ),
                      );
                      videoDetailCtr.queryVideoUrl(fromReset: true);
                    }
                  },
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  spacing: 10,
                  children: [
                    if (PlatformUtils.isDesktop) ...[
                      ActionIconItem(
                        tooltip: tr(
                          'pages.video.widgets.header_control.tooltip_20290c83',
                        ),
                        onTap: () => videoDetailCtr.rotate = videoDetailCtr
                            .calcRotate(-90),
                        iconData: Icons.rotate_left,
                      ),
                      ActionIconItem(
                        tooltip: tr(
                          'pages.video.widgets.header_control.tooltip_55d9d968',
                        ),
                        onTap: () => videoDetailCtr.rotate = videoDetailCtr
                            .calcRotate(90),
                        iconData: Icons.rotate_right,
                      ),
                    ],
                    Obx(
                      () => ActionRowLineItem(
                        text: tr(
                          'pages.video.widgets.header_control.text_7e83e944',
                        ),
                        iconData: Icons.flip,
                        onTap: plPlayerController.flipX.toggle,
                        selectStatus: plPlayerController.flipX.value,
                      ),
                    ),
                    Obx(
                      () => ActionRowLineItem(
                        text: tr(
                          'pages.video.widgets.header_control.text_6be1a125',
                        ),
                        iconData: CustomIcons.flip_rotate_90,
                        onTap: plPlayerController.flipY.toggle,
                        selectStatus: plPlayerController.flipY.value,
                      ),
                    ),
                    if ((isFileSource &&
                            !(plPlayerController.dataSource as FileSource)
                                .isMp4) ||
                        (!isFileSource &&
                            videoDetailCtr.audioUrl?.isNotEmpty == true))
                      Obx(() {
                        final onlyPlayAudio =
                            plPlayerController.onlyPlayAudio.value;
                        return ActionRowLineItem(
                          iconData: Icons.headphones,
                          onTap: () {
                            plPlayerController.onlyPlayAudio.value =
                                !onlyPlayAudio;
                            plPlayerController.markManualOnlyPlayAudio(
                              !onlyPlayAudio,
                            );
                            final player =
                                plPlayerController.videoPlayerController!;
                            if (onlyPlayAudio &&
                                player.state.tracks.video.length <= 2) {
                              videoDetailCtr.playerInit();
                            } else {
                              player.setProperty(
                                'file-local-options/vid',
                                onlyPlayAudio ? 'auto' : 'no',
                              );
                            }
                          },
                          text: tr(
                            'pages.video.widgets.header_control.text_cd46a0d6',
                          ),
                          selectStatus: onlyPlayAudio,
                        );
                      }),
                    if (PlatformUtils.isMobile)
                      Obx(
                        () => ActionRowLineItem(
                          iconData: Icons.play_circle_outline,
                          onTap: plPlayerController.setContinuePlayInBackground,
                          text: tr(
                            'pages.video.widgets.header_control.text_2ec4cc0c',
                          ),
                          selectStatus:
                              plPlayerController.continuePlayInBackground.value,
                        ),
                      ),
                    Obx(
                      () => ActionRowLineItem(
                        iconData: Icons.graphic_eq,
                        onTap: plPlayerController.toggleLoudnessBalance,
                        text: tr(
                          'pages.video.widgets.header_control.text_a4ed5fb3',
                        ),
                        selectStatus:
                            plPlayerController.enableAudioNormalization,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isFileSource) ...[
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    showSetVideoQa();
                  },
                  leading: const Icon(Icons.play_circle_outline, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_ee019d75'),
                    style: titleStyle,
                  ),
                  subtitle: Text(
                    tr('pages.video.widgets.header_control.text_4c1269e4', [
                      videoDetailCtr.currentVideoQa.value?.desc,
                    ]),
                    style: subTitleStyle,
                  ),
                ),
                if (videoDetailCtr.currentAudioQa != null)
                  ListTile(
                    dense: true,
                    onTap: () {
                      Get.back();
                      showSetAudioQa();
                    },
                    leading: const Icon(Icons.album_outlined, size: 20),
                    title: Text(
                      tr('pages.video.widgets.header_control.text_4b8c2636'),
                      style: titleStyle,
                    ),
                    subtitle: Text(
                      tr('pages.video.widgets.header_control.text_701b0929', [
                        videoDetailCtr.currentAudioQa!.desc,
                      ]),
                      style: subTitleStyle,
                    ),
                  ),
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    showSetDecodeFormats();
                  },
                  leading: const Icon(Icons.av_timer_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_ee6377d9'),
                    style: titleStyle,
                  ),
                  subtitle: Text(
                    tr('pages.video.widgets.header_control.text_1615bbb7', [
                      videoDetailCtr.currentDecodeFormats.description,
                    ]),
                    style: subTitleStyle,
                  ),
                ),
              ],
              PopupListTile(
                dense: true,
                leading: const Icon(Icons.repeat, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_e4612e07'),
                  style: titleStyle,
                ),
                titleStyle: theme.textTheme.bodyLarge,
                value: () {
                  final value = plPlayerController.playRepeat;
                  return (value, value.label);
                },
                itemBuilder: (_) => enumItemBuilder(PlayRepeat.values),
                onSelected: (value, setState) {
                  plPlayerController.setPlayRepeat(value);
                  setState();
                },
                descPosType: .subtitle,
                descStyle: subTitleStyle,
              ),
              ListTile(
                dense: true,
                onTap: () {
                  Get.back();
                  showDanmakuPool();
                },
                leading: const Icon(CustomIcons.dm_on, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_3d1e5afb'),
                  style: titleStyle,
                ),
              ),
              ListTile(
                dense: true,
                onTap: () {
                  Get.back();
                  final detail = introController.videoDetail.value;
                  final part = detail.pages?.firstWhereOrNull(
                    (p) => p.cid == plPlayerController.cid,
                  );
                  showSetDanmaku(
                    title: detail.title,
                    part: part == null
                        ? null
                        : [
                            if (part.page != null) 'P${part.page}',
                            if (part.part?.isNotEmpty == true) part.part,
                          ].join(' '),
                    maskController: isFileSource
                        ? null
                        : videoDetailCtr.danmakuMaskController,
                  );
                },
                leading: const Icon(CustomIcons.dm_settings, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_316cf8c1'),
                  style: titleStyle,
                ),
              ),
              ListTile(
                dense: true,
                onTap: () {
                  Get.back();
                  showSetSubtitle();
                },
                leading: const Icon(Icons.subtitles_outlined, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_70355c0f'),
                  style: titleStyle,
                ),
              ),
              ListTile(
                dense: true,
                onTap: () async {
                  Get.back();
                  try {
                    final result = await FilePicker.pickFile(
                      type: .custom,
                      allowedExtensions: SubtitleUtils.exts,
                    );
                    if (result != null) {
                      final file = result.xFile;
                      final path = file.path;
                      final name = file.name;
                      final length = videoDetailCtr.subtitles.length;
                      final subtitle = await videoDetailCtr.loadFileSubtitle(
                        path: path,
                        fileName: name,
                      );
                      if (subtitle == null || videoDetailCtr.isClosed) return;
                      videoDetailCtr.subtitles.add(
                        Subtitle(
                          id: null,
                          lan: '',
                          lanDoc: name.split('.').firstOrNull ?? name,
                        ),
                      );
                      await videoDetailCtr.setSubtitle(length + 1);
                    }
                  } catch (e) {
                    SmartDialog.showToast(
                      tr(
                        'pages.video.widgets.header_control.showtoast_f7c8903a',
                        [e],
                      ),
                    );
                  }
                },
                leading: const Icon(Icons.file_open_outlined, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_0a2bf212'),
                  style: titleStyle,
                ),
              ),
              if (videoDetailCtr.subtitles.isNotEmpty)
                ListTile(
                  dense: true,
                  onTap: () {
                    Get.back();
                    onExportSubtitle();
                  },
                  leading: const Icon(Icons.download_outlined, size: 20),
                  title: Text(
                    tr('pages.video.widgets.header_control.text_06b13124'),
                    style: titleStyle,
                  ),
                ),
              if (plPlayerController.videoPlayerController != null &&
                  !plPlayerController.onlyPlayAudio.value)
                ListTile(
                  dense: true,
                  title: Text(
                    tr('pages.video.widgets.header_control.text_9f1e237d'),
                    style: titleStyle,
                  ),
                  leading: const Icon(Icons.tune, size: 20),
                  onTap: () {
                    Get.back();
                    showVideoPictureParameters();
                  },
                ),
              if (plPlayerController.videoPlayerController case final player?)
                ListTile(
                  dense: true,
                  title: Text(
                    tr('pages.video.widgets.header_control.text_e3c4de28'),
                    style: titleStyle,
                  ),
                  leading: const Icon(Icons.info_outline, size: 20),
                  onTap: () => showPlayerInfo(context, player: player),
                ),
              ListTile(
                dense: true,
                onTap: () {
                  if (!Accounts.main.isLogin) {
                    SmartDialog.showToast(
                      tr(
                        'pages.video.widgets.header_control.showtoast_14a2c5dc',
                      ),
                    );
                    return;
                  }
                  Get.back();
                  PageUtils.reportVideo(videoDetailCtr.aid);
                },
                leading: const Icon(Icons.error_outline, size: 20),
                title: Text(
                  tr('pages.video.widgets.header_control.text_d2433b5a'),
                  style: titleStyle,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// 为当前作者快捷设置专属倍速（与倍速设置页的作者专属倍速同一存储）
  Future<void> _showAuthorSpeedDialog(Owner owner) async {
    final mid = owner.mid;
    if (mid == null) {
      return;
    }
    final authorName =
        owner.name ??
        tr('pages.video.widgets.header_control.authorname_bc23331f');
    final speedList = Pref.speedList;
    if (speedList.isEmpty) {
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_6b8defe2'),
      );
      return;
    }
    final existing = Pref.authorPlaySpeeds[mid];
    var selected = existing?.speed ?? Pref.playSpeedDefault;
    if (!speedList.contains(selected)) {
      selected = speedList.first;
    }
    const removeFlag = 'removeAuthorSpeed';
    final res = await showDialog<Object>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                tr('pages.video.widgets.header_control.text_b9c001b4'),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(authorName, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: speedList
                        .map(
                          (s) => ChoiceChip(
                            label: Text(s.toString()),
                            selected: selected == s,
                            onSelected: (_) =>
                                setDialogState(() => selected = s),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
              actions: [
                if (existing != null)
                  TextButton(
                    onPressed: () => Get.back(result: removeFlag),
                    child: Text(
                      tr('pages.video.widgets.header_control.text_b7cccb29'),
                    ),
                  ),
                TextButton(
                  onPressed: Get.back,
                  child: Text(
                    tr('pages.video.widgets.header_control.text_2cd0f3be'),
                  ),
                ),
                TextButton(
                  onPressed: () => Get.back(result: selected),
                  child: Text(
                    tr('pages.video.widgets.header_control.text_a7ec01a6'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    if (res == removeFlag) {
      Pref.removeAuthorPlaySpeed(mid);
      plPlayerController.resetAuthorDefaultSpeedToGlobal(force: true);
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_7ab0d5b4', [
          authorName,
        ]),
      );
      return;
    }
    if (res is! double) {
      return;
    }
    Pref.upsertAuthorPlaySpeed(
      AuthorPlaySpeed(mid: mid, name: authorName, speed: res),
    );
    await plPlayerController.applyAuthorDefaultSpeed(mid, force: true);
    SmartDialog.showToast(
      tr('pages.video.widgets.header_control.showtoast_7b7de6f8', [
        authorName,
        res,
      ]),
    );
  }

  static void showPlayerInfo(
    BuildContext context, {
    required NativePlayer player,
  }) {
    final hwdec = player.getProperty('hwdec-current');
    final vo = player.getProperty('current-vo');
    final af = player.getProperty('af');
    final volume =
        '${(double.tryParse(player.getProperty('volume')) ?? 0).toStringAsFixed(1)}%';
    showDialog(
      context: context,
      builder: (context) {
        final state = player.state;
        final colorScheme = ColorScheme.of(context);
        return AlertDialog(
          title: Text(tr('pages.video.widgets.header_control.text_e3c4de28')),
          contentPadding: const EdgeInsets.only(top: 16),
          content: Material(
            type: MaterialType.transparency,
            child: ListTileTheme(
              contentPadding: const .symmetric(horizontal: 24),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_d4055faf'),
                      ),
                      subtitle: Text(
                        tr('pages.video.widgets.header_control.text_410196c8', [
                          state.width,
                          state.height,
                        ]),
                      ),
                      onTap: () => Utils.copyText(
                        'Resolution\n${state.width}x${state.height}',
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_5ce1134e'),
                      ),
                      subtitle: Text(state.videoParams.toString()),
                      onTap: () =>
                          Utils.copyText('VideoParams\n${state.videoParams}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_034f0d22'),
                      ),
                      subtitle: Text(state.audioParams.toString()),
                      onTap: () =>
                          Utils.copyText('AudioParams\n${state.audioParams}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_d357175c'),
                      ),
                      subtitle: Text(state.playlist.toString()),
                      onTap: () => Utils.copyText('Media\n${state.playlist}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_a6323d9b'),
                      ),
                      subtitle: Text(state.track.audio.toString()),
                      onTap: () =>
                          Utils.copyText('AudioTrack\n${state.track.audio}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_ff065fc4'),
                      ),
                      subtitle: Text(state.track.video.toString()),
                      onTap: () =>
                          Utils.copyText('VideoTrack\n${state.track.video}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_c549779d'),
                      ),
                      subtitle: Text(state.rate.toString()),
                      onTap: () => Utils.copyText('rate\n${state.rate}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_b10fb966'),
                      ),
                      subtitle: Text(volume),
                      onTap: () => Utils.copyText('Volume\n$volume'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_9b31d4ed'),
                      ),
                      subtitle: Text(
                        af.isEmpty
                            ? tr(
                                'pages.video.widgets.header_control.text_140bedbf',
                              )
                            : af,
                      ),
                      onTap: () => Utils.copyText('AF\n$af'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_eb3b9536'),
                      ),
                      subtitle: Text(hwdec),
                      onTap: () => Utils.copyText('hwdec\n$hwdec'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(
                        tr('pages.video.widgets.header_control.text_d94f25c2'),
                      ),
                      subtitle: Text(vo),
                      onTap: () => Utils.copyText('VO\n$vo'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: Get.back,
              child: Text(
                tr('pages.video.widgets.header_control.text_fac2a67a'),
                style: TextStyle(color: colorScheme.outline),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 选择画质
  void showSetVideoQa() {
    if (videoInfo.dash == null) {
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_fc871880'),
      );
      return;
    }
    final VideoQuality? currentVideoQa = videoDetailCtr.currentVideoQa.value;
    if (currentVideoQa == null) return;

    final List<FormatItem> videoFormat = videoDetailCtr.selectableVideoFormats;
    final availableQa = videoInfo.dash!.video!.availableVideoQualities;

    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 45,
                  child: GestureDetector(
                    onTap: () => SmartDialog.showToast(
                      tr(
                        'pages.video.widgets.header_control.showtoast_5af8a156',
                      ),
                    ),
                    child: Row(
                      spacing: 8,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          tr(
                            'pages.video.widgets.header_control.text_ee019d75',
                          ),
                          style: titleStyle,
                        ),
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: theme.colorScheme.outline,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: videoFormat.length,
                itemBuilder: (context, index) {
                  final item = videoFormat[index];
                  final isCurr = currentVideoQa.code == item.quality;
                  return ListTile(
                    dense: true,
                    onTap: () {
                      if (isCurr) {
                        return;
                      }
                      Get.back();
                      final int quality = item.quality!;
                      final newQa = VideoQuality.fromCode(quality);
                      videoDetailCtr
                        ..plPlayerController.cacheVideoQa = newQa.code
                        ..currentVideoQa.value = newQa
                        ..updatePlayer();

                      SmartDialog.showToast(
                        tr(
                          'pages.video.widgets.header_control.showtoast_deaa621e',
                          [newQa.desc],
                        ),
                      );

                      // update
                      videoDetailCtr.persistVideoQa(quality);
                    },
                    // 可能包含会员解锁画质
                    enabled: availableQa.contains(item.quality),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(item.newDesc!),
                    trailing: isCurr
                        ? Icon(Icons.done, color: theme.colorScheme.primary)
                        : Text(item.format!, style: subTitleStyle),
                  );
                },
              ),
            ],
          ),
        ),
      );
    });
  }

  /// 选择音质
  void showSetAudioQa() {
    final AudioQuality currentAudioQa = videoDetailCtr.currentAudioQa!;
    final List<AudioItem> audio = videoInfo.dash!.audio!;
    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 45,
                  child: Center(
                    child: Text(
                      tr('pages.video.widgets.header_control.text_4b8c2636'),
                      style: titleStyle,
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: audio.length,
                itemBuilder: (context, index) {
                  final item = audio[index];
                  final isCurr = currentAudioQa.code == item.id;
                  return ListTile(
                    dense: true,
                    onTap: () async {
                      if (isCurr) {
                        return;
                      }
                      Get.back();
                      final int quality = item.id;
                      final newQa = AudioQuality.fromCode(quality);
                      videoDetailCtr
                        ..plPlayerController.cacheAudioQa = newQa.code
                        ..currentAudioQa = newQa
                        ..updatePlayer();

                      SmartDialog.showToast(
                        tr(
                          'pages.video.widgets.header_control.showtoast_1c8424d5',
                          [newQa.desc],
                        ),
                      );

                      // update
                      if (!plPlayerController.tempPlayerConf) {
                        setting.put(
                          await ConnectivityUtils.isWiFi
                              ? SettingBoxKey.defaultAudioQa
                              : SettingBoxKey.defaultAudioQaCellular,
                          quality,
                        );
                      }
                    },
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(item.quality),
                    subtitle: Text(item.codecs!, style: subTitleStyle),
                    trailing: isCurr
                        ? Icon(Icons.done, color: theme.colorScheme.primary)
                        : null,
                  );
                },
              ),
            ],
          ),
        ),
      );
    });
  }

  // 选择解码格式
  void showSetDecodeFormats() {
    final firstCode = videoDetailCtr.firstVideo.quality.code;
    // 当前视频可用的解码格式
    final videoFormat = videoInfo.supportFormats!;

    final list = videoFormat.firstWhere((e) => e.quality == firstCode).codecs;
    if (list == null) {
      SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_871a5f5e'),
      );
      return;
    }

    // 当前选中的解码格式
    final curCodecs = videoDetailCtr.currentDecodeFormats.codes;
    showBottomSheet((context, setState) {
      final colorScheme = ColorScheme.of(context);
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Column(
            children: [
              SizedBox(
                height: 45,
                child: Center(
                  child: Text(
                    tr('pages.video.widgets.header_control.text_7b6f2dbd'),
                    style: titleStyle,
                  ),
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverList.builder(
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final item = list[index];
                        final format = VideoDecodeFormatType.fromString(item);
                        final isCurr = curCodecs.any(item.startsWith);
                        return ListTile(
                          dense: true,
                          onTap: () {
                            if (isCurr) return;
                            Get.back();
                            videoDetailCtr
                              ..currentDecodeFormats = format
                              ..updatePlayer();
                            SmartDialog.showToast(
                              tr(
                                'pages.video.widgets.header_control.showtoast_97506a27',
                                [format.name],
                              ),
                            );
                          },
                          contentPadding: const .symmetric(horizontal: 20),
                          title: Text(format.description),
                          subtitle: Text(item, style: subTitleStyle),
                          trailing: isCurr
                              ? Icon(Icons.done, color: colorScheme.primary)
                              : null,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<Uint8List?> _loadSubtitleJsonBytes(Subtitle item) async {
    if (item is LocalSubtitle) return File(item.path).readAsBytes();
    final url = item.subtitleUrl;
    if (url == null || url.isEmpty) return null;
    return SubtitleUtils.getSubtitle(url);
  }

  Future<Uint8List?> _loadSubtitleVttBytes(int index, Subtitle item) async {
    var subtitle = videoDetailCtr.vttSubtitles[index];
    if (subtitle == null && item is LocalSubtitle) {
      subtitle = await videoDetailCtr.loadFileSubtitle(
        path: item.path,
        fileName: PathUtils.subtitleExt,
        cacheIndex: index,
      );
    }
    if (subtitle == null) {
      final url = item.subtitleUrl;
      if (url == null || url.isEmpty) return null;
      final res = await VideoHttp.getSubtitles(url);
      if (res == null) return null;
      subtitle = (isData: true, id: res);
      videoDetailCtr.vttSubtitles[index] = subtitle;
    }
    if (subtitle.isData) {
      return Uint8List.fromList(utf8.encode(subtitle.id));
    }
    return File(subtitle.id).readAsBytes();
  }

  void onExportSubtitle() {
    showDialog(
      context: context,
      builder: (context) {
        SubtitleFormat format = .vtt;
        final subtitles = videoDetailCtr.subtitles;
        final secondary = ColorScheme.of(context).secondary;
        return SimpleDialog(
          clipBehavior: .hardEdge,
          contentPadding: const .only(bottom: 12),
          titlePadding: const .fromLTRB(20, 20, 20, 12),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  tr('pages.video.widgets.header_control.text_06b13124'),
                ),
              ),
              Text(
                tr('pages.video.widgets.header_control.text_1c9a1950'),
                style: TextStyle(fontSize: 14),
              ),
              Builder(
                builder: (context) => PopupMenuButton<SubtitleFormat>(
                  tooltip: '',
                  initialValue: format,
                  onSelected: (value) {
                    format = value;
                    (context as Element).markNeedsBuild();
                  },
                  itemBuilder: (_) => SubtitleFormat.values
                      .map(
                        (e) => PopupMenuItem(
                          value: e,
                          height: 35,
                          child: Text(e.label),
                        ),
                      )
                      .toList(),
                  child: Padding(
                    padding: const .symmetric(horizontal: 2, vertical: 5),
                    child: Text.rich(
                      style: .new(fontSize: 14, color: secondary),
                      TextSpan(
                        children: [
                          TextSpan(text: format.label),
                          WidgetSpan(
                            alignment: .middle,
                            child: Icon(
                              size: 14,
                              MdiIcons.unfoldMoreHorizontal,
                              color: secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          children: List.generate(subtitles.length, (i) {
            final item = subtitles[i];
            return DialogOption(
              onPressed: () async {
                Get.back();
                try {
                  Uint8List? bytes;
                  switch (format) {
                    case .vtt:
                      bytes = await _loadSubtitleVttBytes(i, item);
                    case .srt:
                      final jsonBytes = await _loadSubtitleJsonBytes(item);
                      if (jsonBytes == null) return;
                      final body =
                          jsonDecode(utf8.decode(jsonBytes))['body'] as List;
                      bytes = Uint8List.fromList(
                        utf8.encode(SubtitleUtils.json2Srt(body)),
                      );
                    case .json:
                      bytes = await _loadSubtitleJsonBytes(item);
                  }
                  if (bytes == null) return;
                  final videoDetail = introController.videoDetail.value;
                  final name =
                      '${videoDetail.title}-${videoDetail.owner?.name}(${videoDetail.owner?.mid})-${videoDetailCtr.bvid}-${videoDetailCtr.cid.value}-${item.lanDoc}.${format.name}'
                          .replaceAll(
                            PlatformUtils.isWindows
                                ? RegExp(r'[<>:/\\|?*"]')
                                : '/',
                            '_',
                          );
                  // Reserved characters may not be used in file names. See: https://docs.microsoft.com/en-us/windows/win32/fileio/naming-a-file#naming-conventions
                  StorageUtils.saveBytes2File(name: name, bytes: bytes);
                } catch (e, s) {
                  Utils.reportError(e, s);
                  SmartDialog.showToast(e.toString());
                }
              },
              child: Text(item.lanDoc ?? item.lan),
            );
          }),
        );
      },
    );
  }

  double get subtitleFontScale => plPlayerController.subtitleFontScale;
  double get subtitleFontScaleFS => plPlayerController.subtitleFontScaleFS;
  int get subtitlePaddingH => plPlayerController.subtitlePaddingH;
  int get subtitlePaddingB => plPlayerController.subtitlePaddingB;
  double get subtitleBgOpacity => plPlayerController.subtitleBgOpacity;
  double get subtitleStrokeWidth => plPlayerController.subtitleStrokeWidth;
  int get subtitleFontWeight => plPlayerController.subtitleFontWeight;

  /// 字幕设置
  void showSetSubtitle() {
    // 0 = 主字幕, 1 = 副字幕。字号/字重/描边/背景独立,位置边距共用(仅主字幕页显示)
    int segment = 0;
    showBottomSheet(
      padding: () => isFullScreen ? const .only(bottom: 70) : .zero,
      (context, setState) {
        final theme = Theme.of(context);

        const EdgeInsets sliderPadding = .symmetric(vertical: 16);

        final sliderTheme = SliderThemeData(
          trackHeight: 10,
          padding: const .symmetric(horizontal: 6),
          trackShape: const MSliderTrackShape(),
          thumbColor: theme.colorScheme.primary,
          activeTrackColor: theme.colorScheme.primary,
          inactiveTrackColor: theme.colorScheme.onInverseSurface,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
        );

        final isPrimary = segment == 0;

        void update(VoidCallback apply) {
          apply();
          plPlayerController.updateSubtitleStyle();
          setState(() {});
        }

        final fontScale = isPrimary
            ? subtitleFontScale
            : plPlayerController.subtitleSecondaryFontScale;
        final fontScaleFS = isPrimary
            ? subtitleFontScaleFS
            : plPlayerController.subtitleSecondaryFontScaleFS;
        final fontWeight = isPrimary
            ? subtitleFontWeight
            : plPlayerController.subtitleSecondaryFontWeight;
        final strokeWidth = isPrimary
            ? subtitleStrokeWidth
            : plPlayerController.subtitleSecondaryStrokeWidth;
        final bgOpacity = isPrimary
            ? subtitleBgOpacity
            : plPlayerController.subtitleSecondaryBgOpacity;

        void updateFontScale(double val) => update(() {
          val = val.toPrecision(2);
          if (isPrimary) {
            plPlayerController.subtitleFontScale = val;
          } else {
            plPlayerController.subtitleSecondaryFontScale = val;
          }
        });

        void updateFontScaleFS(double val) => update(() {
          val = val.toPrecision(2);
          if (isPrimary) {
            plPlayerController.subtitleFontScaleFS = val;
          } else {
            plPlayerController.subtitleSecondaryFontScaleFS = val;
          }
        });

        void updateFontWeight(double val) => update(() {
          if (isPrimary) {
            plPlayerController.subtitleFontWeight = val.toInt();
          } else {
            plPlayerController.subtitleSecondaryFontWeight = val.toInt();
          }
        });

        void updateStrokeWidth(double val) => update(() {
          if (isPrimary) {
            plPlayerController.subtitleStrokeWidth = val;
          } else {
            plPlayerController.subtitleSecondaryStrokeWidth = val;
          }
        });

        void updateOpacity(double val) => update(() {
          if (isPrimary) {
            plPlayerController.subtitleBgOpacity = val.toPrecision(2);
          } else {
            plPlayerController.subtitleSecondaryBgOpacity = val.toPrecision(2);
          }
        });

        void updateBottomPadding(double val) => update(() {
          plPlayerController.subtitlePaddingB = val.round();
        });

        void updateHorizontalPadding(double val) => update(() {
          plPlayerController.subtitlePaddingH = val.round();
        });

        void updateSecondarySpacing(double val) => update(() {
          plPlayerController.subtitleSecondarySpacing = val;
        });

        List<Widget> sliderRow({
          required String title,
          required Widget reset,
          required double min,
          required double max,
          int? divisions,
          required double value,
          String? label,
          required ValueChanged<double> onChanged,
        }) => [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(title), reset],
          ),
          Padding(
            padding: sliderPadding,
            child: SliderTheme(
              data: sliderTheme,
              child: Slider(
                min: min,
                max: max,
                value: value,
                divisions: divisions,
                label: label,
                onChanged: onChanged,
              ),
            ),
          ),
        ];

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            clipBehavior: Clip.hardEdge,
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: 45,
                    child: Center(
                      child: Text(
                        tr('pages.video.widgets.header_control.text_70355c0f'),
                        style: titleStyle,
                      ),
                    ),
                  ),
                  Center(
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(
                            tr(
                              'pages.video.widgets.header_control.text_ed8689fc',
                            ),
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(
                            tr(
                              'pages.video.widgets.header_control.text_ea3b8c9e',
                            ),
                          ),
                        ),
                      ],
                      selected: {segment},
                      onSelectionChanged: (val) =>
                          setState(() => segment = val.first),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...sliderRow(
                    title: tr(
                      'pages.video.widgets.header_control.title_2ea1777a',
                      [(fontScale * 100).toStringAsFixed(1)],
                    ),
                    reset: isPrimary
                        ? resetBtn(theme, '100.0%', () => updateFontScale(1.0))
                        : resetBtn(theme, '80.0%', () => updateFontScale(0.8)),
                    min: 0.5,
                    max: 2.5,
                    divisions: 200,
                    value: fontScale,
                    label: '${(fontScale * 100).toStringAsFixed(1)}%',
                    onChanged: updateFontScale,
                  ),
                  ...sliderRow(
                    title: tr(
                      'pages.video.widgets.header_control.title_1cc0d46b',
                      [(fontScaleFS * 100).toStringAsFixed(1)],
                    ),
                    reset: isPrimary
                        ? resetBtn(
                            theme,
                            '150.0%',
                            () => updateFontScaleFS(1.5),
                          )
                        : resetBtn(
                            theme,
                            '120.0%',
                            () => updateFontScaleFS(1.2),
                          ),
                    min: 0.5,
                    max: 2.5,
                    divisions: 200,
                    value: fontScaleFS,
                    label: '${(fontScaleFS * 100).toStringAsFixed(1)}%',
                    onChanged: updateFontScaleFS,
                  ),
                  ...sliderRow(
                    title: tr(
                      'pages.video.widgets.header_control.title_6df81751',
                      [fontWeight + 1],
                    ),
                    reset: resetBtn(theme, 6, () => updateFontWeight(5)),
                    min: 0,
                    max: 8,
                    divisions: 8,
                    value: fontWeight.toDouble(),
                    label: '${fontWeight + 1}',
                    onChanged: updateFontWeight,
                  ),
                  ...sliderRow(
                    title: tr(
                      'pages.video.widgets.header_control.title_a46d18a9',
                      [strokeWidth],
                    ),
                    reset: resetBtn(theme, 2.0, () => updateStrokeWidth(2.0)),
                    min: 0,
                    max: 5,
                    divisions: 10,
                    value: strokeWidth,
                    label: '$strokeWidth',
                    onChanged: updateStrokeWidth,
                  ),
                  if (isPrimary) ...[
                    ...sliderRow(
                      title: tr(
                        'pages.video.widgets.header_control.title_7e606a88',
                        [subtitlePaddingH],
                      ),
                      reset: resetBtn(
                        theme,
                        24,
                        () => updateHorizontalPadding(24),
                      ),
                      min: 0,
                      max: 100,
                      divisions: 100,
                      value: subtitlePaddingH.toDouble(),
                      label: '$subtitlePaddingH',
                      onChanged: updateHorizontalPadding,
                    ),
                    ...sliderRow(
                      title: tr(
                        'pages.video.widgets.header_control.title_8cf69136',
                        [subtitlePaddingB],
                      ),
                      reset: resetBtn(theme, 24, () => updateBottomPadding(24)),
                      min: 0,
                      max: 200,
                      divisions: 200,
                      value: subtitlePaddingB.toDouble(),
                      label: '$subtitlePaddingB',
                      onChanged: updateBottomPadding,
                    ),
                  ] else
                    ...sliderRow(
                      title: tr(
                        'pages.video.widgets.header_control.title_70181183',
                        [
                          plPlayerController.subtitleSecondarySpacing
                              .toStringAsFixed(1),
                        ],
                      ),
                      reset: resetBtn(
                        theme,
                        4.0,
                        () => updateSecondarySpacing(4.0),
                      ),
                      min: 0,
                      max: 40,
                      divisions: 40,
                      value: plPlayerController.subtitleSecondarySpacing,
                      label: plPlayerController.subtitleSecondarySpacing
                          .toStringAsFixed(1),
                      onChanged: updateSecondarySpacing,
                    ),
                  ...sliderRow(
                    title: tr(
                      'pages.video.widgets.header_control.title_f914a322',
                      [(bgOpacity * 100).toStringAsFixed(1)],
                    ),
                    reset: resetBtn(theme, '67%', () => updateOpacity(0.67)),
                    min: 0,
                    max: 1,
                    divisions: 100,
                    value: bgOpacity,
                    onChanged: updateOpacity,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    )?.whenComplete(plPlayerController.putSubtitleSettings);
  }

  void showDanmakuPool() {
    final ctr = plPlayerController.danmakuController;
    if (ctr == null) return;
    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      return Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
        ),
        child: Column(
          children: [
            Container(
              height: 45,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('pages.video.widgets.header_control.text_3d1e5afb')),
                  iconButton(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Material(
                type: .transparency,
                clipBehavior: .hardEdge,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(12),
                ),
                child: CustomScrollView(
                  slivers: [
                    ?_buildDanmakuList(ctr.staticDanmaku.nonNulls.toList()),
                    ?_buildDanmakuList(
                      ctr.scrollDanmaku.expand((e) => e).toList(),
                    ),
                    ?_buildDanmakuList(ctr.specialDanmaku.toList()),
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget? _buildDanmakuList(List<DanmakuItem<DanmakuExtra>> list) {
    if (list.isEmpty) return null;

    return SliverList.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        final extra = item.content.extra! as VideoDanmaku;
        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          onLongPress: () => Utils.copyText(item.content.text),
          title: Text(item.content.text, style: const TextStyle(fontSize: 14)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(
                builder: (context) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    iconButton(
                      onPressed: () async {
                        if (await HeaderControl.likeDanmaku(
                              extra,
                              plPlayerController.cid!,
                            ) &&
                            context.mounted) {
                          (context as Element).markNeedsBuild();
                        }
                      },
                      icon: extra.isLike
                          ? const Icon(CustomIcons.player_dm_tip_like_solid)
                          : const Icon(CustomIcons.player_dm_tip_like),
                    ),
                    if (extra.like > 0)
                      Positioned(
                        left: 24.5,
                        top: 1.5,
                        child: Text(
                          extra.like.toString(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 0,
                            // fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (item.content.selfSend)
                iconButton(
                  onPressed: () => HeaderControl.deleteDanmaku(
                    extra.id,
                    plPlayerController.cid!,
                  ).then((_) => item.expired = true),
                  icon: const Icon(CustomIcons.player_dm_tip_recall),
                )
              else
                iconButton(
                  onPressed: () => HeaderControl.reportDanmaku(
                    context,
                    extra: extra,
                    ctr: plPlayerController,
                  ),
                  icon: const Icon(CustomIcons.player_dm_tip_back),
                ),
            ],
          ),
        );
      },
    );
  }

  late final isFileSource = videoDetailCtr.isFileSource;

  static const btnWidth = 42.0;
  static const btnHeight = 34.0;
  static const btnStyle = ButtonStyle(padding: WidgetStatePropertyAll(.zero));

  @override
  Widget build(BuildContext context) {
    final isFullScreen = this.isFullScreen;
    final isFSOrPip = isFullScreen || plPlayerController.isDesktopPip;
    final layout = plPlayerController.usesFullscreenLayout
        ? plPlayerController.fullscreenLayout.value
        : null;
    final showFSActionItem =
        !isFileSource &&
        isFSOrPip &&
        (layout != null || plPlayerController.showFSActionItem);
    final showOnline =
        !isFileSource &&
        (layout?.shows(PlayerLayoutControl.online) ??
            introController.isShowOnlineTotal);
    final showDmCount =
        !isFileSource &&
        (layout?.shows(PlayerLayoutControl.dmCount) ??
            introController.isShowDmCount);
    showCurrTimeIfNeeded(isFullScreen);

    final actionWidgets = <PlayerLayoutControl, Widget>{
      PlayerLayoutControl.like: SizedBox(
        width: btnWidth,
        height: btnHeight,
        child: Obx(
          () => ActionItem(
            expand: false,
            icon: const Icon(FontAwesomeIcons.thumbsUp, color: Colors.white),
            selectIcon: const Icon(FontAwesomeIcons.solidThumbsUp),
            selectStatus: introController.hasLike.value,
            semanticsLabel: tr(
              'pages.video.widgets.header_control.semanticslabel_aced5d7f',
            ),
            animation: introController.tripleAnimation,
            onStartTriple: () {
              plPlayerController.tripling = true;
              introController.onStartTriple();
            },
            onCancelTriple: ([bool isTapUp = false]) {
              plPlayerController
                ..tripling = false
                ..hideTaskControls();
              introController.onCancelTriple(isTapUp);
            },
          ),
        ),
      ),
      PlayerLayoutControl.coin: SizedBox(
        width: btnWidth,
        height: btnHeight,
        child: Obx(
          () => ActionItem(
            expand: false,
            animation: introController.tripleAnimation,
            icon: const Icon(FontAwesomeIcons.b, color: Colors.white),
            selectIcon: const Icon(FontAwesomeIcons.b),
            onTap: introController.actionCoinVideo,
            selectStatus: introController.hasCoin,
            semanticsLabel: tr(
              'pages.video.widgets.header_control.semanticslabel_9e7e005e',
            ),
          ),
        ),
      ),
      PlayerLayoutControl.favorite: SizedBox(
        width: btnWidth,
        height: btnHeight,
        child: Obx(
          () => ActionItem(
            expand: false,
            animation: introController.tripleAnimation,
            icon: const Icon(FontAwesomeIcons.star, color: Colors.white),
            selectIcon: const Icon(FontAwesomeIcons.solidStar),
            onTap: () => introController.showFavBottomSheet(context),
            onLongPress: () =>
                introController.showFavBottomSheet(context, isLongPress: true),
            selectStatus: introController.hasFav.value,
            semanticsLabel: tr(
              'pages.video.widgets.header_control.semanticslabel_60a53514',
            ),
          ),
        ),
      ),
      PlayerLayoutControl.download: SizedBox(
        width: btnWidth,
        height: btnHeight,
        child: ActionItem(
          expand: false,
          icon: const Icon(CustomIcons.download, color: Colors.white),
          onTap: () => videoDetailCtr.onDownload(context),
          text: tr('pages.video.widgets.header_control.text_e3ca04a9'),
          semanticsLabel: tr(
            'pages.video.widgets.header_control.semanticslabel_e3ca04a9',
          ),
        ),
      ),
      PlayerLayoutControl.share: SizedBox(
        width: btnWidth,
        height: btnHeight,
        child: ActionItem(
          expand: false,
          icon: const Icon(
            FontAwesomeIcons.shareFromSquare,
            color: Colors.white,
          ),
          onTap: () => introController.actionShareVideo(context),
          semanticsLabel: tr(
            'pages.video.widgets.header_control.semanticslabel_7e564575',
          ),
        ),
      ),
    };

    final headerWidgets = <PlayerLayoutControl, Widget>{
      if (PlatformUtils.isDesktop && !plPlayerController.isDesktopPip)
        PlayerLayoutControl.pin: Obx(() {
          final isAlwaysOnTop = plPlayerController.isAlwaysOnTop.value;
          return SizedBox(
            width: btnWidth,
            height: btnHeight,
            child: IconButton(
              style: btnStyle,
              tooltip: tr(
                'pages.video.widgets.header_control.tooltip_f33fa88e',
                [
                  isAlwaysOnTop
                      ? tr(
                          'pages.video.widgets.header_control.argument_2cd0f3be',
                        )
                      : '',
                ],
              ),
              onPressed: () =>
                  plPlayerController.setAlwaysOnTop(!isAlwaysOnTop),
              icon: isAlwaysOnTop
                  ? const Icon(size: 19, Icons.push_pin, color: Colors.white)
                  : const Icon(
                      size: 19,
                      Icons.push_pin_outlined,
                      color: Colors.white,
                    ),
            ),
          );
        }),
      if (!isFileSource &&
          (kDebugMode || plPlayerController.enableSponsorBlock))
        PlayerLayoutControl.sponsorSubmit: SizedBox(
          width: btnWidth,
          height: btnHeight,
          child: IconButton(
            tooltip: tr('pages.video.widgets.header_control.tooltip_c015543e'),
            style: btnStyle,
            onPressed: () => videoDetailCtr.onBlock(context),
            icon: const Icon(
              CustomIcons.shield_play_arrow,
              size: 20,
              color: Colors.white,
            ),
          ),
        ),
      if (plPlayerController.enableBlock)
        PlayerLayoutControl.sponsorInfo: Obx(
          () => videoDetailCtr.segmentProgressList.isNotEmpty
              ? SizedBox(
                  width: btnWidth,
                  height: btnHeight,
                  child: IconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_control.tooltip_a3c7f3f1',
                    ),
                    style: btnStyle,
                    onPressed: videoDetailCtr.showSBDetail,
                    icon: const Icon(
                      MdiIcons.advertisements,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      if ((PlatformUtils.isAndroid && PiliAndroidHelper.isPipAvailable) ||
          (PlatformUtils.isIOS && IOSPipHelper.isAvailable) ||
          (PlatformUtils.isDesktop && !isFullScreen))
        PlayerLayoutControl.pip: SizedBox(
          width: btnWidth,
          height: btnHeight,
          child: IconButton(
            tooltip: tr('pages.video.widgets.header_control.tooltip_850875a7'),
            style: btnStyle,
            onPressed: () {
              if (PlatformUtils.isDesktop) {
                plPlayerController.toggleDesktopPip();
              } else {
                plPlayerController.enterPip();
              }
            },
            icon: const Icon(
              Icons.picture_in_picture_outlined,
              size: 19,
              color: Colors.white,
            ),
          ),
        ),
    };

    Iterable<Widget> headerControls(Iterable<PlayerLayoutControl> items) sync* {
      for (final item in items) {
        if (layout!.shows(item)) {
          if (headerWidgets[item] case final child?) yield child;
        }
      }
    }

    Widget? title;
    if (introController.videoDetail.value.title != null &&
        (isFullScreen ||
            ((!horizontalScreen || plPlayerController.isDesktopPip) &&
                !isPortrait))) {
      title = Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            key: titleKey,
            padding: isPortrait
                ? EdgeInsets.zero
                : const EdgeInsets.only(right: 10),
            child: Obx(() {
              final videoDetail = introController.videoDetail.value;
              final String title;
              if (isFileSource || videoDetail.videos == 1) {
                title = videoDetail.title!;
              } else {
                title =
                    videoDetail.pages
                        ?.firstWhereOrNull(
                          (e) => e.cid == videoDetailCtr.cid.value,
                        )
                        ?.part ??
                    videoDetail.title!;
              }
              return MarqueeText(
                title,
                spacing: 30,
                velocity: 30,
                strutStyle: const StrutStyle(fontSize: 16, leading: 0),
                style: const TextStyle(color: Colors.white, fontSize: 16),
                provider: effectiveProvider,
              );
            }),
          ),
          if (showOnline || showDmCount)
            Positioned(
              left: 0,
              bottom: 0,
              child: FractionalTranslation(
                translation: const Offset(0, 1),
                child: Obx(() {
                  final parts = <String>[
                    if (showOnline)
                      tr('pages.video.widgets.header_control.parts_417370d7', [
                        introController.total.value,
                      ]),
                    if (showDmCount && videoDetailCtr.dmCount.value != null)
                      tr('pages.video.widgets.header_control.parts_7905347c', [
                        videoDetailCtr.dmCount.value,
                      ]),
                  ];
                  return Text(
                    parts.join('  '),
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  );
                }),
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const .symmetric(vertical: 12),
      child: Column(
        mainAxisSize: .min,
        children: [
          PlayerBar(
            left: Row(
              mainAxisSize: .min,
              children: [
                SizedBox(
                  width: btnWidth,
                  height: btnHeight,
                  child: IconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_control.tooltip_572cf45b',
                    ),
                    style: btnStyle,
                    icon: const Icon(
                      FontAwesomeIcons.arrowLeft,
                      size: 15,
                      color: Colors.white,
                    ),
                    onPressed: () =>
                        plPlayerController.onPopInvokedWithResult(false, null),
                  ),
                ),
                if (!plPlayerController.isDesktopPip &&
                    (!isFullScreen || !isPortrait))
                  SizedBox(
                    width: btnWidth,
                    height: btnHeight,
                    child: IconButton(
                      tooltip: tr(
                        'pages.video.widgets.header_control.tooltip_5ff221f0',
                      ),
                      style: btnStyle,
                      icon: const Icon(
                        FontAwesomeIcons.house,
                        size: 15,
                        color: Colors.white,
                      ),
                      onPressed: plPlayerController.onCloseAll,
                    ),
                  ),
              ],
            ),
            right: Row(
              mainAxisSize: .min,
              children: [
                // show current datetime
                ...?timeBatteryWidgets,
                if (layout != null)
                  ...headerControls(
                    layout.items(PlayerLayoutRegion.header).take(3),
                  )
                else
                  ?headerWidgets[PlayerLayoutControl.pin],
                if (!isFileSource) ...[
                  if (!isFSOrPip) ...[
                    if (videoDetailCtr.isUgc)
                      SizedBox(
                        width: btnWidth,
                        height: btnHeight,
                        child: IconButton(
                          tooltip: tr(
                            'pages.video.widgets.header_control.tooltip_093559db',
                          ),
                          style: btnStyle,
                          onPressed: videoDetailCtr.toAudioPage,
                          icon: const Icon(
                            Icons.headphones_outlined,
                            size: 19,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: btnWidth,
                      height: btnHeight,
                      child: IconButton(
                        tooltip: tr(
                          'pages.video.widgets.header_control.tooltip_f842e7a3',
                        ),
                        style: btnStyle,
                        onPressed: videoDetailCtr.onCast,
                        icon: const Icon(
                          Icons.cast,
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
                if (layout == null) ...[
                  ?headerWidgets[PlayerLayoutControl.sponsorSubmit],
                  ?headerWidgets[PlayerLayoutControl.sponsorInfo],
                ],
                if (!isPortrait || isFullScreen || PlatformUtils.isDesktop) ...[
                  Obx(() {
                    if (!plPlayerController.showPlayerLoudnessBtn.value) {
                      return const SizedBox.shrink();
                    }
                    final enabled = plPlayerController.enableAudioNormalization;
                    return SizedBox(
                      width: btnWidth,
                      height: btnHeight,
                      child: IconButton(
                        tooltip: tr(
                          'pages.video.widgets.header_control.tooltip_5431dc7b',
                        ),
                        style: btnStyle,
                        onPressed: showLoudnessBalanceSheet,
                        icon: Icon(
                          Icons.graphic_eq,
                          size: 19,
                          color: enabled ? Colors.white : Colors.white54,
                        ),
                      ),
                    );
                  }),
                  SizedBox(
                    width: btnWidth,
                    height: btnHeight,
                    child: IconButton(
                      tooltip: tr(
                        'pages.video.widgets.header_control.tooltip_cc6c505f',
                      ),
                      style: btnStyle,
                      onPressed: videoDetailCtr.showShootDanmakuSheet,
                      icon: const Icon(
                        Icons.comment_outlined,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: btnWidth,
                    height: btnHeight,
                    child: Obx(() {
                      final enableShowDanmaku =
                          plPlayerController.enableShowDanmaku.value;
                      return IconButton(
                        tooltip: tr(
                          'pages.video.widgets.header_control.tooltip_4d376ef0',
                          [
                            enableShowDanmaku
                                ? tr(
                                    'pages.video.widgets.header_control.argument_3fd47edc',
                                  )
                                : tr(
                                    'pages.video.widgets.header_control.argument_8da97ddd',
                                  ),
                          ],
                        ),
                        style: btnStyle,
                        onPressed: () {
                          final newVal = !enableShowDanmaku;
                          plPlayerController.enableShowDanmaku.value = newVal;
                          if (!plPlayerController.tempPlayerConf) {
                            setting.put(
                              SettingBoxKey.enableShowDanmaku,
                              newVal,
                            );
                          }
                        },
                        icon: enableShowDanmaku
                            ? const Icon(
                                size: 20,
                                CustomIcons.dm_on,
                                color: Colors.white,
                              )
                            : const Icon(
                                size: 20,
                                CustomIcons.dm_off,
                                color: Colors.white,
                              ),
                      );
                    }),
                  ),
                ],
                SizedBox(
                  width: btnWidth,
                  height: btnHeight,
                  child: IconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_control.tooltip_316cf8c1',
                    ),
                    style: btnStyle,
                    onPressed: showSetDanmaku,
                    icon: const Icon(
                      size: 20,
                      CustomIcons.dm_settings,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (layout != null)
                  ...headerControls(
                    layout.items(PlayerLayoutRegion.header).skip(3),
                  )
                else
                  ?headerWidgets[PlayerLayoutControl.pip],
                SizedBox(
                  width: btnWidth,
                  height: btnHeight,
                  child: IconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_control.tooltip_86ffbbfc',
                    ),
                    style: btnStyle,
                    onPressed: showSettingSheet,
                    icon: const Icon(
                      Icons.more_vert_outlined,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            title: title,
          ),
          if (showFSActionItem)
            Row(
              mainAxisAlignment: .end,
              crossAxisAlignment: .start,
              children: [
                for (final item
                    in layout?.items(PlayerLayoutRegion.actions) ??
                        actionWidgets.keys)
                  if (layout?.shows(item) ?? true) actionWidgets[item]!,
              ],
            ),
          // 计入人数行的高度，收起顶部控制栏时避免溢出内容残留。
          if (showOnline || showDmCount)
            Visibility(
              visible: false,
              maintainAnimation: true,
              maintainState: true,
              maintainSize: true,
              child: Text(
                tr('pages.video.widgets.header_control.text_ca9fa1f9'),
                maxLines: 1,
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}
