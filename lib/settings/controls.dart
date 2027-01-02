import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension ControlSettings on Settings {
  FullScreenMode get fullScreenMode =>
      choice(K.fullScreenMode, FullScreenMode.auto);

  BtmProgressBehavior get btmProgressBehavior =>
      choice(K.btmProgressBehavior, BtmProgressBehavior.alwaysShow);

  SubtitlePrefType get subtitlePreferenceV2 =>
      choice(K.subtitlePreferenceV2, SubtitlePrefType.off);

  bool get hasFullscreenLayout => contains(K.fullscreenLayout);

  FullscreenLayout get fullscreenLayout {
    final raw = stored(K.fullscreenLayout);
    return FullscreenLayout.fromJson(
      raw,
      fallback: hasFullscreenLayout
          ? FullscreenLayout.defaults(isMobile: isMobile)
          : FullscreenLayout.legacy(
              isMobile: isMobile,
              showActions: read(K.showFSActionItem),
              showLock: read(K.showFsLockBtn),
              showScreenshot: read(K.showFsScreenshotBtn),
              lockOnRight: read(K.showFsLockBtnRight),
              showBattery: read(K.showBatteryLevel),
              showOnline: read(K.enableOnlineTotal),
              showDmCount: read(K.enableDmCount),
            ),
    );
  }

  Future<void> saveFullscreenLayout(FullscreenLayout layout) =>
      write(K.fullscreenLayout.to(layout.toJson()));
}
