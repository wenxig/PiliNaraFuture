import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart';
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/models/common/super_chat_time_type.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension ChatOverlaySettings on Settings {
  double get danmakuFontScaleFS =>
      (stored(K.danmakuFontScaleFS)?.toDouble() ?? (isMobile ? 1.2 : 1.7));

  DmChartSource get dmChartSource {
    if (contains(K.dmChartSource)) {
      return choice(K.dmChartSource, DmChartSource.disabled);
    }
    // Backward compatibility with the old boolean switch.
    return read(K.showDmChart)
        ? DmChartSource.officialFirst
        : DmChartSource.disabled;
  }

  DanmakuFontSyncMode get danmakuFontSyncMode =>
      choice(K.danmakuFontSyncMode, DanmakuFontSyncMode.global);

  Set<int> get danmakuBlockType => Set<int>.from(
    stored(K.danmakuBlockType) ?? const <int>[],
  );

  double get danmakuFontScale =>
      (stored(K.danmakuFontScale)?.toDouble() ?? (isMobile ? 1.0 : 1.4));

  double get danmakuStrokeWidth =>
      stored(K.danmakuStrokeWidth)?.toDouble() ?? 1.32;

  int get danmakuFontWeight =>
      (stored(K.danmakuFontWeight) ?? (isMobile ? 5 : 6));

  Future<void> saveDanmakuFilterEnabled(bool value) =>
      write(K.danmakuFilterEnabled.to(value));

  SuperChatType get superChatType =>
      choice(K.superChatType, SuperChatType.valid);

  SuperChatTimeType get superChatTimeType =>
      choice(K.superChatTimeType, SuperChatTimeType.whenPersist);
}
