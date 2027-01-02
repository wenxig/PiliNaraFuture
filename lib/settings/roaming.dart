import 'package:pilinarafuture/settings/settings.dart';

extension RoamingSettings on Settings {
  static const defaultBangumiAppUrl = 'https://bili.nepnep.moe';

  static const bangumiRegions = {
    'cn': '中国大陆',
    'hk': '香港',
    'tw': '台湾',
    'th': '泰国/东南亚',
  };

  Map<String, String> get bangumiRegionServers {
    final saved = stored(K.bangumiRegionServers);
    if (saved != null) {
      return {
        for (final area in bangumiRegions.keys)
          if (saved[area] case final String address when address.isNotEmpty)
            area: address,
      };
    }
    return {read(K.bangumiAppArea): bangumiAppUrl};
  }

  String get bangumiAppUrl => stored(K.bangumiAppUrl) ?? defaultBangumiAppUrl;
}
