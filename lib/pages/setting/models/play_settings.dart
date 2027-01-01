import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/slider_dialog.dart';
import 'package:pilinarafuture/features/player/presentation/volume_setting.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/models/common/super_chat_time_type.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/ios_pip.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/controls.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/seek.dart';
import 'package:pilinarafuture/settings/settings.dart' show K, prefs;
import 'package:pilinarafuture/settings/sound.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';

List<SettingsModel> get playSettings => [
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_70a8853b'),
    key: K.subtitleFontScale,
    read: () => prefs.read(K.subtitleFontScale),
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_81e8114a'),
    key: K.subtitleFontScaleFS,
    read: () => prefs.read(K.subtitleFontScaleFS),
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_27ca0441'),
    key: K.subtitleFontWeight,
    read: () => prefs.read(K.subtitleFontWeight),
    min: 0,
    max: 8,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_02dad1ca'),
    key: K.subtitleStrokeWidth,
    read: () => prefs.read(K.subtitleStrokeWidth),
    min: 0,
    max: 5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_e35142ad'),
    key: K.subtitleBgOpacity,
    read: () => prefs.read(K.subtitleBgOpacity),
    min: 0,
    max: 1,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_21dc19a0'),
    key: K.subtitlePaddingH,
    read: () => prefs.read(K.subtitlePaddingH),
    min: 0,
    max: 100,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_c05cc1f2'),
    key: K.subtitlePaddingB,
    read: () => prefs.read(K.subtitlePaddingB),
    min: 0,
    max: 200,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_a46c46c1'),
    key: K.subtitleSecondaryFontScale,
    read: () => prefs.read(K.subtitleSecondaryFontScale),
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_865cac1b'),
    key: K.subtitleSecondaryFontScaleFS,
    read: () => prefs.read(K.subtitleSecondaryFontScaleFS),
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_b8ee7029'),
    key: K.subtitleSecondaryFontWeight,
    read: () => prefs.read(K.subtitleSecondaryFontWeight),
    min: 0,
    max: 8,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_e8e90fbb'),
    key: K.subtitleSecondaryStrokeWidth,
    read: () => prefs.read(K.subtitleSecondaryStrokeWidth),
    min: 0,
    max: 5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_909e9b21'),
    key: K.subtitleSecondaryBgOpacity,
    read: () => prefs.read(K.subtitleSecondaryBgOpacity),
    min: 0,
    max: 1,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_ab6a81cd'),
    key: K.subtitleSecondarySpacing,
    read: () => prefs.read(K.subtitleSecondarySpacing),
    min: 0,
    max: 40,
  ),

  NormalModel(
    onTap: (context, setState) => nav.open<void>(RouteId.playSpeedSet),
    leading: const Icon(Icons.speed_outlined),
    title: tr('pages.setting.models.play_settings.title_7cf512a0'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_f3e2a8a2'),
  ),
  if (kDebugMode || PlatformUtils.isAndroid)
    NormalModel(
      onTap: _showAngleDegreesDialog,
      leading: const Icon(MdiIcons.angleAcute),
      title: tr('pages.setting.models.play_settings.title_e4103971'),
      getSubtitle: () => tr(
        'pages.setting.models.play_settings.getsubtitle_48d1785c',
        [prefs.read(K.angleDegrees)],
      ),
    ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_5431dc7b'),
    leading: const Icon(Icons.graphic_eq),
    getSubtitle: () {
      final summary = AudioNormalization.getSettingSummary(
        config: prefs.audioNormalization,
        targetLufs: prefs.loudnessTarget,
        strength: prefs.loudnessStrength,
        fallback: prefs.fallbackNormalization,
      );
      return tr('pages.setting.models.play_settings.getsubtitle_5991788e', [
        summary,
      ]);
    },
    onTap: (context, setState) =>
        nav.open<void>(RouteId.loudnessSetting)?.whenComplete(setState),
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_909e8c29'),
    leading: const Icon(Icons.stay_current_landscape_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_e01fdc60',
      [prefs.superResolutionType.label],
    ),
    onTap: _showSuperResolutionDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_a5a25e88'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_f5a5e806'),
    leading: const Icon(Icons.motion_photos_auto_outlined),
    field: K.autoPlayEnable,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3bb78195'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_27cf188b'),
    leading: const Icon(Icons.smart_display_outlined),
    field: K.autoShortsMode,
  ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_4874b7fd'),
    leading: const Icon(Icons.wallpaper_outlined),
    value: () => ShortsGate.backgroundMode,
    items: ShortsBackgroundMode.values,
    onSelected: (value, setState) =>
        ShortsGate.setBackgroundMode(value).whenComplete(setState),
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_0fc8b9fd'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_467f038c'),
      leading: const Icon(Icons.wifi),
      field: K.autoPlayWifiOnly,
    ),
  SwitchModel(
    title: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_6fcc1be2')
        : tr('pages.setting.models.play_settings.title_04253edf'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.lock_outline),
    field: K.showFsLockBtn,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_88405641'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_942a55ac'),
    leading: const Icon(Icons.screen_lock_rotation),
    field: K.lockFsRotation,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_7bb6f358'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2da5f8b4')
        : tr('pages.setting.models.play_settings.subtitle_6e949923'),
    leading: const Icon(Icons.keyboard_double_arrow_right),
    field: K.showFsLockBtnRight,
  ),
  SwitchModel(
    title: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_860ce7b6')
        : tr('pages.setting.models.play_settings.title_cd8ada2f'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.photo_camera_outlined),
    field: K.showFsScreenshotBtn,
  ),
  SwitchModel(
    title: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_5e85e7d5')
        : tr('pages.setting.models.play_settings.title_3a3b7f10'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.battery_3_bar),
    field: K.showBatteryLevel,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_809c4a4a'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7d395608'),
    leading: const Icon(Icons.touch_app_outlined),
    field: K.enableQuickDouble,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_f9786e99'),
    leading: const Icon(Icons.crop_16_9_outlined),
    getSubtitle: () {
      final layout = prefs.doubleTapLayout;
      return tr('pages.setting.models.play_settings.getsubtitle_e7ddc621', [
        layout.backwardPercent,
        layout.centerPercent,
        layout.forwardPercent,
      ]);
    },
    onTap: (_, setState) => nav
        .open<void>(RouteId.doubleTapSeekZoneSetting)
        ?.then((_) => setState()),
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_98103761'),
    suffix: 's',
    key: K.doubleTapBackwardDuration,
    values: [5, 10, 15, 20, 30],
    defaultValue: prefs.read(K.fastForBackwardDuration),
    isFilter: false,
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_2194d695'),
    suffix: 's',
    key: K.doubleTapForwardDuration,
    values: [5, 10, 15, 20, 30],
    defaultValue: prefs.read(K.fastForBackwardDuration),
    isFilter: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8fc1619b'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7c4042d4'),
    leading: const Icon(Icons.touch_app),
    field: K.enableTwoFingerTapPause,
  ),
  SwitchModel(
    title: tr('enableTwoFingerDoubleTapDm.title'),
    subtitle: tr('enableTwoFingerDoubleTapDm.desc'),
    leading: const Icon(Icons.touch_app),
    field: K.enableTwoFingerDoubleTapDm,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_ea92c9ea'),
    leading: const Icon(MdiIcons.tuneVerticalVariant),
    field: K.enableSlideVolumeBrightness,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_e126f467'),
    leading: const Icon(Icons.mouse_outlined),
    field: K.enableScrollVolume,
  ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_377449b2'),
      leading: const Icon(Icons.brightness_6_outlined),
      field: K.setSystemBrightness,
    ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_dc0e2597'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_04856ed4'),
      leading: const Icon(Icons.volume_up_outlined),
      field: K.enableAppVolume,
      onChanged: (value) async {
        await PlPlayerController.instance?.onAppVolumeSettingChanged();
      },
    ),
  if (PlatformUtils.isMobile && prefs.read(K.enableAppVolume))
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_1508ee96'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_ee7554ab'),
      leading: const Icon(Icons.volume_up_outlined),
      field: K.enableVolumeBoost,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_a0d1c47c'),
    leading: const Icon(MdiIcons.panVertical),
    field: K.enableSlideFS,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_240981c4'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_aa15b350'),
    leading: const Icon(Icons.play_circle_outlined),
    field: K.preInitPlayer,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_fe782c5d'),
    leading: const Icon(Icons.preview_outlined),
    field: K.showSeekPreview,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_37505b59'),
    leading: const Icon(Icons.pinch),
    field: K.enableShrinkVideoSize,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_073b9b64'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_e7f0b14d'),
    leading: const Icon(Icons.rotate_90_degrees_ccw),
    field: K.enablePinchRotate,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_9900ef9c'),
    leading: const Icon(MdiIcons.dragVariant),
    field: K.enableDragSubtitle,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_0b93d693'),
    leading: const Icon(MdiIcons.motionPlayOutline),
    field: K.showRelatedVideo,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4be08ec7'),
    leading: const Icon(Icons.expand_more),
    field: K.alwaysExpandIntroPanel,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_eb7a2b53'),
    leading: const Icon(Icons.expand_more),
    field: K.expandIntroPanelH,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4bf20ad5'),
    leading: const Icon(Icons.format_list_numbered_rtl_sharp),
    field: K.horizontalSeasonPanel,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8f407666'),
    leading: const Icon(Icons.account_circle_outlined),
    field: K.horizontalMemberPage,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3aed0bc0'),
    leading: const Icon(Icons.photo_outlined),
    field: K.horizontalPreview,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_0455de01'),
    leading: const Icon(Icons.warning_amber_rounded),
    field: K.showArgueMsg,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4f936c1f'),
    leading: const Icon(CustomIcons.view_headline_rotate_90),
    field: K.showViewPoints,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_5e7f49d8'),
    leading: const Icon(Icons.local_parking),
    subtitle: tr('settings.continuePlayingPart.help'),
    field: K.continuePlayingPart,
  ),
  SwitchModel(
    title: tr('settings.autoResumePart.title'),
    subtitle: tr('settings.autoResumePart.help'),
    leading: const Icon(Icons.skip_next_outlined),
    field: K.autoResumePart,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_7a3a350f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_67def233'),
    leading: const Icon(MdiIcons.sort),
    field: K.reverseFromFirst,
  ),
  if (PlatformUtils.isMobile)
    NormalModel(
      title: tr('volume.title'),
      leading: const Icon(Icons.volume_up),
      getSubtitle: () => tr(
        'pages.setting.models.play_settings.getsubtitle_20c4aaa1',
        [prefs.playerVolume.toStringAsFixed(0)],
      ),
      onTap: (context, refresh) =>
          showPlayerVolumeDialog(context, onChanged: (_) => refresh()),
    )
  else
    NormalModel(
      title: tr('volume.limit'),
      leading: const Icon(Icons.volume_up),
      getSubtitle: () => tr(
        'pages.setting.models.play_settings.getsubtitle_9c00f7a7',
        [(prefs.maxVolume * 100).toStringAsFixed(0)],
      ),
      onTap: showVolumeLimitDialog,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_1f99ec1a'),
    leading: const Icon(Icons.swap_horiz_outlined),
    field: K.useRelativeSlide,
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_af05f5cf'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_4ddb7151'),
    suffix: prefs.read(K.useRelativeSlide) ? '%' : 's',
    key: K.sliderDuration,
    values: [25, 50, 90, 100],
    defaultValue: 90,
    isFilter: false,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_79bd3622'),
    leading: const Icon(Icons.closed_caption_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_4a9a4663',
      [prefs.subtitlePreferenceV2.desc],
    ),
    onTap: _showSubtitleDialog,
  ),
  if (PlatformUtils.isDesktop)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_7bee9cf9'),
      leading: const Icon(Icons.pause_circle_outline),
      field: K.pauseOnMinimize,
      onChanged: (value) => WindowController.instance.pauseOnMinimize = value,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_730ff3cf'),
    leading: const Icon(Icons.keyboard_alt_outlined),
    field: K.keyboardControl,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_9f672dd9'),
    leading: const Icon(MdiIcons.medalOutline),
    field: K.autoWearMedal,
  ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_4704a26c'),
    leading: const Icon(Icons.live_tv),
    value: () => prefs.superChatType,
    items: SuperChatType.values,
    onSelected: (value, setState) =>
        prefs.write(K.superChatType.select(value)).whenComplete(setState),
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_a94f98ff'),
    leading: const Icon(Icons.access_time_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_7e6d2cf2',
      [prefs.superChatTimeType.title],
    ),
    onTap: _showSuperChatTimeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_69db2199'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7eb66bad'),
    leading: const Icon(Icons.open_in_full),
    onTap: (_, _) => nav.open<void>(RouteId.fullscreenSetting),
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3b550ba9'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_756cf606'),
    leading: const Icon(Icons.expand_outlined),
    field: K.enableVerticalExpand,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_219e728f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_2c75e2ba'),
    leading: const Icon(Icons.fullscreen_outlined),
    field: K.enableAutoEnter,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4b62407f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_aaaf93db'),
    leading: const Icon(Icons.fullscreen_exit_outlined),
    field: K.enableAutoExit,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_1703ad21'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_13ac1f6a'),
    leading: const Icon(Icons.timer_outlined),
    field: K.enableLongShowControl,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_5b3d8e94'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_a9d84892'),
    leading: const Icon(Icons.touch_app_outlined),
    field: K.showControlsOnManualEpisodeChange,
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_7604d0b2'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_25d4771f'),
      leading: const Icon(Icons.motion_photos_pause_outlined),
      field: K.continuePlayInBackground,
      onChanged: (value) {
        final player = PlPlayerController.instance;
        if (player == null) return;
        player.continuePlayInBackground.value = value;
        player.backgroundAudio.settingsChanged();
      },
    ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_eaf01d14'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_68fd5d1f'),
      leading: const Icon(Icons.headphones_outlined),
      field: K.autoAudioOnlyInBackground,
      onChanged: (value) {
        PlPlayerController.instance?.backgroundAudio.settingsChanged();
      },
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_001777b0'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_48a81a12'),
    leading: const Icon(Icons.picture_in_picture_alt_outlined),
    field: K.enableInAppPip,
  ),
  if ((PlatformUtils.isAndroid && PiliAndroidHelper.isPipAvailable) ||
      (PlatformUtils.isIOS && IOSPipHelper.isAvailable))
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_355033c6'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_91b024a4'),
      leading: const Icon(Icons.picture_in_picture_outlined),
      field: K.autoPiP,
      onChanged: PlatformUtils.isAndroid
          ? (val) {
              if (val && mediaSystem?.controls.enableBackgroundPlay == false) {
                SmartDialog.showToast(
                  tr('pages.setting.models.play_settings.showtoast_c16dfaba'),
                );
              }
            }
          : null,
    ),
  // PiP on iOS only shows the video frames, without danmaku.
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_abcc6aca'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_64d8635a'),
      leading: const Icon(Icons.science_outlined),
      field: K.enableInAppPipToSystemPip,
    ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_4a321270'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_6a166174'),
      leading: const Icon(CustomIcons.dm_off),
      field: K.pipNoDanmaku,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8ac88e5c'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_368dcf3d'),
    leading: const Icon(Icons.swap_vert),
    field: K.fullScreenGestureReverse,
  ),
  if (!prefs.hasFullscreenLayout || PlatformUtils.isDesktop)
    SwitchModel(
      title: prefs.hasFullscreenLayout
          ? tr('pages.setting.models.play_settings.title_d43593b4')
          : tr('pages.setting.models.play_settings.title_fe5ed233'),
      subtitle: prefs.hasFullscreenLayout
          ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
          : null,
      leading: const Icon(MdiIcons.dotsHorizontalCircleOutline),
      field: K.showFSActionItem,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_284f8b72'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2266b70f')
        : tr('pages.setting.models.play_settings.subtitle_5851c018'),
    leading: const Icon(Icons.people_outlined),
    field: K.enableOnlineTotal,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_d33c6896'),
    subtitle: prefs.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2266b70f')
        : tr('pages.setting.models.play_settings.subtitle_9ffcb083'),
    leading: const Icon(CustomIcons.dm_on),
    field: K.enableDmCount,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_26dec83f'),
    leading: const Icon(Icons.open_with_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_2bdfaa6b',
      [prefs.fullScreenMode.desc],
    ),
    onTap: _showFullScreenModeDialog,
  ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_ec0fad19'),
    leading: const Icon(Icons.border_bottom_outlined),
    value: () => prefs.btmProgressBehavior,
    items: BtmProgressBehavior.values,
    onSelected: (value, setState) =>
        prefs.write(K.btmProgressBehavior.select(value)).whenComplete(setState),
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_d8076bb1'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_a363bc77'),
      leading: const Icon(Icons.volume_up_outlined),
      field: K.enableBackgroundPlay,
      onChanged: (value) => mediaSystem?.controls.enableBackgroundPlay = value,
    ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_e4612e07'),
    leading: const Icon(Icons.repeat),
    value: () => prefs.read(K.playRepeat),
    items: PlayRepeat.values,
    onSelected: (value, setState) =>
        prefs.write(K.playRepeat.to(value)).whenComplete(setState),
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_aaba014c'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_efc4e526'),
    leading: const Icon(Icons.video_settings_outlined),
    field: K.tempPlayerConf,
  ),
];

Future<void> _showSubtitleDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<SubtitlePrefType>(
    context: context,
    builder: (context) => SelectDialog<SubtitlePrefType>(
      title: tr('pages.setting.models.play_settings.title_50848c3d'),
      value: prefs.subtitlePreferenceV2,
      values: SubtitlePrefType.values.map((e) => (e, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.subtitlePreferenceV2.select(res));
    setState();
  }
}

Future<void> _showSuperChatTimeDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<SuperChatTimeType>(
    context: context,
    builder: (context) => SelectDialog<SuperChatTimeType>(
      title: tr('pages.setting.models.play_settings.title_a94f98ff'),
      value: prefs.superChatTimeType,
      values: SuperChatTimeType.values.map((e) => (e, e.title)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.superChatTimeType.select(res));
    setState();
  }
}

Future<void> _showFullScreenModeDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<FullScreenMode>(
    context: context,
    builder: (context) => SelectDialog<FullScreenMode>(
      title: tr('pages.setting.models.play_settings.title_26dec83f'),
      value: prefs.fullScreenMode,
      values: FullScreenMode.values.map((e) => (e, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.fullScreenMode.select(res));
    setState();
  }
}

Future<void> _showAngleDegreesDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.play_settings.text_e4103971')),
      min: 10.0,
      max: 90.0,
      divisions: 80,
      precise: 0,
      value: prefs.read(K.angleDegrees).toDouble(),
      suffix: '°',
    ),
  );
  if (res != null) {
    await prefs.write(K.angleDegrees.to(res.toInt()));
    setState();
  }
}

Future<void> _showSuperResolutionDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<SuperResolutionType>(
    context: context,
    builder: (context) => SelectDialog<SuperResolutionType>(
      title: tr('pages.setting.models.play_settings.title_909e8c29'),
      value: prefs.superResolutionType,
      values: SuperResolutionType.values.map((e) => (e, e.label)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.superResolutionType.select(res));
    setState();
  }
}
