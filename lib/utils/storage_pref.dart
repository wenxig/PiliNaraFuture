import 'package:pilinarafuture/settings/settings.dart';
import 'dart:convert';

import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart'
    show deviceTouchSlop;
import 'package:pilinarafuture/common/widgets/pair.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/models/common/bar_hide_type.dart';
import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart';
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/common/dynamic/up_panel_position.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/models/common/follow_order_type.dart';
import 'package:pilinarafuture/models/common/member/tab_type.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models/common/super_chat_time_type.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/pages/setting/pages/fullscreen_sc.dart'
    show kFullScreenSCWidth;
import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart';
import 'package:pilinarafuture/plugin/pl_player/models/double_tap_seek_layout.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_layout.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/login_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart' show FlexSchemeVariant;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

/// 关键词过滤规则列表的匹配入口，语义等价于逐项独立匹配、命中任一。
extension RegExpListMatch on List<RegExp> {
  bool hasMatch(String input) {
    for (final rule in this) {
      if (rule.hasMatch(input)) return true;
    }
    return false;
  }
}

abstract final class Pref {
  static final Box _setting = GStorage.setting;
  static final Box _video = GStorage.video;
  static final Box _localCache = GStorage.localCache;

  static UserInfoData? get userInfoCache =>
      GStorage.userInfo.get('userInfoCache');

  static List<double> get dynamicDetailRatio => List<double>.from(
    _setting.get(
      SettingBoxKey.dynamicDetailRatio,
      defaultValue: const [60.0, 40.0],
    ),
  );

  static double? get videoPaneRatio {
    final value = _setting.get(SettingBoxKey.videoPaneRatio);
    return value is num && value.isFinite && value > 0 && value < 1
        ? value.toDouble()
        : null;
  }

  static Future<void> saveVideoPaneRatio(double? ratio) => ratio == null
      ? _setting.delete(SettingBoxKey.videoPaneRatio)
      : _setting.put(SettingBoxKey.videoPaneRatio, ratio);

  static Set<int> get blackMids {
    final data = _localCache.get(
      LocalCacheKey.blackMids,
      defaultValue: <int>{},
    );
    // 处理 JSON 导入时可能为 List 的情况
    if (data is List) {
      final set = data.whereType<int>().toSet();
      if (set.isNotEmpty) {
        _localCache.put(LocalCacheKey.blackMids, set);
      }
      return set;
    }
    return data is Set<int> ? data : <int>{};
  }

  static set blackMids(Set<int> blackMidsSet) =>
      _localCache.put(LocalCacheKey.blackMids, blackMidsSet);

  static Set<int> get dynamicsBlockedMids {
    final data = _localCache.get(
      LocalCacheKey.dynamicsBlockedMids,
      defaultValue: <int>{},
    );
    // 处理 JSON 导入时可能为 List 的情况
    if (data is List) {
      final set = data.whereType<int>().toSet();
      if (set.isNotEmpty) {
        _localCache.put(LocalCacheKey.dynamicsBlockedMids, set);
      }
      return set;
    }
    return data is Set<int> ? data : <int>{};
  }

  static set dynamicsBlockedMids(Set<int> blockedMidsSet) {
    _localCache.put(LocalCacheKey.dynamicsBlockedMids, blockedMidsSet);
  }

  static Map<int, String> get whitelistMids {
    final data = _localCache.get(LocalCacheKey.whitelistMids);

    if (data is Set) {
      final map = <int, String>{};
      for (final mid in data) {
        if (mid is int) {
          map[mid] = 'UID:$mid';
        }
      }
      _localCache.put(LocalCacheKey.whitelistMids, map);
      return map;
    }

    if (data is Map) {
      final map = <int, String>{};
      for (final entry in data.entries) {
        final key = entry.key;
        final value = entry.value;

        int? uid;
        if (key is int) {
          uid = key;
        } else if (key is String) {
          uid = int.tryParse(key);
        }

        if (uid != null && value is String) {
          map[uid] = value;
        }
      }

      if (map.isNotEmpty && data.keys.first is! int) {
        _localCache.put(LocalCacheKey.whitelistMids, map);
      }

      return map;
    }

    return <int, String>{};
  }

  static set whitelistMids(Map<int, String> whitelistMidsMap) {
    _localCache.put(LocalCacheKey.whitelistMids, whitelistMidsMap);
  }

  static Map<int, String> get recommendBlockedMids {
    final data = _localCache.get(LocalCacheKey.recommendBlockedMids);

    // 向后兼容：如果是旧的 Set<int> 格式，转换为 Map<int, String>
    if (data is Set) {
      final map = <int, String>{};
      for (final mid in data) {
        if (mid is int) {
          map[mid] = 'UID:$mid'; // 旧数据使用默认名称
        }
      }
      // 自动迁移数据
      _localCache.put(LocalCacheKey.recommendBlockedMids, map);
      return map;
    }

    // 如果是新格式 Map，需要处理 key 可能是 String 的情况（JSON 导入）
    if (data is Map) {
      final map = <int, String>{};
      for (final entry in data.entries) {
        final key = entry.key;
        final value = entry.value;

        // 处理 key：可能是 int 或 String（JSON 导入时）
        int? uid;
        if (key is int) {
          uid = key;
        } else if (key is String) {
          uid = int.tryParse(key);
        }

        // 处理 value：确保是 String
        if (uid != null && value is String) {
          map[uid] = value;
        }
      }

      // 如果经过转换，保存标准格式
      if (map.isNotEmpty && data.keys.first is! int) {
        _localCache.put(LocalCacheKey.recommendBlockedMids, map);
      }

      return map;
    }

    // 默认返回空 Map
    return <int, String>{};
  }

  static set recommendBlockedMids(Map<int, String> blockedMidsMap) {
    _localCache.put(LocalCacheKey.recommendBlockedMids, blockedMidsMap);
  }

  static Map<int, String> get replyBlockedMids {
    final data = _localCache.get(LocalCacheKey.replyBlockedMids);

    if (data is Set) {
      final map = <int, String>{};
      for (final mid in data) {
        if (mid is int) {
          map[mid] = 'UID:$mid';
        }
      }
      _localCache.put(LocalCacheKey.replyBlockedMids, map);
      return map;
    }

    if (data is Map) {
      final map = <int, String>{};
      for (final entry in data.entries) {
        final key = entry.key;
        final value = entry.value;
        int? uid;
        if (key is int) {
          uid = key;
        } else if (key is String) {
          uid = int.tryParse(key);
        }
        if (uid != null && value is String) {
          map[uid] = value;
        }
      }
      if (map.isNotEmpty && data.keys.first is! int) {
        _localCache.put(LocalCacheKey.replyBlockedMids, map);
      }
      return map;
    }

    return <int, String>{};
  }

  static set replyBlockedMids(Map<int, String> blockedMidsMap) {
    _localCache.put(LocalCacheKey.replyBlockedMids, blockedMidsMap);
  }

  static Map<int, String> get remarkMids {
    final data = _localCache.get(LocalCacheKey.remarkMids);
    if (data is Map) {
      final map = <int, String>{};
      for (final entry in data.entries) {
        final key = entry.key;
        final value = entry.value;
        int? uid;
        if (key is int) {
          uid = key;
        } else if (key is String) {
          uid = int.tryParse(key);
        }
        if (uid != null && value is String) {
          map[uid] = value;
        }
      }
      if (map.isNotEmpty && data.keys.first is! int) {
        _localCache.put(LocalCacheKey.remarkMids, map);
      }
      return map;
    }
    return <int, String>{};
  }

  static set remarkMids(Map<int, String> v) =>
      _localCache.put(LocalCacheKey.remarkMids, v);

  static RuleFilter get danmakuFilterRule => _localCache.get(
    LocalCacheKey.danmakuFilterRules,
    defaultValue: RuleFilter.empty(),
  );

  static void setBlackMid(int mid) => _localCache.put(
    LocalCacheKey.blackMids,
    GlobalData().blackMids..add(mid),
  );

  static void removeBlackMid(int mid) => _localCache.put(
    LocalCacheKey.blackMids,
    GlobalData().blackMids..remove(mid),
  );

  static MemberTabType get memberTab =>
      MemberTabType.values[_setting.get(
        SettingBoxKey.memberTab,
        defaultValue: 0,
      )];

  static int get _themeTypeInt => _setting.get(
    SettingBoxKey.themeMode,
    defaultValue: ThemeType.system.index,
  );

  static ThemeType get themeType => ThemeType.values[_themeTypeInt];

  static ThemeMode get themeMode => switch (_themeTypeInt) {
    0 => ThemeMode.light,
    1 => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static List<double> get springDescription => List<double>.from(
    _setting.get(SettingBoxKey.springDescription) ??
        // duration: 0.3, bounce: 0.0
        const [1.0, 438.64908449286037, 41.88790204786391],
  );
  //   [0.5, 100.0, 2.2 * math.sqrt(50)], // [mass, stiffness, damping]

  static List<double> get speedList => List<double>.from(
    _video.get(
      VideoBoxKey.speedsList,
      defaultValue: const [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0],
    ),
  );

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

  static List<Pair<SegmentType, SkipType>> get blockSettings {
    final list = _setting.get(SettingBoxKey.blockSettings) as List?;
    if (list == null) {
      return [
        for (final item in SegmentType.values)
          Pair(first: item, second: _defaultBlockSettings[item] ?? .skipOnce),
      ];
    }
    if (list.length > SegmentType.values.length) {
      return SegmentType.values
          .map((i) => Pair(first: i, second: SkipType.skipOnce))
          .toList();
    }
    return SegmentType.values
        .map(
          (item) => Pair<SegmentType, SkipType>(
            first: item,
            second: item.index < list.length
                ? .values[list[item.index]]
                : .skipOnce,
          ),
        )
        .toList();
  }

  static List<Color> get blockColor {
    final list = _setting.get(SettingBoxKey.blockColor) as List?;
    if (list == null || list.length != SegmentType.values.length) {
      return SegmentType.values.map((i) => i.color).toList();
    }
    return SegmentType.values.map((item) {
      final String e = list[item.index];
      final color = e.isNotEmpty ? int.tryParse('FF$e', radix: 16) : null;
      return color != null ? Color(color) : item.color;
    }).toList();
  }

  static bool get feedBackEnable => prefs.read(K.feedBackEnable);

  static int get picQuality =>
      _setting.get(SettingBoxKey.defaultPicQa, defaultValue: 10);

  static DynamicBadgeMode get dynamicBadgeType =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.dynamicBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static DynamicBadgeMode get msgBadgeMode =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.msgBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static Set<MsgUnReadType> get msgUnReadTypeV2 =>
      (_setting.get(SettingBoxKey.msgUnReadTypeV2) as List?)
          ?.map((index) => MsgUnReadType.values[index])
          .toSet() ??
      MsgUnReadType.values.toSet();

  static NavigationBarType get defaultHomePage =>
      NavigationBarType.values[defaultHomePageIndex];

  static int get defaultHomePageIndex => _setting.get(
    SettingBoxKey.defaultHomePage,
    defaultValue: NavigationBarType.home.index,
  );

  static int get previewQ =>
      _setting.get(SettingBoxKey.previewQuality, defaultValue: 100);

  static double get smallCardWidth =>
      _setting.get(SettingBoxKey.smallCardWidth, defaultValue: 240.0);

  static double get recommendCardWidth =>
      _setting.get(SettingBoxKey.recommendCardWidth, defaultValue: 240.0);

  static UpPanelPosition get upPanelPosition =>
      UpPanelPosition.values[_setting.get(
        SettingBoxKey.upPanelPosition,
        defaultValue: UpPanelPosition.leftFixed.index,
      )];

  static FullScreenMode get fullScreenMode =>
      FullScreenMode.values[_setting.get(
        SettingBoxKey.fullScreenMode,
        defaultValue: FullScreenMode.auto.index,
      )];

  static BtmProgressBehavior get btmProgressBehavior =>
      BtmProgressBehavior.values[_setting.get(
        SettingBoxKey.btmProgressBehavior,
        defaultValue: BtmProgressBehavior.alwaysShow.index,
      )];

  static SubtitlePrefType get subtitlePreferenceV2 =>
      SubtitlePrefType.values[_setting.get(
        SettingBoxKey.subtitlePreferenceV2,
        defaultValue: SubtitlePrefType.off.index,
      )];

  static bool get useRelativeSlide => prefs.read(K.useRelativeSlide);

  static int get sliderDuration =>
      _setting.get(SettingBoxKey.sliderDuration, defaultValue: 90);

  static int get defaultVideoQa => _setting.get(
    SettingBoxKey.defaultVideoQa,
    defaultValue: VideoQuality.super8k.code,
  );

  static int get defaultVideoQaCellular => _setting.get(
    SettingBoxKey.defaultVideoQaCellular,
    defaultValue: VideoQuality.high1080.code,
  );

  /// 半屏默认画质。null = 跟随全屏默认画质
  static int? get defaultVideoQaHalfScreen {
    final val = _setting.get(SettingBoxKey.defaultVideoQaHalfScreen);
    if (val == null || val == -1) return null;
    return val as int;
  }

  /// 播放时屏蔽的画质，全局生效，WiFi 与蜂窝共用
  static Set<int> get blockedVideoQualities {
    final quality = _setting.get(SettingBoxKey.blockedVideoQualities);
    if (quality is List) {
      return quality.whereType<int>().toSet();
    }
    return const {};
  }

  static int get defaultAudioQa => _setting.get(
    SettingBoxKey.defaultAudioQa,
    defaultValue: AudioQuality.hiRes.code,
  );

  static int get defaultAudioQaCellular => _setting.get(
    SettingBoxKey.defaultAudioQaCellular,
    defaultValue: AudioQuality.k192.code,
  );

  static List<VideoDecodeFormatType> get preferCodecs {
    final codecs = _setting.get(SettingBoxKey.preferCodecs);
    if (codecs is List) {
      return codecs.map((i) => VideoDecodeFormatType.values.byName(i)).toList();
    }
    return const <VideoDecodeFormatType>[.AVC, .AV1];
  }

  static List<VideoDecodeFormatType> get preferCodecsCellular {
    final codecs = _setting.get(SettingBoxKey.preferCodecsCellular);
    if (codecs is List) {
      return codecs.map((i) => VideoDecodeFormatType.values.byName(i)).toList();
    }
    return preferCodecs;
  }

  static String get hardwareDecoding => _setting.get(
    SettingBoxKey.hardwareDecoding,
    defaultValue: HwDecType.kHwdec,
  );

  static String get videoSync =>
      _setting.get(SettingBoxKey.videoSync, defaultValue: 'display-resample');

  static String get autosync => _setting.get(
    SettingBoxKey.autosync,
    defaultValue: PlatformUtils.isAndroid ? '30' : '0',
  );

  static CDNService get defaultCDNService {
    if (_setting.get(SettingBoxKey.CDNService) case final String cdnName) {
      return CDNService.values.byName(cdnName);
    }
    return CDNService.backupUrl;
  }

  static String? get customCDNUrl {
    final value = _setting.get(SettingBoxKey.customCDNUrl);
    return value is String && value.isNotEmpty ? value : null;
  }

  static String get banWordForRecommend =>
      _setting.get(SettingBoxKey.banWordForRecommend, defaultValue: '');

  static String get banWordForRecommendUpName =>
      _setting.get(SettingBoxKey.banWordForRecommendUpName, defaultValue: '');

  static String get banWordForReply =>
      _setting.get(SettingBoxKey.banWordForReply, defaultValue: '');

  static String get banWordForReplyUpName =>
      _setting.get(SettingBoxKey.banWordForReplyUpName, defaultValue: '');

  static String get banWordForZone =>
      _setting.get(SettingBoxKey.banWordForZone, defaultValue: '');

  static List<RcmdSource> get rcmdSources {
    final stored = _setting.get(SettingBoxKey.rcmdSources);
    if (stored is List) {
      final sources = <RcmdSource>[];
      for (final name in stored) {
        final source = RcmdSource.values
            .where((e) => e.name == name)
            .firstOrNull;
        if (source != null && !sources.contains(source)) sources.add(source);
      }
      if (sources.isNotEmpty) return sources;
    }
    // 本地旧模式的 2 是 App+Web，上游旧来源的 2 是 PC。
    switch (_setting.get(SettingBoxKey.rcmdMode)) {
      case 0:
        return [RcmdSource.app];
      case 1:
        return [RcmdSource.web];
      case 2:
        return [RcmdSource.app, RcmdSource.web];
    }
    final legacy = _setting.get(SettingBoxKey.rcmdSource);
    if (legacy is int && legacy >= 0 && legacy < RcmdSource.values.length) {
      return [RcmdSource.values[legacy]];
    }
    if (_setting.get(SettingBoxKey.appRcmd) case final bool legacyApp) {
      return [legacyApp ? RcmdSource.app : RcmdSource.web];
    }
    return [RcmdSource.app, RcmdSource.web, RcmdSource.desktop];
  }

  static Future<void> setRcmdSources(List<RcmdSource> sources) async {
    if (sources.isEmpty) return;
    await _setting.put(
      SettingBoxKey.rcmdSources,
      sources.map((e) => e.name).toSet().toList(),
    );
  }

  static bool get removeBlockedRcmd => prefs.read(K.removeBlockedRcmd);

  static const bangumiRegions = {
    'cn': '中国大陆',
    'hk': '香港',
    'tw': '台湾',
    'th': '泰国/东南亚',
  };

  static bool get bangumiRoamingEnabled => prefs.read(K.bangumiRoamingEnabled);

  static Map<String, String> get bangumiRegionServers {
    final saved = _setting.get(SettingBoxKey.bangumiRegionServers);
    if (saved is Map) {
      return {
        for (final area in bangumiRegions.keys)
          if (saved[area] case final String address when address.isNotEmpty)
            area: address,
      };
    }
    return {bangumiAppArea: bangumiAppUrl};
  }

  static CDNService? get bangumiUpos {
    final name = _setting.get(SettingBoxKey.bangumiUpos);
    return CDNService.values.where((service) => service.name == name).firstOrNull;
  }

  static bool get bangumiUposForAll => prefs.read(K.bangumiUposForAll);

  static const defaultBangumiAppUrl = 'https://bili.nepnep.moe';
  static String get bangumiAppUrl =>
      _setting.get(SettingBoxKey.bangumiAppUrl, defaultValue: defaultBangumiAppUrl);
  static bool get bangumiAppAuth => prefs.read(K.bangumiAppAuth);
  static String get bangumiAppArea =>
      _setting.get(SettingBoxKey.bangumiAppArea, defaultValue: 'tw');
  static String get bangumiSearchUrl =>
      _setting.get(SettingBoxKey.bangumiSearchUrl, defaultValue: '');
  static String get bangumiRoamingUrl =>
      _setting.get(SettingBoxKey.bangumiRoamingUrl, defaultValue: '');
  static int get rcmdLoadLimit {
    final value = _setting.get(SettingBoxKey.rcmdLoadLimit);
    return value is int && value > 0 ? value : 0;
  }

  static Future<void> setRcmdLoadLimit(int value) =>
      _setting.put(SettingBoxKey.rcmdLoadLimit, value > 0 ? value : 0);

  static String get systemProxyHost =>
      _setting.get(SettingBoxKey.systemProxyHost, defaultValue: '');

  static String get systemProxyPort =>
      _setting.get(SettingBoxKey.systemProxyPort, defaultValue: '');

  static DynamicsTabType get defaultDynamicType =>
      DynamicsTabType.values[defaultDynamicTypeIndex];

  static int get defaultDynamicTypeIndex => _setting.get(
    SettingBoxKey.defaultDynamicType,
    defaultValue: DynamicsTabType.all.index,
  );

  static bool get showDynInteraction => prefs.read(K.showDynInteraction);

  static double get blockLimit =>
      _setting.get(SettingBoxKey.blockLimit, defaultValue: 0.0);

  static double get refreshDisplacement => _setting.get(
    SettingBoxKey.refreshDisplacement,
    defaultValue: PlatformUtils.isMobile ? 20.0 : 40.0,
  );

  static String get blockUserID {
    String? blockUserID = _setting.get(SettingBoxKey.blockUserID);
    if (blockUserID == null || blockUserID.isEmpty) {
      blockUserID = Digest(
        List.generate(16, (_) => Utils.random.nextInt(256)),
      ).toString();
      _setting.put(SettingBoxKey.blockUserID, blockUserID);
    }
    return blockUserID;
  }

  static bool get blockToast => prefs.read(K.blockToast);

  static bool get blockSkipWhenSeekIntoSegment => prefs.read(K.blockSkipWhenSeekIntoSegment);

  static String get blockServer {
    final stored = _setting.get(SettingBoxKey.blockServer) as String?;
    final server = stored?.trim().replaceFirst(RegExp(r'/+$'), '');
    // 旧版本的“重置”会把当时的默认地址写入设置。
    return switch (server) {
      null ||
      '' ||
      'https://www.bsbsb.top' ||
      'https://bsbsb.top' => HttpString.sponsorBlockBaseUrl,
      _ => server,
    };
  }

  static bool get blockTrack =>
      _setting.get(SettingBoxKey.blockTrack, defaultValue: !kDebugMode);

  static bool get checkDynamic => prefs.read(K.checkDynamic);

  static int get dynamicPeriod =>
      _setting.get(SettingBoxKey.dynamicPeriod, defaultValue: 5);

  static FlexSchemeVariant get schemeVariant =>
      FlexSchemeVariant.values[_setting.get(
        SettingBoxKey.schemeVariant,
        defaultValue: FlexSchemeVariant.material3Legacy.index,
      )];

  static double get danmakuFontScaleFS => _setting.get(
    SettingBoxKey.danmakuFontScaleFS,
    defaultValue: PlatformUtils.isMobile ? 1.2 : 1.7,
  );

  static bool get danmakuMassiveMode => prefs.read(K.danmakuMassiveMode);

  static bool get danmakuFixedV => prefs.read(K.danmakuFixedV);

  static bool get danmakuStatic2Scroll => prefs.read(K.danmakuStatic2Scroll);

  static double get subtitleFontScale =>
      _setting.get(SettingBoxKey.subtitleFontScale, defaultValue: 1.0);

  static double get subtitleFontScaleFS =>
      _setting.get(SettingBoxKey.subtitleFontScaleFS, defaultValue: 1.5);

  static bool get showViewPoints => prefs.read(K.showViewPoints);

  static bool get showViewPointsOverlay => prefs.read(K.showViewPointsOverlay);

  static bool get showRelatedVideo => prefs.read(K.showRelatedVideo);

  static bool get showVideoReply => prefs.read(K.showVideoReply);

  static bool get showBangumiReply => prefs.read(K.showBangumiReply);

  static bool get alwaysExpandIntroPanel => prefs.read(K.alwaysExpandIntroPanel);

  static bool get expandIntroPanelH => prefs.read(K.expandIntroPanelH);

  static bool get horizontalSeasonPanel => prefs.read(K.horizontalSeasonPanel);

  static bool get horizontalMemberPage => prefs.read(K.horizontalMemberPage);

  static int? get replyLengthLimit {
    int length = _setting.get(SettingBoxKey.replyLengthLimit, defaultValue: 6);
    if (length <= 0) {
      return null;
    }
    return length;
  }

  static int get defaultPicQa =>
      _setting.get(SettingBoxKey.defaultPicQa, defaultValue: 10);

  static double get danmakuLineHeight =>
      _setting.get(SettingBoxKey.danmakuLineHeight, defaultValue: 1.6);

  static bool get showArgueMsg => prefs.read(K.showArgueMsg);

  static bool get reverseFromFirst => prefs.read(K.reverseFromFirst);

  static int get subtitlePaddingH =>
      _setting.get(SettingBoxKey.subtitlePaddingH, defaultValue: 24);

  static int get subtitlePaddingB =>
      _setting.get(SettingBoxKey.subtitlePaddingB, defaultValue: 24);

  static double get subtitleBgOpacity =>
      _setting.get(SettingBoxKey.subtitleBgOpacity, defaultValue: 0.67);

  static double get subtitleStrokeWidth =>
      _setting.get(SettingBoxKey.subtitleStrokeWidth, defaultValue: 2.0);

  static int get subtitleFontWeight =>
      _setting.get(SettingBoxKey.subtitleFontWeight, defaultValue: 5);

  // 副字幕默认小一号(80%/全屏120%),其余默认同主字幕
  static double get subtitleSecondaryFontScale =>
      _setting.get(SettingBoxKey.subtitleSecondaryFontScale, defaultValue: 0.8);

  static double get subtitleSecondaryFontScaleFS => _setting.get(
    SettingBoxKey.subtitleSecondaryFontScaleFS,
    defaultValue: 1.1,
  );

  static double get subtitleSecondaryBgOpacity => _setting.get(
    SettingBoxKey.subtitleSecondaryBgOpacity,
    defaultValue: 0.67,
  );

  static double get subtitleSecondaryStrokeWidth => _setting.get(
    SettingBoxKey.subtitleSecondaryStrokeWidth,
    defaultValue: 2.0,
  );

  static int get subtitleSecondaryFontWeight =>
      _setting.get(SettingBoxKey.subtitleSecondaryFontWeight, defaultValue: 5);

  static double get subtitleSecondarySpacing => _setting.get(
    SettingBoxKey.subtitleSecondarySpacing,
    defaultValue: 4.0,
  );

  static bool get badCertificateCallback => prefs.read(K.badCertificateCallback);

  static bool get continuePlayingPart => prefs.read(K.continuePlayingPart);

  static bool get cdnSpeedTest => prefs.read(K.cdnSpeedTest);

  static bool get enableThreadRipper => prefs.read(K.enableThreadRipper);

  static set enableThreadRipper(bool value) =>
      _setting.put(SettingBoxKey.enableThreadRipper, value);

  /// 线程撕裂者屏蔽 PCDN：默认开启（PCDN 边缘/直连地址不参与竞速）
  static bool get threadRipperBlockPcdn => prefs.read(K.threadRipperBlockPcdn);

  static set threadRipperBlockPcdn(bool value) =>
      _setting.put(SettingBoxKey.threadRipperBlockPcdn, value);

  static bool get autoUpdate => prefs.read(K.autoUpdate);

  static String get skipVersion =>
      _setting.get(SettingBoxKey.skipVersion, defaultValue: '');

  // 上次完整更新检查的 release 标识，用于 release 未变化时跳过 manifest 下载
  static String get updateCheckTag =>
      _setting.get(SettingBoxKey.updateCheckTag, defaultValue: '');

  static set updateCheckTag(String value) =>
      _setting.put(SettingBoxKey.updateCheckTag, value);

  static int get updateCheckLocalVersionCode =>
      _setting.get(SettingBoxKey.updateCheckLocalVersionCode, defaultValue: 0);

  static set updateCheckLocalVersionCode(int value) =>
      _setting.put(SettingBoxKey.updateCheckLocalVersionCode, value);

  static int get updateCheckRemoteVersionCode =>
      _setting.get(SettingBoxKey.updateCheckRemoteVersionCode, defaultValue: 0);

  static set updateCheckRemoteVersionCode(int value) =>
      _setting.put(SettingBoxKey.updateCheckRemoteVersionCode, value);

  static bool get horizontalPreview => prefs.read(K.horizontalPreview);

  static bool get openInBrowser => prefs.read(K.openInBrowser);

  /// 容器兼容：外部链接一律用应用内网页（LiveContainer / SideStore 适用）
  static bool get savedRcmdTip => prefs.read(K.savedRcmdTip);

  static bool get showVipDanmaku => prefs.read(K.showVipDanmaku);

  static bool get mergeDanmaku => prefs.read(K.mergeDanmaku);

  static int get mergeDanmakuWindowSeconds =>
      _setting.get(SettingBoxKey.mergeDanmakuWindowSeconds, defaultValue: 20);

  static int get mergeDanmakuMaxDistance =>
      _setting.get(SettingBoxKey.mergeDanmakuMaxDistance, defaultValue: 5);

  static int get mergeDanmakuMaxCosine =>
      _setting.get(SettingBoxKey.mergeDanmakuMaxCosine, defaultValue: 45);

  static int get mergeDanmakuRepresentativePercent => _setting.get(
    SettingBoxKey.mergeDanmakuRepresentativePercent,
    defaultValue: 20,
  );

  static bool get mergeDanmakuUsePinyin => prefs.read(K.mergeDanmakuUsePinyin);

  static bool get mergeDanmakuCrossMode => prefs.read(K.mergeDanmakuCrossMode);

  static bool get mergeDanmakuSkipSubtitle => prefs.read(K.mergeDanmakuSkipSubtitle);

  static bool get mergeDanmakuSkipAdvanced => prefs.read(K.mergeDanmakuSkipAdvanced);

  static bool get mergeDanmakuSkipBottom => prefs.read(K.mergeDanmakuSkipBottom);

  static int get mergeDanmakuMarkPosition =>
      _setting.get(SettingBoxKey.mergeDanmakuMarkPosition, defaultValue: 2);

  static int get mergeDanmakuMarkThreshold =>
      _setting.get(SettingBoxKey.mergeDanmakuMarkThreshold, defaultValue: 1);

  static bool get danmakuEnlarge => prefs.read(K.danmakuEnlarge);

  static int get danmakuEnlargeThreshold =>
      _setting.get(SettingBoxKey.danmakuEnlargeThreshold, defaultValue: 7);

  static int get danmakuEnlargeLogBase =>
      _setting.get(SettingBoxKey.danmakuEnlargeLogBase, defaultValue: 7);

  static bool get showHotRcmd => prefs.read(K.showHotRcmd);

  static bool get mixWithOthers => prefs.read(K.mixWithOthers);

  static String get audioNormalization =>
      _setting.get(SettingBoxKey.audioNormalization, defaultValue: 'bewly');

  static String get lastEnabledAudioNormalization {
    final val = _setting.get(
      SettingBoxKey.lastEnabledAudioNormalization,
      defaultValue: 'bewly',
    );
    return (val is String && val.isNotEmpty && val != '0') ? val : 'bewly';
  }

  static String get fallbackNormalization =>
      _setting.get(SettingBoxKey.fallbackNormalization, defaultValue: '0');

  static int get loudnessTarget =>
      (_setting.get(SettingBoxKey.loudnessTarget, defaultValue: -18) as num)
          .round()
          .clamp(-24, -14);

  static int get loudnessStrength =>
      (_setting.get(SettingBoxKey.loudnessStrength, defaultValue: 75) as num)
          .round()
          .clamp(0, 100);

  static bool get showPlayerLoudnessBtn => prefs.read(K.showPlayerLoudnessBtn);

  static SuperResolutionType get superResolutionType {
    SuperResolutionType? superResolutionType;
    final index = _setting.get(SettingBoxKey.superResolutionType);
    if (index != null) {
      superResolutionType = SuperResolutionType.values.elementAtOrNull(index);
    }
    return superResolutionType ?? SuperResolutionType.disable;
  }

  static bool get preInitPlayer => prefs.read(K.preInitPlayer);

  /// 低栏（底部标签栏）为默认
  static bool get mainTabBarView => prefs.read(K.mainTabBarView);

  static bool get searchSuggestion => prefs.read(K.searchSuggestion);

  static bool get showDecorate => prefs.read(K.showDecorate);

  static bool get showMedal => prefs.read(K.showMedal);

  static bool get showCacheBtn => prefs.read(K.showCacheBtn);

  static bool get showRcmdReason => prefs.read(K.showRcmdReason);

  static bool get enableLivePhoto => prefs.read(K.enableLivePhoto);

  static bool get showSeekPreview => prefs.read(K.showSeekPreview);

  static DmChartSource get dmChartSource {
    final index = _setting.get(SettingBoxKey.dmChartSource);
    if (index is int) {
      return DmChartSource.values.elementAtOrNull(index) ??
          DmChartSource.disabled;
    }
    // Backward compatibility with the old boolean switch.
    return showDmChart ? DmChartSource.officialFirst : DmChartSource.disabled;
  }

  static bool get showDmChart => prefs.read(K.showDmChart);

  static bool get enableCommAntifraud => prefs.read(K.enableCommAntifraud);

  static bool get biliSendCommAntifraud =>
      PlatformUtils.isAndroid &&
      _setting.get(SettingBoxKey.biliSendCommAntifraud, defaultValue: false);

  static bool get enableCreateDynAntifraud => prefs.read(K.enableCreateDynAntifraud);

  static bool get coinWithLike => prefs.read(K.coinWithLike);

  static bool get isPureBlackTheme => prefs.read(K.isPureBlackTheme);

  static bool get antiGoodsDyn => prefs.read(K.antiGoodsDyn);

  static bool get removeBlockedDyn => prefs.read(K.removeBlockedDyn);

  static bool get removeOnlyFansVideoDyn => prefs.read(K.removeOnlyFansVideoDyn);

  static bool get removeDynVideoDyn => prefs.read(K.removeDynVideoDyn);

  static bool get antiGoodsReply => prefs.read(K.antiGoodsReply);

  static int get replyMinLevel =>
      _setting.get(SettingBoxKey.replyMinLevel, defaultValue: 0);

  static set replyMinLevel(int v) =>
      _setting.put(SettingBoxKey.replyMinLevel, v);

  static bool get keepUpOwnerReply => prefs.read(K.keepUpOwnerReply);

  static bool get keepUpTopReply => prefs.read(K.keepUpTopReply);

  static bool get keepUpLikeReply => prefs.read(K.keepUpLikeReply);

  static bool get keepUpReplyReply => prefs.read(K.keepUpReplyReply);

  static bool get expandDynLivePanel => prefs.read(K.expandDynLivePanel);

  static bool get slideDismissReplyPage => _setting.get(
    SettingBoxKey.slideDismissReplyPage,
    defaultValue: PlatformUtils.isIOS,
  );

  static bool get showFSActionItem => prefs.read(K.showFSActionItem);

  static bool get hasFullscreenLayout =>
      _setting.containsKey(SettingBoxKey.fullscreenLayout);

  static FullscreenLayout get fullscreenLayout {
    final legacy = FullscreenLayout.legacy(
      isMobile: PlatformUtils.isMobile,
      showActions: showFSActionItem,
      showLock: showFsLockBtn,
      showScreenshot: showFsScreenshotBtn,
      lockOnRight: showFsLockBtnRight,
      showBattery: showBatteryLevel,
      showOnline: enableOnlineTotal,
      showDmCount: enableDmCount,
    );
    return FullscreenLayout.fromJson(
      _setting.get(SettingBoxKey.fullscreenLayout),
      fallback: hasFullscreenLayout
          ? FullscreenLayout.defaults(isMobile: PlatformUtils.isMobile)
          : legacy,
    );
  }

  static Future<void> saveFullscreenLayout(FullscreenLayout layout) =>
      _setting.put(SettingBoxKey.fullscreenLayout, layout.toJson());

  static bool get enableShrinkVideoSize => prefs.read(K.enableShrinkVideoSize);

  static bool get enablePinchRotate => prefs.read(K.enablePinchRotate);

  static bool get showDynActionBar => prefs.read(K.showDynActionBar);

  static bool get darkVideoPage => prefs.read(K.darkVideoPage);

  static bool get enableSlideVolumeBrightness => prefs.read(K.enableSlideVolumeBrightness);

  static bool get enableScrollVolume => prefs.read(K.enableScrollVolume);

  static bool get enableSlideFS => prefs.read(K.enableSlideFS);

  static int get retryCount =>
      _setting.get(SettingBoxKey.retryCount, defaultValue: 2);

  static int get retryDelay =>
      _setting.get(SettingBoxKey.retryDelay, defaultValue: 500);

  static int get liveQuality => _setting.get(
    SettingBoxKey.liveQuality,
    defaultValue: LiveQuality.origin.code,
  );

  static int get liveQualityCellular => _setting.get(
    SettingBoxKey.liveQualityCellular,
    defaultValue: LiveQuality.superHD.code,
  );

  static FontWeight get appFontWeight {
    // TODO: remove next 2 version
    const appFontWeightV1 = 'appFontWeight';
    final int? valV1 = _setting.get(appFontWeightV1);
    if (valV1 != null) {
      _setting.delete(appFontWeightV1);
      if (valV1 == -1) {
        return .normal;
      } else {
        _setting.put(SettingBoxKey.appFontWeightV2, valV1);
        return .values[valV1];
      }
    }

    final int? val = _setting.get(SettingBoxKey.appFontWeightV2);
    if (val == null) {
      return .normal;
    }
    return .values[val];
  }

  static String? get customFontPath =>
      _setting.get(SettingBoxKey.customFontPath);

  static String? get customFontFamily {
    final value = _setting.get(
      SettingBoxKey.customFontFamily,
      defaultValue: '',
    );
    return value is String && value.isNotEmpty ? value : null;
  }

  static String? get customFontName {
    final value = _setting.get(SettingBoxKey.customFontName, defaultValue: '');
    return value is String && value.isNotEmpty ? value : null;
  }

  static DanmakuFontSyncMode get danmakuFontSyncMode =>
      DanmakuFontSyncMode.values[_setting.get(
        SettingBoxKey.danmakuFontSyncMode,
        defaultValue: DanmakuFontSyncMode.global.index,
      )];

  static bool get enableCustomDanmakuFont => prefs.read(K.enableCustomDanmakuFont);

  static String? get customDanmakuFontPath =>
      _setting.get(SettingBoxKey.customDanmakuFontPath);

  static String? get customDanmakuFontFamily {
    final value = _setting.get(
      SettingBoxKey.customDanmakuFontFamily,
      defaultValue: '',
    );
    return value is String && value.isNotEmpty ? value : null;
  }

  static String? get customDanmakuFontName {
    final value = _setting.get(
      SettingBoxKey.customDanmakuFontName,
      defaultValue: '',
    );
    return value is String && value.isNotEmpty ? value : null;
  }

  static bool get enableDragSubtitle => prefs.read(K.enableDragSubtitle);

  static int get fastForBackwardDuration =>
      _setting.get(SettingBoxKey.fastForBackwardDuration, defaultValue: 10);

  static int get doubleTapBackwardDuration => _setting.get(
    SettingBoxKey.doubleTapBackwardDuration,
    defaultValue: fastForBackwardDuration,
  );

  static int get doubleTapForwardDuration => _setting.get(
    SettingBoxKey.doubleTapForwardDuration,
    defaultValue: fastForBackwardDuration,
  );

  static int get doubleTapBackwardZoneRaw => _setting.get(
    SettingBoxKey.doubleTapBackwardZone,
    defaultValue: DoubleTapSeekLayout.defaultBackwardPercent,
  );

  static int get doubleTapForwardZoneRaw => _setting.get(
    SettingBoxKey.doubleTapForwardZone,
    defaultValue: DoubleTapSeekLayout.defaultForwardPercent,
  );

  static int get doubleTapBackwardZone =>
      DoubleTapSeekLayout.clampBackwardPercent(
        doubleTapBackwardZoneRaw,
        forwardPercent: doubleTapForwardZoneRaw,
      );

  static int get doubleTapForwardZone =>
      DoubleTapSeekLayout.clampForwardPercent(
        doubleTapForwardZoneRaw,
        backwardPercent: doubleTapBackwardZone,
      );

  static bool get enableTwoFingerTapPause => prefs.read(K.enableTwoFingerTapPause);

  static bool get recordSearchHistory => prefs.read(K.recordSearchHistory);

  static String get webdavUri =>
      _setting.get(SettingBoxKey.webdavUri, defaultValue: '');

  static String get webdavUsername =>
      _setting.get(SettingBoxKey.webdavUsername, defaultValue: '');

  static String get webdavPassword =>
      _setting.get(SettingBoxKey.webdavPassword, defaultValue: '');

  static String get webdavDirectory =>
      _setting.get(SettingBoxKey.webdavDirectory, defaultValue: '/');

  static bool get showPgcTimeline => prefs.read(K.showPgcTimeline);

  static num get maxCacheSize =>
      _setting.get(SettingBoxKey.maxCacheSize) ?? 1 << 30;

  static bool get optTabletNav => prefs.read(K.optTabletNav);

  static bool get horizontalScreen => prefs.read(K.horizontalScreen);

  static String get banWordForDyn =>
      _setting.get(SettingBoxKey.banWordForDyn, defaultValue: '');

  /// 解析关键词存储串，返回可追加的独立列表。
  /// 支持旧格式（`|` 分隔）与新格式（`\n` 分隔）。
  static List<String> parseBanWordItems(String stored) {
    if (stored.isEmpty) return [];
    // 不含换行但含 `|`：可能是旧格式的多关键词，也可能是用户手写的一条正则
    if (!stored.contains('\n') && stored.contains('|')) {
      final parts = stored
          .split('|')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length > 1) {
        final hasComplexRegex = parts.any(
          (p) =>
              p.contains('(') ||
              p.contains('[') ||
              p.contains('{') ||
              p.contains('\\') ||
              p.contains('^') ||
              p.contains('\$'),
        );
        // 含正则语法时整串视作一条正则，不拆
        if (hasComplexRegex) return [stored];
      } else {
        return [stored];
      }
      return parts;
    }
    return stored
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// 逐项编译关键词为独立正则，命中任一即过滤。
  /// 单项非法时只跳过该项，不影响同列表其他项。
  static List<RegExp> compileBanWord(String stored) {
    final rules = <RegExp>[];
    for (final item in parseBanWordItems(stored)) {
      try {
        rules.add(RegExp(item, caseSensitive: false));
      } on FormatException catch (e) {
        debugPrint('Invalid ban word pattern ignored: $item ($e)');
      }
    }
    return rules;
  }

  /// 单项是否可以编译为正则，与 [compileBanWord] 使用同一套选项。
  static bool isBanWordPatternValid(String pattern) {
    try {
      RegExp(pattern, caseSensitive: false);
      return true;
    } on FormatException {
      return false;
    }
  }

  static bool get enableLog => prefs.read(K.enableLog);

  static bool get enableAndroidRouteRestore => prefs.read(K.enableAndroidRouteRestore);

  static bool get disableAudioCDN => prefs.read(K.disableAudioCDN);

  static int get minDurationForRcmd =>
      _setting.get(SettingBoxKey.minDurationForRcmd, defaultValue: 0);

  static int get minPlayForRcmd =>
      _setting.get(SettingBoxKey.minPlayForRcmd, defaultValue: 0);

  static int get minLikeRatioForRecommend =>
      _setting.get(SettingBoxKey.minLikeRatioForRecommend, defaultValue: 0);

  static bool get exemptFilterForFollowed => prefs.read(K.exemptFilterForFollowed);

  static bool get applyFilterToRelatedVideos => prefs.read(K.applyFilterToRelatedVideos);

  static bool get applyFilterToHotVideos => prefs.read(K.applyFilterToHotVideos);

  static bool get applyFilterToRankVideos => prefs.read(K.applyFilterToRankVideos);

  static bool get applyFilterToSearch => prefs.read(K.applyFilterToSearch);

  static bool get enableBackgroundPlay => prefs.read(K.enableBackgroundPlay);

  static bool get disableLikeMsg => prefs.read(K.disableLikeMsg);

  static bool get enableWordRe => prefs.read(K.enableWordRe);

  static bool get autoExitFullscreen => prefs.read(K.enableAutoExit);

  static bool get autoPlayEnable => prefs.read(K.autoPlayEnable);

  static bool get autoPlayWifiOnly => prefs.read(K.autoPlayWifiOnly);

  static bool get pipNoDanmaku => prefs.read(K.pipNoDanmaku);

  static bool get enableVerticalExpand => prefs.read(K.enableVerticalExpand);

  static double get defaultTextScale =>
      _setting.get(SettingBoxKey.defaultTextScale, defaultValue: 1.0);

  static double get uiScale =>
      _setting.get(SettingBoxKey.uiScale, defaultValue: 1.0);

  static bool get dynamicsWaterfallFlow => _setting.get(
    SettingBoxKey.dynamicsWaterfallFlow,
    defaultValue: horizontalScreen,
  );

  static bool get hideTopBar => _setting.get(
    SettingBoxKey.hideTopBar,
    defaultValue: PlatformUtils.isMobile,
  );

  static bool get hideBottomBar => _setting.get(
    SettingBoxKey.hideBottomBar,
    defaultValue: PlatformUtils.isMobile,
  );

  static BarHideType get barHideType =>
      BarHideType.values[_setting.get(
        SettingBoxKey.barHideType,
        defaultValue: BarHideType.sync.index,
      )];

  static bool get enableSearchWord => prefs.read(K.enableSearchWord);

  static bool get useSideBar => prefs.read(K.useSideBar);

  static bool get autoSideBar => prefs.read(K.autoSideBar);

  static double get sideBarThreshold =>
      (_setting.get(SettingBoxKey.sideBarThreshold, defaultValue: 600.0) as num)
          .toDouble();
  static bool get hideSideBarLabel => prefs.read(K.hideSideBarLabel);

  static bool get dynamicsShowAllFollowedUp => prefs.read(K.dynamicsShowAllFollowedUp);

  static bool get dynamicsShowSelfUp => prefs.read(K.dynamicsShowSelfUp);

  static bool get enableShowDanmaku => prefs.read(K.enableShowDanmaku);

  static bool get enableShowLiveDanmaku => prefs.read(K.enableShowLiveDanmaku);

  static bool get enableDanmakuMask => prefs.read(K.enableDanmakuMask);

  static bool get enableQuickFav => prefs.read(K.enableQuickFav);

  static bool get p1080 => prefs.read(K.p1080);

  /// 品牌粉 #FB7299（ARGB 4294921369）。elementAtOrNull 越界后走 Color()。
  static int get customColor =>
      _setting.get(SettingBoxKey.customColor, defaultValue: 0);

  static bool get dynamicColor =>
      !PlatformUtils.isIOS &&
      _setting.get(SettingBoxKey.dynamicColor, defaultValue: true);

  static bool get enableSystemProxy => prefs.read(K.enableSystemProxy);

  static bool get enableHttp2 => prefs.read(K.enableHttp2);

  static ReplySortType get replySortType =>
      ReplySortType.values[_setting.get(
        SettingBoxKey.replySortType,
        defaultValue: ReplySortType.hot.index,
      )];

  static ReplySortType get reply2SortType =>
      ReplySortType.values[_setting.get(
        SettingBoxKey.reply2SortType,
        defaultValue: ReplySortType.time.index,
      )];

  static DynamicBadgeMode get dynamicBadgeMode =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.dynamicBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static bool get enableMYBar => prefs.read(K.enableMYBar);

  static bool get enableGradientBg => prefs.read(K.enableGradientBg);

  static Transition get pageTransition =>
      Transition.values[_setting.get(
        SettingBoxKey.pageTransition,
        defaultValue: Transition.native.index,
      )];

  /// 二级页面侧滑返回（iOS / macOS）。预设开启，改完即时生效。
  /// 直接用字符串字面量做 Hive key，避免与上游 setting key 常量表耦合。
  static bool get enableSwipeBack =>
      _setting.get('enableSwipeBack', defaultValue: true);

  /// 横屏 / 宽屏仍然使用底部悬浮胶囊栏，而不是自动切成左侧边栏。
  /// 预设开启；改完由 MainController.navLayoutTick 即时生效，不用重启。
  static bool get alwaysBottomNav =>
      _setting.get('alwaysBottomNav', defaultValue: false);

  static bool get enableQuickDouble => prefs.read(K.enableQuickDouble);

  static bool get fullScreenGestureReverse => prefs.read(K.fullScreenGestureReverse);

  static bool get autoPiP => prefs.read(K.autoPiP);

  static bool get enableInAppPip => prefs.read(K.enableInAppPip);

  static bool get enableInAppPipToSystemPip => prefs.read(K.enableInAppPipToSystemPip);

  static bool get enableSponsorBlock => prefs.read(K.enableSponsorBlock);

  static bool get enableHA => prefs.read(K.enableHA);

  static Set<int> get danmakuBlockType => Set<int>.from(
    _setting.get(SettingBoxKey.danmakuBlockType, defaultValue: const <int>{}),
  );

  static int get danmakuWeight =>
      _setting.get(SettingBoxKey.danmakuWeight, defaultValue: 0);

  static bool get danmakuFilterEnabled => prefs.read(K.danmakuFilterEnabled);

  static Future<void> saveDanmakuFilterEnabled(bool value) =>
      _setting.put(SettingBoxKey.danmakuFilterEnabled, value);

  static double get danmakuShowArea =>
      _setting.get(SettingBoxKey.danmakuShowArea, defaultValue: 0.5);

  static double get danmakuOpacity =>
      _setting.get(SettingBoxKey.danmakuOpacity, defaultValue: 1.0);

  static double get danmakuFontScale => _setting.get(
    SettingBoxKey.danmakuFontScale,
    defaultValue: PlatformUtils.isMobile ? 1.0 : 1.4,
  );

  static double get danmakuDuration =>
      _setting.get(SettingBoxKey.danmakuDuration, defaultValue: 7.0);

  static double get danmakuStaticDuration =>
      _setting.get(SettingBoxKey.danmakuStaticDuration, defaultValue: 4.0);

  static double get danmakuStrokeWidth => _setting.get(
    SettingBoxKey.danmakuStrokeWidth,
    defaultValue: PlatformUtils.isMobile ? 1.5 : 2.5,
  );

  static int get danmakuFontWeight => _setting.get(
    SettingBoxKey.danmakuFontWeight,
    defaultValue: PlatformUtils.isMobile ? 5 : 6,
  );

  static bool get enableLongShowControl => prefs.read(K.enableLongShowControl);

  static bool get showControlsOnManualEpisodeChange => prefs.read(K.showControlsOnManualEpisodeChange);

  static double get bufferSize =>
      _setting.get(SettingBoxKey.bufferSize, defaultValue: 4.0);

  static double get bufferSec =>
      _setting.get(SettingBoxKey.bufferSec, defaultValue: 16.0);

  /// 直播流前向缓冲区大小（MB），0 表示跟随 [bufferSize] 的两倍
  static double get liveBufferSize =>
      _setting.get(SettingBoxKey.liveBufferSize, defaultValue: 0.0);

  /// 直播流缓冲时长上限（s），0 表示不限制
  static double get liveBufferSec =>
      _setting.get(SettingBoxKey.liveBufferSec, defaultValue: 0.0);

  static Map<String, String> initBuffer([double playbackSpeed = 1.0]) {
    final bufSec = Pref.bufferSec * playbackSpeed;
    final bufSiz = (Pref.bufferSize * 0x100000).toStringAsFixed(0);
    return {
      'cache': 'yes',
      'cache-secs': bufSec.toStringAsFixed(3),
      'demuxer-hysteresis-secs': (bufSec / 1.5).toStringAsFixed(3),
      'demuxer-max-bytes': bufSiz,
      'demuxer-max-back-bytes': bufSiz,
    };
  }

  static Map<String, String> initLiveBuffer() {
    final liveBufMb = liveBufferSize;
    final effectiveSizeMb = liveBufMb > 0 ? liveBufMb : bufferSize * 2;
    final buffer = {
      'cache': 'yes',
      'demuxer-max-bytes': (effectiveSizeMb * 0x100000).toStringAsFixed(0),
      'demuxer-max-back-bytes': '0',
    };
    final sec = Pref.liveBufferSec;
    if (sec > 0) {
      buffer['cache-secs'] = sec.toStringAsFixed(3);
      buffer['demuxer-hysteresis-secs'] = (sec / 1.5).toStringAsFixed(3);
    }
    return buffer;
  }

  static String get audioOutput => _setting.get(
    SettingBoxKey.audioOutput,
    defaultValue: AudioOutput.defaultValue,
  );

  static bool get enableAi => prefs.read(K.enableAi);

  static bool get enablePredictiveBack => prefs.read(K.enablePredictiveBack);

  static bool get enableOnlineTotal => prefs.read(K.enableOnlineTotal);

  static bool get enableDmCount => prefs.read(K.enableDmCount);

  static bool get autoEnterFullScreen => prefs.read(K.enableAutoEnter);

  static bool get enableAutoLongPressSpeed => prefs.read(K.enableAutoLongPressSpeed);

  static bool get enableLongPressSpeedLock => prefs.read(K.enableLongPressSpeedLock);

  static double get playSpeedDefault =>
      _video.get(VideoBoxKey.playSpeedDefault, defaultValue: 1.0);

  static double get longPressSpeedDefault =>
      _video.get(VideoBoxKey.longPressSpeedDefault, defaultValue: 3.0);

  static Map<int, AuthorPlaySpeed> get authorPlaySpeeds =>
      decodeAuthorPlaySpeeds(_video.get(VideoBoxKey.authorPlaySpeeds));

  static set authorPlaySpeeds(Map<int, AuthorPlaySpeed> value) {
    _video.put(VideoBoxKey.authorPlaySpeeds, encodeAuthorPlaySpeeds(value));
  }

  static double playSpeedForAuthor(int? mid) {
    return resolvePlaySpeedForAuthor(
      mid: mid,
      authorSpeeds: authorPlaySpeeds,
      defaultSpeed: playSpeedDefault,
    );
  }

  static void upsertAuthorPlaySpeed(AuthorPlaySpeed entry) {
    final map = Map<int, AuthorPlaySpeed>.from(authorPlaySpeeds);
    map[entry.mid] = entry;
    authorPlaySpeeds = map;
  }

  static void removeAuthorPlaySpeed(int mid) {
    final map = Map<int, AuthorPlaySpeed>.from(authorPlaySpeeds);
    if (map.remove(mid) != null) {
      authorPlaySpeeds = map;
    }
  }

  static bool get defaultShowComment => prefs.read(K.defaultShowComment);

  static bool get swapReplyLikeDislike => prefs.read(K.swapReplyLikeDislike);

  static bool get remarkReplaceName => prefs.read(K.remarkReplaceName);

  static bool get enableTrending => prefs.read(K.enableHotKey);

  static bool get enableSearchRcmd => prefs.read(K.enableSearchRcmd);

  static bool get enableSaveLastData => prefs.read(K.enableSaveLastData);

  static double get defaultToastOp =>
      _setting.get(SettingBoxKey.defaultToastOp, defaultValue: 1.0);

  static PlayRepeat get playRepeat =>
      PlayRepeat.values[_video.get(
        VideoBoxKey.playRepeat,
        defaultValue: PlayRepeat.pause.index,
      )];

  static int get cacheVideoFit =>
      _video.get(VideoBoxKey.cacheVideoFit, defaultValue: 1);

  static bool get continuePlayInBackground => prefs.read(K.continuePlayInBackground);

  static bool get autoAudioOnlyInBackground => prefs.read(K.autoAudioOnlyInBackground);

  static bool get directExitOnBack => prefs.read(K.directExitOnBack);

  static bool get historyPause =>
      _localCache.get(LocalCacheKey.historyPause, defaultValue: false);

  static int? get quickFavId => _setting.get(SettingBoxKey.quickFavId);

  static bool get tempPlayerConf => prefs.read(K.tempPlayerConf);

  static Color? get reduceLuxColor {
    final int? color = _setting.get(SettingBoxKey.reduceLuxColor);
    if (color != null && color != 0xFFFFFFFF) {
      return Color(color);
    }
    return null;
  }

  static bool get showFsScreenshotBtn => prefs.read(K.showFsScreenshotBtn);

  static bool get showFsLockBtn => prefs.read(K.showFsLockBtn);

  static bool get showFsLockBtnRight => prefs.read(K.showFsLockBtnRight);

  static bool get lockFsRotation => prefs.read(K.lockFsRotation);

  static bool get silentDownImg => prefs.read(K.silentDownImg);

  static String get buvid {
    String? value = _setting.get(SettingBoxKey.buvid);
    if (value != null) return value;

    value = _localCache.get(SettingBoxKey.buvid);
    if (value != null) {
      _setting.put(SettingBoxKey.buvid, value);
      _localCache.delete(SettingBoxKey.buvid);
    } else {
      value = LoginUtils.generateBuvid();
      GStorage.setting.put(SettingBoxKey.buvid, value);
    }

    return value;
  }

  static bool get showMemberShop => prefs.read(K.showMemberShop);

  static SuperChatType get superChatType =>
      SuperChatType.values[_setting.get(
        SettingBoxKey.superChatType,
        defaultValue: SuperChatType.valid.index,
      )];

  static SuperChatTimeType get superChatTimeType =>
      SuperChatTimeType.values[_setting.get(
        SettingBoxKey.superChatTimeType,
        defaultValue: SuperChatTimeType.whenPersist.index,
      )];

  static double get fullScreenSCWidth => _setting.get(
    SettingBoxKey.fullScreenSCWidth,
    defaultValue: kFullScreenSCWidth,
  );

  static bool get enableFullScreenSC => prefs.read(K.enableFullScreenSC);

  static double get fullScreenSCOpacity =>
      _setting.get(SettingBoxKey.fullScreenSCOpacity, defaultValue: 1.0);

  static double get fullScreenSCScale =>
      _setting.get(SettingBoxKey.fullScreenSCScale, defaultValue: 1.0);

  static bool get minimizeOnExit => prefs.read(K.minimizeOnExit);

  static Size get windowSize {
    final List<double>? size = (_setting.get(SettingBoxKey.windowSize) as List?)
        ?.fromCast<double>();
    return size == null ? const Size(1180.0, 720.0) : Size(size[0], size[1]);
  }

  static List<double>? get windowPosition =>
      (_setting.get(SettingBoxKey.windowPosition) as List?)?.fromCast<double>();

  static bool get isWindowMaximized => prefs.read(K.isWindowMaximized);

  static bool get keyboardControl => prefs.read(K.keyboardControl);

  static bool get pauseOnMinimize => prefs.read(K.pauseOnMinimize);

  static bool get showWindowTitleBar => prefs.read(K.showWindowTitleBar);

  static double get desktopVolume =>
      _setting.get(SettingBoxKey.desktopVolume, defaultValue: 1.0);

  static SkipType get pgcSkipType =>
      SkipType.values[_setting.get(SettingBoxKey.pgcSkipType) ??
          SkipType.skipOnce.index];

  static PlayRepeat get audioPlayMode =>
      PlayRepeat.values[_setting.get(SettingBoxKey.audioPlayMode) ??
          PlayRepeat.listOrder.index];

  static bool get enablePlayAll => prefs.read(K.enablePlayAll);

  static bool get enableTapDm => prefs.read(K.enableTapDm);

  static bool get showTrayIcon => prefs.read(K.showTrayIcon);

  static bool get setSystemBrightness => prefs.read(K.setSystemBrightness);

  static bool get enableAppVolume => prefs.read(K.enableAppVolume);

  static double get appVolume =>
      _setting.get(SettingBoxKey.appVolume, defaultValue: 1.0);

  static set appVolume(double value) =>
      _setting.put(SettingBoxKey.appVolume, value.toPrecision(3));

  static bool get enableVolumeBoost => prefs.read(K.enableVolumeBoost);

  static String? get downloadPath => _setting.get(SettingBoxKey.downloadPath);

  static String? get imageSavePath => _setting.get(SettingBoxKey.imageSavePath);

  static String? get liveCdnUrl => _setting.get(SettingBoxKey.liveCdnUrl);

  static bool get showBatteryLevel => _setting.get(
    SettingBoxKey.showBatteryLevel,
    defaultValue: PlatformUtils.isMobile,
  );

  static FollowOrderType get followOrderType =>
      FollowOrderType.values[_setting.get(
        SettingBoxKey.followOrderType,
        defaultValue: FollowOrderType.def.index,
      )];

  static bool get enableImgMenu => prefs.read(K.enableImgMenu);

  static bool get showDynDispute => prefs.read(K.showDynDispute);

  static double get touchSlopH => _setting.get(
    SettingBoxKey.touchSlopH,
    defaultValue: deviceTouchSlop + 6.0,
  );

  static bool get saveReply => prefs.read(K.saveReply);

  static bool get floatingNavBar => prefs.read(K.floatingNavBar);

  static FloatingNavBarStyle get floatingNavBarStyle {
    final value = _setting.get(
      SettingBoxKey.floatingNavBarStyle,
      defaultValue: FloatingNavBarStyle.iconAndLabel.index,
    );
    if (value is int &&
        value >= 0 &&
        value < FloatingNavBarStyle.values.length) {
      return FloatingNavBarStyle.values[value];
    }
    return FloatingNavBarStyle.iconAndLabel;
  }

  static bool get enableCurrentPageRefresh => prefs.read(K.enableCurrentPageRefresh);

  static bool get removeSafeArea => prefs.read(K.removeSafeArea);

  // AI 视频分析设置
  static bool get enableAiChat => prefs.read(K.enableAiChat);

  static set enableAiChat(bool value) =>
      _setting.put(SettingBoxKey.enableAiChat, value);
  static Map<String, dynamic>? get _aiApiProfileState {
    final raw = _setting.get(SettingBoxKey.aiApiProfiles);
    if (raw is! String) return null;
    try {
      final state = jsonDecode(raw);
      if (state is! Map<String, dynamic>) return null;
      final profiles = state['profiles'];
      final active = state['active'];
      if (profiles is! List ||
          active is! int ||
          active < 0 ||
          active >= profiles.length ||
          profiles.any(
            (profile) =>
                profile is! Map<String, dynamic> ||
                profile['name'] is! String ||
                profile.values.any((value) => value is! String),
          )) {
        return null;
      }
      return state;
    } on FormatException {
      return null;
    }
  }

  static List<Map<String, String>> get aiApiProfiles {
    final state = _aiApiProfileState;
    if (state != null) {
      return (state['profiles'] as List)
          .map((profile) => Map<String, String>.from(profile as Map))
          .toList();
    }
    return [
      {
        'name': '默认配置',
        'url': _setting.get(SettingBoxKey.aiApiUrl, defaultValue: ''),
        'key': _setting.get(SettingBoxKey.aiApiKey, defaultValue: ''),
        'model': _setting.get(SettingBoxKey.aiModel, defaultValue: ''),
        'effort': _setting.get(
          SettingBoxKey.aiReasoningEffort,
          defaultValue: 'default',
        ),
      },
    ];
  }

  static int get activeAiApiProfile =>
      _aiApiProfileState?['active'] as int? ?? 0;

  static void saveAiApiProfiles(
    List<Map<String, String>> profiles,
    int active,
  ) {
    _setting.put(
      SettingBoxKey.aiApiProfiles,
      jsonEncode({'profiles': profiles, 'active': active}),
    );
  }

  static Map<String, String> get _activeAiApiProfile =>
      aiApiProfiles[activeAiApiProfile];

  static String get aiApiUrl => _activeAiApiProfile['url'] ?? '';
  static String get aiApiKey => _activeAiApiProfile['key'] ?? '';
  static String get aiModel => _activeAiApiProfile['model'] ?? '';

  static String get aiPromptTemplates =>
      _setting.get(SettingBoxKey.aiPromptTemplates, defaultValue: '');

  static set aiPromptTemplates(String value) =>
      _setting.put(SettingBoxKey.aiPromptTemplates, value);

  static bool get aiAutoScroll => prefs.read(K.aiAutoScroll);

  static set aiAutoScroll(bool value) =>
      _setting.put(SettingBoxKey.aiAutoScroll, value);

  /// 思考强度（reasoning_effort）：未干预服务商默认行为时为 'default'。
  static String get aiReasoningEffort {
    final value = _activeAiApiProfile['effort'] ?? 'default';
    return value == 'auto' ? 'default' : value;
  }

  static int get angleDegrees =>
      _setting.get(SettingBoxKey.angleDegrees, defaultValue: 30);

  static double get playerVolume => // mobile
      _setting.get(SettingBoxKey.playerVolume, defaultValue: 100.0);

  static double get maxVolume => // desktop
      _setting.get(SettingBoxKey.maxVolume, defaultValue: 2.0);

  static int _videoPictureParameter(String key) {
    final value = _setting.get(key, defaultValue: 0);
    final number = value is num ? value.round() : int.tryParse('$value') ?? 0;
    return number.clamp(-100, 100).toInt();
  }

  static int get videoBrightness =>
      _videoPictureParameter(SettingBoxKey.videoBrightness);

  static int get videoContrast =>
      _videoPictureParameter(SettingBoxKey.videoContrast);

  static int get videoSaturation =>
      _videoPictureParameter(SettingBoxKey.videoSaturation);

  static int get videoGamma => _videoPictureParameter(SettingBoxKey.videoGamma);

  static int get videoHue => _videoPictureParameter(SettingBoxKey.videoHue);

  static int get audioDelayMs {
    final value = _setting.get(SettingBoxKey.audioDelayMs, defaultValue: 0);
    final number = value is num ? value.round() : int.tryParse('$value') ?? 0;
    return number.clamp(-1000, 1000).toInt();
  }

  static List? get liveStream => _setting.get(SettingBoxKey.liveStream);

  static String? get appFont => _setting.get(SettingBoxKey.appFont);

  /// 全局中文字体（CJK 字符优先使用）
  static String? get cjkFontFamily =>
      _setting.get(SettingBoxKey.cjkFontFamily);

  /// 全局英文/数字字体（拉丁字符优先使用）
  static String? get latinFontFamily =>
      _setting.get(SettingBoxKey.latinFontFamily);

  static bool get enableDocProvider => prefs.read(K.enableDocProvider);

  static Map<String, String> get customAppFont => Map<String, String>.from(
    _setting.get(
      SettingBoxKey.customAppFont,
      defaultValue: const <String, String>{},
    ),
  );

  /// 已导入字体的显示名：字体族名 → 从字体文件解析出的名字
  static Map<String, String> get customAppFontNames => Map<String, String>.from(
    _setting.get(
      SettingBoxKey.customAppFontNames,
      defaultValue: const <String, String>{},
    ),
  );

  static bool get enableEmoteTooltip => prefs.read(K.enableEmoteTooltip);

  static Set<MineTabType> get mineTabs {
    final cache = _setting.get(SettingBoxKey.mineTabs) as List?;
    if (cache != null && cache.isNotEmpty) {
      return cache
          .whereType<int>()
          .where((i) => i >= 0 && i < MineTabType.values.length)
          .map((i) => MineTabType.values[i])
          .toSet();
    }
    // 旧版「我的页卡片编辑」键 mineCardSort 存的是 MineCardType 索引：
    // history=0, fav=1, toView=2 → history / favorite / later
    final legacy = _setting.get(SettingBoxKey.mineCardSort) as List?;
    if (legacy != null && legacy.isNotEmpty) {
      const legacyMap = <int, MineTabType>{
        0: MineTabType.history,
        1: MineTabType.favorite,
        2: MineTabType.later,
      };
      final tabs = legacy
          .whereType<int>()
          .map((i) => legacyMap[i])
          .whereType<MineTabType>()
          .toSet();
      if (tabs.isNotEmpty) {
        _setting.put(
          SettingBoxKey.mineTabs,
          tabs.map((e) => e.index).toList(),
        );
        _setting.delete(SettingBoxKey.mineCardSort);
        return tabs;
      }
    }
    return MineTabType.kDefault;
  }

  static bool get blockAtOnlyReply => prefs.read(K.blockAtOnlyReply);

  static int? get blockReplyAtCount =>
      _setting.get(SettingBoxKey.blockReplyAtCount);

  static bool get filterIntro => prefs.read(K.filterIntro);

  static int get foldDepth =>
      _setting.get(SettingBoxKey.foldDepth, defaultValue: 0);

  static bool get showRefreshFAB => prefs.read(K.showRefreshFAB);

  static bool get cachePlayInfo => prefs.read(K.cachePlayInfo);

  static bool get autoWearMedal => prefs.read(K.autoWearMedal);
}
