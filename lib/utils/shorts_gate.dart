import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

/// Shorts 的设置项。
abstract final class ShortsGate {
  /// 「视频自动进入 Shorts」开关，改完即时生效，不用重启。
  ///
  /// **预设 = false**：保留以前的模式，视频照常打开普通详情页。
  /// 只有用户在「设置 → 播放器」中主动开启，才会自动切到 Shorts。
  /// 用户手动改过的值优先，不会被出厂设置覆盖。
  static bool get autoEnabled =>
      (GStorage.setting.get(SettingBoxKey.autoShortsMode) as bool?) ?? false;

  static void setAutoEnabled(bool v) {
    GStorage.setting.put(SettingBoxKey.autoShortsMode, v);
  }

  static ShortsBackgroundMode get backgroundMode {
    final index = GStorage.setting.get(SettingBoxKey.shortsBackgroundMode);
    if (index is! int ||
        index < 0 ||
        index >= ShortsBackgroundMode.values.length) {
      return ShortsBackgroundMode.blurredCover;
    }
    return ShortsBackgroundMode.values[index];
  }

  static Future<void> setBackgroundMode(ShortsBackgroundMode value) {
    return GStorage.setting.put(
      SettingBoxKey.shortsBackgroundMode,
      value.index,
    );
  }
}
