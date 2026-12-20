import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/settings/buffered_box.dart';
import 'package:pilinarafuture/utils/write_buffer.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/restore.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/user/danmaku_rule_adapter.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account_adapter.dart';
import 'package:pilinarafuture/utils/accounts/account_type_adapter.dart';
import 'package:pilinarafuture/utils/accounts/cookie_jar_adapter.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/set_int_adapter.dart';
import 'package:pilinarafuture/utils/settings_transfer.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hive_ce/hive.dart';
import 'package:path/path.dart' as path;

abstract final class GStorage {
  static late final Box<UserInfoData> userInfo;
  static late final Box<dynamic> historyWord;
  static late final Box<dynamic> localCache;
  static late final Box<dynamic> setting;
  static late final Box<dynamic> video;
  static late final Box<int> watchProgress;
  static const exportableLocalCacheKeys = [
    'historyPause',
    'blackMids',
    'dynamicsBlockedMids',
    'whitelistMids',
    'recommendBlockedMids',
    'replyBlockedMids',
    'remarkMids',
  ];

  static bool _portable(String key) =>
      !key.contains('.') && policies[key] == BackupPolicy.standard;

  static Future<RestoreBatch> _batch() async => RestoreBatch(
    {
      'setting': setting,
      'video': video,
      'localCache': localCache,
    },
    await Hive.openBox(
      'settingsRestore',
      bytes: !kIsWeb && setting.path == null ? Uint8List(0) : null,
    ),
  );
  static late final Box<Uint8List>? reply;

  static Future<void> init() async {
    if (!kIsWeb) Hive.init(path.join(appSupportDirPath, 'hive'));
    regAdapter();

    await Future.wait([
      // 登录用户信息
      Hive.openBox<UserInfoData>(
        'userInfo',
        compactionStrategy: (int entries, int deletedEntries) {
          return deletedEntries > 2;
        },
      ).then((res) => userInfo = res),
      // 本地缓存
      Hive.openBox(
        'localCache',
        compactionStrategy: (int entries, int deletedEntries) {
          return deletedEntries > 4;
        },
      ).then((res) => localCache = BufferedBox(res)),
      // 设置
      Hive.openBox('setting').then((res) => setting = BufferedBox(res)),
      // 搜索历史
      Hive.openBox(
        'historyWord',
        compactionStrategy: (int entries, int deletedEntries) {
          return deletedEntries > 10;
        },
      ).then((res) => historyWord = res),
      // 视频设置
      Hive.openBox('video').then((res) => video = BufferedBox(res)),
      Accounts.init(),
      Hive.openBox<int>(
        'watchProgress',
        keyComparator: _intStrDescKeyComparator,
        compactionStrategy: (entries, deletedEntries) {
          return deletedEntries > 4;
        },
      ).then((res) => watchProgress = res),
    ]);

    await (await _batch()).recover();
    await Accounts.quarantineInvalid();
    if (Pref.saveReply) {
      reply = await Hive.openBox<Uint8List>(
        'reply',
        keyComparator: _intStrDescKeyComparator,
        compactionStrategy: (entries, deletedEntries) {
          return deletedEntries > 10;
        },
      );
    } else {
      reply = null;
    }
  }

  static String exportPiliPlusSettings() => Utils.jsonEncoder.convert(
    SettingsTransfer.forPiliPlus(
      jsonDecode(exportAllSettings()) as Map<String, dynamic>,
    ),
  );

  static String exportAllSettings() {
    // 导出需要保存的 localCache 数据，排除临时数据
    final localCacheData = <String, dynamic>{};
    for (final key in exportableLocalCacheKeys) {
      final value = localCache.get(key);
      if (value != null) {
        localCacheData[key] = _encodeLocalCacheValue(key, value);
      }
    }

    final values = <String, dynamic>{
      for (final key in setting.keys.whereType<String>())
        if (_portable(key)) key: setting.get(key),
    };
    final videos = <String, dynamic>{
      for (final key in video.keys.whereType<String>())
        if (policies['video.$key'] == BackupPolicy.standard)
          key: video.get(key),
    };
    return Utils.jsonEncoder.convert(
      SettingsTransfer.export(values, videos, localCacheData),
    );
  }

  static Future<void> importAllSettings(String data) =>
      importAllJsonSettings(jsonDecode(data));

  static Future<void> importAllJsonSettings(
    Map<String, dynamic> map, {
    bool merge = false,
  }) async {
    final data = SettingsTransfer.normalize(map);
    final values = <String, Object?>{
      for (final e in data.settings.entries)
        if (_portable(e.key) ||
            e.key == SettingBoxKey.bangumiAppAuth && e.value == false)
          e.key: e.value,
    };
    for (final e in values.entries) {
      final valid = switch (registeredFields[e.key]) {
        AuthorsKey() || SpeedsKey() || RepeatKey() => false,
        TextKey() => e.value is String,
        IntKey k => e.value is int && k.valid(e.value as int),
        DoubleKey k => e.value is num && k.valid(e.value as num),
        BoolKey() => e.value is bool,
        BackgroundKey() => e.value is int && (e.value == 0 || e.value == 1),
        null => true,
      };
      if (!valid) throw FormatException('设置值无效 ${e.key}');
    }
    final videos = <String, Object?>{
      for (final e
          in data.video?.entries ?? const <MapEntry<String, dynamic>>[])
        if (policies['video.${e.key}'] == BackupPolicy.standard) e.key: e.value,
    };
    final cache = <String, Object?>{
      for (final entry
          in data.localCache?.entries ?? const <MapEntry<String, dynamic>>[])
        if (exportableLocalCacheKeys.contains(entry.key))
          entry.key: _decodeLocalCacheValue(entry.key, entry.value),
    };
    if (values.isEmpty && videos.isEmpty && cache.isEmpty)
      throw const FormatException('没有可恢复的设置');
    await flushPreferences();
    final batch = await _batch();
    await batch.commit(
      () => {
        'setting': {
          if (!merge)
            for (final k in setting.keys.whereType<String>())
              if (_portable(k)) k: null,
          ...values,
        },
        if (data.video != null)
          'video': {
            if (!merge)
              for (final k in video.keys.whereType<String>())
                if (policies['video.$k'] == BackupPolicy.standard) k: null,
            ...videos,
          },
        'localCache': cache,
      },
    );
  }

  static void regAdapter() {
    Hive
      ..registerAdapter(OwnerAdapter())
      ..registerAdapter(UserInfoDataAdapter())
      ..registerAdapter(LevelInfoAdapter())
      ..registerAdapter(BiliCookieJarAdapter())
      ..registerAdapter(LoginAccountAdapter())
      ..registerAdapter(AccountTypeAdapter())
      ..registerAdapter(SetIntAdapter())
      ..registerAdapter(RuleFilterAdapter());
  }

  static dynamic _encodeLocalCacheValue(String key, dynamic value) {
    return switch (key) {
      'blackMids' ||
      'dynamicsBlockedMids' => value is Set ? value.toList() : value,
      'whitelistMids' ||
      'recommendBlockedMids' ||
      'replyBlockedMids' ||
      'remarkMids' =>
        value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : value,
      _ => value,
    };
  }

  static dynamic _decodeLocalCacheValue(String key, dynamic value) {
    return switch (key) {
      'blackMids' || 'dynamicsBlockedMids' =>
        value is List ? value.whereType<int>().toSet() : value,
      'whitelistMids' ||
      'recommendBlockedMids' ||
      'replyBlockedMids' ||
      'remarkMids' =>
        value is Map
            ? value.map(
                (k, v) =>
                    MapEntry(k.toString(), v is String ? v : v.toString()),
              )
            : value,
      _ => value,
    };
  }

  static Future<void> flushPreferences() async {
    await Future.wait([setting.flush(), video.flush(), localCache.flush()]);
  }

  static Future<List<void>> compact() {
    return Future.wait([
      userInfo.compact(),
      historyWord.compact(),
      localCache.compact(),
      setting.compact(),
      video.compact(),
      Accounts.account.compact(),
      watchProgress.compact(),
      ?reply?.compact(),
    ]);
  }

  static Future<List<void>> close() async {
    await WriteBuffer.flushAll();
    return Future.wait([
      userInfo.close(),
      historyWord.close(),
      localCache.close(),
      setting.close(),
      video.close(),
      Accounts.close(),
      watchProgress.close(),
      ?reply?.close(),
    ]);
  }

  static Future<List<void>> clear() {
    return Future.wait([
      userInfo.clear(),
      historyWord.clear(),
      localCache.clear(),
      setting.clear(),
      video.clear(),
      Accounts.clear(),
      watchProgress.clear(),
      ?reply?.clear(),
    ]);
  }

  static int _intStrDescKeyComparator(dynamic k1, dynamic k2) {
    if (k1 is int) {
      if (k2 is int) {
        return k2.compareTo(k1);
      } else {
        return -1;
      }
    } else if (k2 is String) {
      final lenCompare = k2.length.compareTo((k1 as String).length);
      if (lenCompare == 0) {
        return k2.compareTo(k1);
      } else {
        return lenCompare;
      }
    } else {
      return 1;
    }
  }
}
