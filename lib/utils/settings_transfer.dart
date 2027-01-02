import 'package:pilinarafuture/utils/storage_key.dart';

abstract final class SettingsTransfer {
  static const _fontWeightV1 = 'appFontWeight';
  static const _replySortV2 = 'replyReplySortType';
  static const privateKeys = {
    SettingBoxKey.aiApiKey,
    SettingBoxKey.aiApiProfiles,
    SettingBoxKey.webdavPassword,
  };

  static void _filterSpeech(Map<String, dynamic> values) {
    const key = 'articleSpeechSettings';
    if (!values.containsKey(key)) return;
    final speech = values[key];
    if (speech is! Map) throw const FormatException('朗读设置格式无效');
    const fields = {
      'provider',
      'systemEngine',
      'systemVoice',
      'systemLocale',
      'microsoftVoice',
      'microsoftLocale',
      'qwenVoice',
      'qwenModel',
      'qwenEndpoint',
      'qwenPrefetchParagraphs',
      'rate',
    };
    final safe = <String, Object>{};
    for (final name in fields) {
      if (!speech.containsKey(name)) continue;
      final value = speech[name];
      if ((name == 'rate' || name == 'qwenPrefetchParagraphs')
          ? value is! num
          : value is! String) {
        throw const FormatException('朗读设置字段无效');
      }
      safe[name] = value as Object;
    }
    values[key] = safe;
  }

  static Map<String, dynamic> forPiliPlus(Map<String, dynamic> backup) {
    final values = Map<String, dynamic>.from(backup['setting'] as Map);
    final weight = values['appFontWeightV2'];
    const extensionKeys = {
      'antiGoodsDyn',
      'antiGoodsReply',
      'appFontWeightV2',
      'cdnNodeConvert',
      'danmakuMassiveMode',
      'danmakuStatic2Scroll',
      'defaultAudioQa',
      'enableCommAntifraud',
      'enableCreateDynAntifraud',
      'enableCustomDanmakuFont',
      'enableOnlineTotal',
      'enableSponsorBlock',
      'enableWordRe',
      'forceInAppLinks',
      'remarkMids',
      'showDynDispute',
      'subtitleSecondaryBgOpacity',
      'subtitleSecondaryFontScale',
      'subtitleSecondaryFontScaleFS',
      'subtitleSecondaryFontWeight',
      'subtitleSecondarySpacing',
      'subtitleSecondaryStrokeWidth',
      'videoNodeConvert',
      'cjkFontFamily',
      'latinFontFamily',
      'customRules',
      'kazumiBuiltinTried',
      'alwaysBottomNav',
      'autoShortsMode',
      'shortsBackgroundMode',
      'enableSwipeBack',
    };
    values.removeWhere(
      (key, _) => extensionKeys.contains(key) || privateKeys.contains(key),
    );
    if (weight is int) values['fontWeight'] = weight;
    return {
      'setting': values,
      'video': backup['video'],
      'localCache': backup['localCache'],
    };
  }

  static Map<String, dynamic> export(
    Map<String, dynamic> settings,
    Map<dynamic, dynamic> video,
    Map<String, dynamic> localCache,
  ) {
    final values = Map<String, dynamic>.of(settings)
      ..remove(SettingBoxKey.bangumiAppAuth)
      ..removeWhere((key, _) => privateKeys.contains(key));
    _filterSpeech(values);
    if (values[SettingBoxKey.appFontWeightV2] case final int weight) {
      values[_fontWeightV1] = weight;
    }
    if (values[SettingBoxKey.reply2SortType] case final int sort) {
      values[_replySortV2] = sort;
    }
    if (values[SettingBoxKey.rcmdSources] case final List<Object?> sources
        when sources.isNotEmpty) {
      final mode = sources.contains('app') && sources.contains('web')
          ? 2
          : sources.first == 'app'
          ? 0
          : 1;
      values[SettingBoxKey.rcmdMode] = mode;
      values[SettingBoxKey.appRcmd] = mode == 0;
    }
    return {
      '_meta': {
        'format': 'pili-settings',
        'schemaVersion': 2,
        'source': 'PiliNaraFuture',
      },
      'setting': values,
      'video': video,
      'localCache': localCache,
    };
  }

  static ({
    Map<String, dynamic> settings,
    Map<String, dynamic>? video,
    Map<String, dynamic>? localCache,
  })
  normalize(Map<String, dynamic> input) {
    final meta = input['_meta'];
    if (meta != null &&
        (meta is! Map ||
            meta['format'] != 'pili-settings' ||
            meta['schemaVersion'] is! int ||
            !const {1, 2}.contains(meta['schemaVersion']))) {
      throw const FormatException('不支持的设置备份版本');
    }
    final settings =
        _readSection(input, 'setting', 'settings') ??
        (input.keys.any(
                  const {
                    'fontWeight',
                    'themeMode',
                    'autoPlayEnable',
                    'appRcmd',
                    'floatingNavBar',
                  }.contains,
                ) &&
                !input.keys.any(
                  const {
                    'video',
                    'videos',
                    'localCache',
                    'local_cache',
                    '_meta',
                  }.contains,
                )
            ? Map<String, dynamic>.of(input)
            : null);
    if (settings == null) throw const FormatException('缺少设置数据');
    final video = _readSection(input, 'video', 'videos');
    final cache = _readSection(input, 'localCache', 'local_cache');

    final legacyWeight = settings.remove(_fontWeightV1);
    if (legacyWeight is int && legacyWeight >= 0 && legacyWeight < 9) {
      settings.putIfAbsent(SettingBoxKey.appFontWeightV2, () => legacyWeight);
    }
    if (settings['fontWeight'] case final int weight
        when weight >= 0 && weight < 9) {
      settings.putIfAbsent(SettingBoxKey.appFontWeightV2, () => weight);
    }
    final replySort = settings.remove(_replySortV2);
    if (replySort is int) {
      settings.putIfAbsent(SettingBoxKey.reply2SortType, () => replySort);
    }
    if (settings[SettingBoxKey.appRcmd] case final bool app
        when !settings.containsKey(SettingBoxKey.rcmdMode) &&
            !settings.containsKey(SettingBoxKey.rcmdSource)) {
      settings[SettingBoxKey.rcmdMode] = app ? 0 : 1;
    }
    if (settings.containsKey(SettingBoxKey.bangumiAppAuth) ||
        settings.containsKey(SettingBoxKey.bangumiRegionServers) ||
        settings.containsKey(SettingBoxKey.bangumiAppUrl)) {
      settings[SettingBoxKey.bangumiAppAuth] = false;
    }
    _filterSpeech(settings);
    settings.removeWhere((key, _) => privateKeys.contains(key));
    return (settings: settings, video: video, localCache: cache);
  }

  static Map<String, dynamic>? _readSection(
    Map<String, dynamic> input,
    String name,
    String alias,
  ) {
    if (!input.containsKey(name) && !input.containsKey(alias)) return null;
    final value = input.containsKey(name) ? input[name] : input[alias];
    if (value is! Map || value.keys.any((key) => key is! String)) {
      throw FormatException('$name 设置数据格式无效');
    }
    return Map<String, dynamic>.from(value);
  }
}
