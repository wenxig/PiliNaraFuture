import 'package:pilinarafuture/settings/settings.dart' show K, prefs;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/super_chat_time_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/slider_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart';
import 'package:pilinarafuture/plugin/pl_player/models/double_tap_seek_layout.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/desktop/window_controller.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/ios/pip_helper.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsModel> get playSettings => [
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_70a8853b'),
    key: K.subtitleFontScale,
    read: () => Pref.subtitleFontScale,
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_81e8114a'),
    key: K.subtitleFontScaleFS,
    read: () => Pref.subtitleFontScaleFS,
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_27ca0441'),
    key: K.subtitleFontWeight,
    read: () => Pref.subtitleFontWeight,
    min: 0,
    max: 8,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_02dad1ca'),
    key: K.subtitleStrokeWidth,
    read: () => Pref.subtitleStrokeWidth,
    min: 0,
    max: 5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_e35142ad'),
    key: K.subtitleBgOpacity,
    read: () => Pref.subtitleBgOpacity,
    min: 0,
    max: 1,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_21dc19a0'),
    key: K.subtitlePaddingH,
    read: () => Pref.subtitlePaddingH,
    min: 0,
    max: 100,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_c05cc1f2'),
    key: K.subtitlePaddingB,
    read: () => Pref.subtitlePaddingB,
    min: 0,
    max: 200,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_a46c46c1'),
    key: K.subtitleSecondaryFontScale,
    read: () => Pref.subtitleSecondaryFontScale,
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_865cac1b'),
    key: K.subtitleSecondaryFontScaleFS,
    read: () => Pref.subtitleSecondaryFontScaleFS,
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_b8ee7029'),
    key: K.subtitleSecondaryFontWeight,
    read: () => Pref.subtitleSecondaryFontWeight,
    min: 0,
    max: 8,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_e8e90fbb'),
    key: K.subtitleSecondaryStrokeWidth,
    read: () => Pref.subtitleSecondaryStrokeWidth,
    min: 0,
    max: 5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_909e9b21'),
    key: K.subtitleSecondaryBgOpacity,
    read: () => Pref.subtitleSecondaryBgOpacity,
    min: 0,
    max: 1,
  ),
  sliderSetting(
    title: tr('pages.setting.models.play_settings.title_ab6a81cd'),
    key: K.subtitleSecondarySpacing,
    read: () => Pref.subtitleSecondarySpacing,
    min: 0,
    max: 40,
  ),

  NormalModel(
    onTap: (context, setState) => nav.open(RouteId.playSpeedSet),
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
        [Pref.angleDegrees],
      ),
    ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_5431dc7b'),
    leading: const Icon(Icons.graphic_eq),
    getSubtitle: () {
      final summary = AudioNormalization.getSettingSummary(
        config: Pref.audioNormalization,
        targetLufs: Pref.loudnessTarget,
        strength: Pref.loudnessStrength,
        fallback: Pref.fallbackNormalization,
      );
      return tr('pages.setting.models.play_settings.getsubtitle_5991788e', [
        summary,
      ]);
    },
    onTap: (context, setState) =>
        nav.open(RouteId.loudnessSetting)?.whenComplete(setState),
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_909e8c29'),
    leading: const Icon(Icons.stay_current_landscape_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_e01fdc60',
      [Pref.superResolutionType.label],
    ),
    onTap: _showSuperResolutionDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_a5a25e88'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_f5a5e806'),
    leading: const Icon(Icons.motion_photos_auto_outlined),
    setKey: SettingBoxKey.autoPlayEnable,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3bb78195'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_27cf188b'),
    leading: const Icon(Icons.smart_display_outlined),
    setKey: SettingBoxKey.autoShortsMode,
    defaultVal: false,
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
      setKey: SettingBoxKey.autoPlayWifiOnly,
      defaultVal: false,
    ),
  SwitchModel(
    title: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_6fcc1be2')
        : tr('pages.setting.models.play_settings.title_04253edf'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.lock_outline),
    setKey: SettingBoxKey.showFsLockBtn,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_88405641'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_942a55ac'),
    leading: const Icon(Icons.screen_lock_rotation),
    setKey: SettingBoxKey.lockFsRotation,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_7bb6f358'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2da5f8b4')
        : tr('pages.setting.models.play_settings.subtitle_6e949923'),
    leading: const Icon(Icons.keyboard_double_arrow_right),
    setKey: SettingBoxKey.showFsLockBtnRight,
    defaultVal: false,
  ),
  SwitchModel(
    title: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_860ce7b6')
        : tr('pages.setting.models.play_settings.title_cd8ada2f'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.photo_camera_outlined),
    setKey: SettingBoxKey.showFsScreenshotBtn,
    defaultVal: true,
  ),
  SwitchModel(
    title: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.title_5e85e7d5')
        : tr('pages.setting.models.play_settings.title_3a3b7f10'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
        : null,
    leading: const Icon(Icons.battery_3_bar),
    setKey: SettingBoxKey.showBatteryLevel,
    defaultVal: PlatformUtils.isMobile,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_809c4a4a'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7d395608'),
    leading: const Icon(Icons.touch_app_outlined),
    setKey: SettingBoxKey.enableQuickDouble,
    defaultVal: false,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_f9786e99'),
    leading: const Icon(Icons.crop_16_9_outlined),
    getSubtitle: () {
      final layout = DoubleTapSeekLayout.normalize(
        backwardPercent: Pref.doubleTapBackwardZone,
        forwardPercent: Pref.doubleTapForwardZone,
      );
      return tr('pages.setting.models.play_settings.getsubtitle_e7ddc621', [
        layout.backwardPercent,
        layout.centerPercent,
        layout.forwardPercent,
      ]);
    },
    onTap: (_, setState) =>
        nav.open(RouteId.doubleTapSeekZoneSetting)?.then((_) => setState()),
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_98103761'),
    suffix: 's',
    key: K.doubleTapBackwardDuration,
    values: [5, 10, 15, 20, 30],
    defaultValue: Pref.fastForBackwardDuration,
    isFilter: false,
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_2194d695'),
    suffix: 's',
    key: K.doubleTapForwardDuration,
    values: [5, 10, 15, 20, 30],
    defaultValue: Pref.fastForBackwardDuration,
    isFilter: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8fc1619b'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7c4042d4'),
    leading: const Icon(Icons.touch_app),
    setKey: SettingBoxKey.enableTwoFingerTapPause,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('enableTwoFingerDoubleTapDm.title'),
    subtitle: tr('enableTwoFingerDoubleTapDm.desc'),
    leading: const Icon(Icons.touch_app),
    setKey: SettingBoxKey.enableTwoFingerDoubleTapDm,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_ea92c9ea'),
    leading: const Icon(MdiIcons.tuneVerticalVariant),
    setKey: SettingBoxKey.enableSlideVolumeBrightness,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_e126f467'),
    leading: const Icon(Icons.mouse_outlined),
    setKey: SettingBoxKey.enableScrollVolume,
    defaultVal: true,
  ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_377449b2'),
      leading: const Icon(Icons.brightness_6_outlined),
      setKey: SettingBoxKey.setSystemBrightness,
      defaultVal: true,
    ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_dc0e2597'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_04856ed4'),
      leading: const Icon(Icons.volume_up_outlined),
      setKey: SettingBoxKey.enableAppVolume,
      defaultVal: false,
      onChanged: (value) async {
        await PlPlayerController.instance?.onAppVolumeSettingChanged();
      },
    ),
  if (PlatformUtils.isMobile && Pref.enableAppVolume)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_1508ee96'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_ee7554ab'),
      leading: const Icon(Icons.volume_up_outlined),
      setKey: SettingBoxKey.enableVolumeBoost,
      defaultVal: false,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_a0d1c47c'),
    leading: const Icon(MdiIcons.panVertical),
    setKey: SettingBoxKey.enableSlideFS,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_240981c4'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_aa15b350'),
    leading: const Icon(Icons.play_circle_outlined),
    setKey: SettingBoxKey.preInitPlayer,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_fe782c5d'),
    leading: const Icon(Icons.preview_outlined),
    setKey: SettingBoxKey.showSeekPreview,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_37505b59'),
    leading: const Icon(Icons.pinch),
    setKey: SettingBoxKey.enableShrinkVideoSize,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_073b9b64'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_e7f0b14d'),
    leading: const Icon(Icons.rotate_90_degrees_ccw),
    setKey: SettingBoxKey.enablePinchRotate,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_9900ef9c'),
    leading: const Icon(MdiIcons.dragVariant),
    setKey: SettingBoxKey.enableDragSubtitle,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_0b93d693'),
    leading: const Icon(MdiIcons.motionPlayOutline),
    setKey: SettingBoxKey.showRelatedVideo,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4be08ec7'),
    leading: const Icon(Icons.expand_more),
    setKey: SettingBoxKey.alwaysExpandIntroPanel,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_eb7a2b53'),
    leading: const Icon(Icons.expand_more),
    setKey: SettingBoxKey.expandIntroPanelH,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4bf20ad5'),
    leading: const Icon(Icons.format_list_numbered_rtl_sharp),
    setKey: SettingBoxKey.horizontalSeasonPanel,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8f407666'),
    leading: const Icon(Icons.account_circle_outlined),
    setKey: SettingBoxKey.horizontalMemberPage,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3aed0bc0'),
    leading: const Icon(Icons.photo_outlined),
    setKey: SettingBoxKey.horizontalPreview,
    defaultVal: true,
    onChanged: (value) => ImageGridView.horizontalPreview = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_0455de01'),
    leading: const Icon(Icons.warning_amber_rounded),
    setKey: SettingBoxKey.showArgueMsg,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4f936c1f'),
    leading: const Icon(CustomIcons.view_headline_rotate_90),
    setKey: SettingBoxKey.showViewPoints,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_5e7f49d8'),
    leading: const Icon(Icons.local_parking),
    subtitle: tr('settings.continuePlayingPart.help'),
    setKey: SettingBoxKey.continuePlayingPart,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('settings.autoResumePart.title'),
    subtitle: tr('settings.autoResumePart.help'),
    leading: const Icon(Icons.skip_next_outlined),
    setKey: SettingBoxKey.autoResumePart,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_7a3a350f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_67def233'),
    leading: const Icon(MdiIcons.sort),
    setKey: SettingBoxKey.reverseFromFirst,
    defaultVal: true,
  ),
  if (PlatformUtils.isMobile)
    NormalModel(
      title: tr('pages.setting.models.play_settings.title_c82f4236'),
      leading: const Icon(Icons.volume_up),
      getSubtitle: () => tr(
        'pages.setting.models.play_settings.getsubtitle_20c4aaa1',
        [Pref.playerVolume.toStringAsFixed(0)],
      ),
      onTap: showPlayerVolumeDialog,
    )
  else
    NormalModel(
      title: tr('pages.setting.models.play_settings.title_218d9069'),
      leading: const Icon(Icons.volume_up),
      getSubtitle: () => tr(
        'pages.setting.models.play_settings.getsubtitle_9c00f7a7',
        [(Pref.maxVolume * 100).toStringAsFixed(0)],
      ),
      onTap: _showMaxVolumeDialog,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_1f99ec1a'),
    leading: const Icon(Icons.swap_horiz_outlined),
    setKey: SettingBoxKey.useRelativeSlide,
    defaultVal: false,
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.play_settings.title_af05f5cf'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_4ddb7151'),
    suffix: Pref.useRelativeSlide ? '%' : 's',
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
      [Pref.subtitlePreferenceV2.desc],
    ),
    onTap: _showSubtitleDialog,
  ),
  if (PlatformUtils.isDesktop)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_7bee9cf9'),
      leading: const Icon(Icons.pause_circle_outline),
      setKey: SettingBoxKey.pauseOnMinimize,
      defaultVal: false,
      onChanged: (value) => WindowController.instance.pauseOnMinimize = value,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_730ff3cf'),
    leading: const Icon(Icons.keyboard_alt_outlined),
    setKey: SettingBoxKey.keyboardControl,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_9f672dd9'),
    leading: const Icon(MdiIcons.medalOutline),
    setKey: SettingBoxKey.autoWearMedal,
    defaultVal: false,
  ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_4704a26c'),
    leading: const Icon(Icons.live_tv),
    value: () => Pref.superChatType,
    items: SuperChatType.values,
    onSelected: (value, setState) =>
        prefs.write(K.superChatType.to(value.index)).whenComplete(setState),
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_a94f98ff'),
    leading: const Icon(Icons.access_time_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_7e6d2cf2',
      [Pref.superChatTimeType.title],
    ),
    onTap: _showSuperChatTimeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_69db2199'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_7eb66bad'),
    leading: const Icon(Icons.open_in_full),
    onTap: (_, _) => nav.open(RouteId.fullscreenSetting),
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_3b550ba9'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_756cf606'),
    leading: const Icon(Icons.expand_outlined),
    setKey: SettingBoxKey.enableVerticalExpand,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_219e728f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_2c75e2ba'),
    leading: const Icon(Icons.fullscreen_outlined),
    setKey: SettingBoxKey.enableAutoEnter,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_4b62407f'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_aaaf93db'),
    leading: const Icon(Icons.fullscreen_exit_outlined),
    setKey: SettingBoxKey.enableAutoExit,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_1703ad21'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_13ac1f6a'),
    leading: const Icon(Icons.timer_outlined),
    setKey: SettingBoxKey.enableLongShowControl,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_5b3d8e94'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_a9d84892'),
    leading: const Icon(Icons.touch_app_outlined),
    setKey: SettingBoxKey.showControlsOnManualEpisodeChange,
    defaultVal: false,
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_7604d0b2'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_25d4771f'),
      leading: const Icon(Icons.motion_photos_pause_outlined),
      setKey: SettingBoxKey.continuePlayInBackground,
      defaultVal: false,
      onChanged: (value) {
        if (!value) {
          PlPlayerController.instance?.onAutoAudioOnlySettingChanged();
        }
      },
    ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_eaf01d14'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_68fd5d1f'),
      leading: const Icon(Icons.headphones_outlined),
      setKey: SettingBoxKey.autoAudioOnlyInBackground,
      defaultVal: false,
      onChanged: (value) {
        PlPlayerController.instance?.onAutoAudioOnlySettingChanged();
      },
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_001777b0'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_48a81a12'),
    leading: const Icon(Icons.picture_in_picture_alt_outlined),
    setKey: SettingBoxKey.enableInAppPip,
    defaultVal: false,
  ),
  if ((PlatformUtils.isAndroid && PiliAndroidHelper.isPipAvailable) ||
      (PlatformUtils.isIOS && IOSPipHelper.isAvailable))
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_355033c6'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_91b024a4'),
      leading: const Icon(Icons.picture_in_picture_outlined),
      setKey: SettingBoxKey.autoPiP,
      defaultVal: false,
      onChanged: PlatformUtils.isAndroid
          ? (val) {
              if (val && !videoPlayerServiceHandler!.enableBackgroundPlay) {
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
      setKey: SettingBoxKey.enableInAppPipToSystemPip,
      defaultVal: true,
    ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_4a321270'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_6a166174'),
      leading: const Icon(CustomIcons.dm_off),
      setKey: SettingBoxKey.pipNoDanmaku,
      defaultVal: false,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_8ac88e5c'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_368dcf3d'),
    leading: const Icon(Icons.swap_vert),
    setKey: SettingBoxKey.fullScreenGestureReverse,
    defaultVal: false,
  ),
  if (!Pref.hasFullscreenLayout || PlatformUtils.isDesktop)
    SwitchModel(
      title: Pref.hasFullscreenLayout
          ? tr('pages.setting.models.play_settings.title_d43593b4')
          : tr('pages.setting.models.play_settings.title_fe5ed233'),
      subtitle: Pref.hasFullscreenLayout
          ? tr('pages.setting.models.play_settings.subtitle_c2cdb415')
          : null,
      leading: const Icon(MdiIcons.dotsHorizontalCircleOutline),
      setKey: SettingBoxKey.showFSActionItem,
      defaultVal: true,
    ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_284f8b72'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2266b70f')
        : tr('pages.setting.models.play_settings.subtitle_5851c018'),
    leading: const Icon(Icons.people_outlined),
    setKey: SettingBoxKey.enableOnlineTotal,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_d33c6896'),
    subtitle: Pref.hasFullscreenLayout
        ? tr('pages.setting.models.play_settings.subtitle_2266b70f')
        : tr('pages.setting.models.play_settings.subtitle_9ffcb083'),
    leading: const Icon(CustomIcons.dm_on),
    setKey: SettingBoxKey.enableDmCount,
    defaultVal: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.play_settings.title_26dec83f'),
    leading: const Icon(Icons.open_with_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.play_settings.getsubtitle_2bdfaa6b',
      [Pref.fullScreenMode.desc],
    ),
    onTap: _showFullScreenModeDialog,
  ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_ec0fad19'),
    leading: const Icon(Icons.border_bottom_outlined),
    value: () => Pref.btmProgressBehavior,
    items: BtmProgressBehavior.values,
    onSelected: (value, setState) => prefs
        .write(K.btmProgressBehavior.to(value.index))
        .whenComplete(setState),
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.play_settings.title_d8076bb1'),
      subtitle: tr('pages.setting.models.play_settings.subtitle_a363bc77'),
      leading: const Icon(Icons.volume_up_outlined),
      setKey: SettingBoxKey.enableBackgroundPlay,
      defaultVal: true,
      onChanged: (value) =>
          videoPlayerServiceHandler!.enableBackgroundPlay = value,
    ),
  PopupModel(
    title: tr('pages.setting.models.play_settings.title_e4612e07'),
    leading: const Icon(Icons.repeat),
    value: () => Pref.playRepeat,
    items: PlayRepeat.values,
    onSelected: (value, setState) =>
        prefs.write(K.playRepeat.to(value)).whenComplete(setState),
  ),
  SwitchModel(
    title: tr('pages.setting.models.play_settings.title_aaba014c'),
    subtitle: tr('pages.setting.models.play_settings.subtitle_efc4e526'),
    leading: const Icon(Icons.video_settings_outlined),
    setKey: SettingBoxKey.tempPlayerConf,
    defaultVal: false,
  ),
];

Future<void> _showSubtitleDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<SubtitlePrefType>(
    context: context,
    builder: (context) => SelectDialog<SubtitlePrefType>(
      title: tr('pages.setting.models.play_settings.title_50848c3d'),
      value: Pref.subtitlePreferenceV2,
      values: SubtitlePrefType.values.map((e) => (e, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.subtitlePreferenceV2.to(res.index));
    setState();
  }
}

Future<void> _showSuperChatTimeDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<SuperChatTimeType>(
    context: context,
    builder: (context) => SelectDialog<SuperChatTimeType>(
      title: tr('pages.setting.models.play_settings.title_a94f98ff'),
      value: Pref.superChatTimeType,
      values: SuperChatTimeType.values.map((e) => (e, e.title)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.superChatTimeType.to(res.index));
    setState();
  }
}

Future<void> _showFullScreenModeDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<FullScreenMode>(
    context: context,
    builder: (context) => SelectDialog<FullScreenMode>(
      title: tr('pages.setting.models.play_settings.title_26dec83f'),
      value: Pref.fullScreenMode,
      values: FullScreenMode.values.map((e) => (e, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.fullScreenMode.to(res.index));
    setState();
  }
}

Future<void> _showAngleDegreesDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.play_settings.text_e4103971')),
      min: 10.0,
      max: 90.0,
      divisions: 90,
      precise: 0,
      value: Pref.angleDegrees.toDouble(),
      suffix: '°',
    ),
  );
  if (res != null) {
    await prefs.write(K.angleDegrees.to(res.toInt()));
    setState();
  }
}

Future<void> showPlayerVolumeDialog(
  BuildContext context,
  VoidCallback setState, {
  ValueChanged<double>? onChanged,
}) {
  if (Pref.enableAppVolume) {
    SmartDialog.showToast(
      tr('pages.setting.models.play_settings.showtoast_13ce8d5b'),
    );
    return Future.value();
  }
  return showVolumeDialog(
    context,
    title: Text(tr('pages.setting.models.play_settings.text_c82f4236')),
    value: Pref.playerVolume,
    onChanged: (value) =>
        prefs.write(K.playerVolume.to(value)).whenComplete(() {
          setState();
          onChanged?.call(value);
        }),
  );
}

Future<void> _showMaxVolumeDialog(BuildContext context, VoidCallback setState) {
  return showVolumeDialog(
    context,
    title: Text(tr('pages.setting.models.play_settings.text_218d9069')),
    value: Pref.maxVolume * 100,
    onChanged: (rawValue) {
      final maxVolume = (rawValue / 100).toPrecision(2);
      if (Pref.desktopVolume > maxVolume) {
        prefs.write(K.desktopVolume.to(maxVolume));
      }
      prefs.write(K.maxVolume.to(maxVolume)).whenComplete(setState);
    },
  );
}

const kMinVolume = 100.0;
const kMaxVolume = 300.0;

Future<void> showVolumeDialog(
  BuildContext context, {
  required Widget title,
  required double value,
  required ValueChanged<double> onChanged,
}) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: title,
      min: kMinVolume,
      max: kMaxVolume,
      divisions: 40,
      precise: 0,
      value: value,
      suffix: '%',
    ),
  );
  if (res != null) {
    onChanged(res);
  }
}

Future<void> _showSuperResolutionDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<SuperResolutionType>(
    context: context,
    builder: (context) => SelectDialog<SuperResolutionType>(
      title: tr('pages.setting.models.play_settings.title_909e8c29'),
      value: Pref.superResolutionType,
      values: SuperResolutionType.values.map((e) => (e, e.label)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.superResolutionType.to(res.index));
    setState();
  }
}
