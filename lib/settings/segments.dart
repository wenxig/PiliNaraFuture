import 'dart:ui';

import 'package:pilinarafuture/domain/rgb.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef SegmentRule = ({SegmentType type, Color color, SkipType skip});

/// One immutable snapshot for playback. Editors always read again when applying
/// a choice, so another surface can edit a different row while a menu is open.
extension SegmentPreferences on Settings {
  static const _defaultBlockSettings = {
    SegmentType.sponsor: SkipType.skipOnce,
    SegmentType.selfpromo: SkipType.skipOnce,
    SegmentType.exclusive_access: SkipType.skipManually,
    SegmentType.interaction: SkipType.showOnly,
    SegmentType.poi_highlight: SkipType.showOnly,
    SegmentType.intro: SkipType.skipManually,
    SegmentType.outro: SkipType.skipManually,
    SegmentType.preview: SkipType.showOnly,
    SegmentType.padding: SkipType.alwaysSkip,
    SegmentType.filler: SkipType.showOnly,
    SegmentType.music_offtopic: SkipType.skipManually,
    SegmentType.jumpscare: SkipType.showOnly,
  };

  String get blockServer {
    final server = stored(K.blockServer)
        ?.trim()
        .replaceFirst(RegExp(r'/+$'), '');
    // 旧版本的“重置”会把当时的默认地址写入设置。
    return switch (server) {
      null ||
      '' ||
      'https://www.bsbsb.top' ||
      'https://bsbsb.top' => HttpString.sponsorBlockBaseUrl,
      _ => server,
    };
  }

  Future<String> ensureBlockUserId() async {
    final current = stored(K.blockUserID);
    if (current != null && current.isNotEmpty) return current;
    final created = ClientIds.blockUserId();
    await write(K.blockUserID.to(created));
    return created;
  }

  List<SegmentRule> get segmentRules {
    final modes = stored(K.blockSettings);
    final colors = stored(K.blockColor);
    SkipType skip(SegmentType type) {
      if (modes == null) {
        return _defaultBlockSettings[type] ?? type.defaultSkipType;
      }
      // Preserve the legacy reset when the category layout is incompatible.
      if (modes.length > SegmentType.values.length) return SkipType.skipOnce;
      if (type.index >= modes.length) return type.defaultSkipType;
      return type.normalizeSkipType(SkipType.values[modes[type.index]]);
    }

    Color color(SegmentType type) {
      if (colors == null || type.index >= colors.length) return type.color;
      final raw = colors[type.index];
      final rgb = Rgb24.tryParse(raw)?.argb;
      return rgb == null ? type.color : Color(rgb);
    }

    return List<SegmentRule>.unmodifiable([
      for (final type in SegmentType.values)
        (type: type, color: color(type), skip: skip(type)),
    ]);
  }

  Future<void> setSegmentMode(SegmentType type, SkipType value) => write(
    K.blockSettings.to([
      for (final rule in segmentRules)
        (rule.type == type ? type.normalizeSkipType(value) : rule.skip).index,
    ]),
  );

  Future<void> setSegmentColor(SegmentType type, Color? value) => write(
    K.blockColor.to([
      for (final rule in segmentRules)
        Rgb24.fromArgb(
          (rule.type == type ? value ?? type.color : rule.color).toARGB32(),
        ).hex,
    ]),
  );
}
