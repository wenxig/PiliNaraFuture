import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';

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
  static final exportableLocalCacheKeys = Set<String>.unmodifiable({
    for (final entry in policies.entries)
      if (entry.key.startsWith('localCache.') &&
          entry.value == BackupPolicy.standard)
        entry.key.substring('localCache.'.length),
  });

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
    await prepareSettingsImport(map).apply(merge: merge);
  }

  static SettingsImport prepareSettingsImport(Map<String, dynamic> map) {
    final data = SettingsTransfer.normalize(map);
    final values = <String, Object?>{
      for (final e in data.settings.entries)
        if (_portable(e.key) ||
            e.key == SettingBoxKey.bangumiAppAuth && e.value == false)
          e.key: e.value,
    };
    void validate(String address, Object? value) {
      final valid = switch (registeredFields[address]) {
        AuthorsKey() =>
          value is List &&
              value.every(
                (item) =>
                    item is Map &&
                    int.tryParse(item['mid'].toString()) != null &&
                    item['speed'] is num &&
                    (item['speed'] as num).isFinite &&
                    (item['speed'] as num) > 0,
              ),
        SpeedsKey() =>
          value is List &&
              value.every((item) => item is num && item.isFinite && item > 0),
        RepeatKey() =>
          value is int && value >= 0 && value < RepeatKey.modes.length,
        TextKey() => value is String,
        IntKey k => value is int && k.valid(value),
        DoubleKey k => value is num && k.valid(value),
        BoolKey() => value is bool,
        BackgroundKey() => value is int && (value == 0 || value == 1),
        null => storedFields[address]?.accepts(value) ?? true,
      };
      if (!valid) throw FormatException('设置值无效 $address');
    }

    values.forEach(validate);
    for (final address in registeredFields.keys) {
      if (!address.contains('.') ||
          address.startsWith('video.') ||
          address.startsWith('localCache.')) {
        continue;
      }
      final parts = address.split('.');
      Object? item = values;
      var present = true;
      for (final part in parts) {
        if (item is! Map) throw FormatException('设置结构无效 $address');
        if (!item.containsKey(part)) {
          present = false;
          break;
        }
        item = item[part];
      }
      if (present) validate(address, item);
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
    if (values.isEmpty && videos.isEmpty && cache.isEmpty) {
      throw const FormatException('没有可恢复的设置');
    }
    videos.forEach((key, value) => validate('video.$key', value));
    cache.forEach((key, value) => validate('localCache.$key', value));
    final snapshot = jsonDecode(exportAllSettings());
    final reset = <String>[
      for (final k in setting.keys.whereType<String>())
        if (_portable(k) && !values.containsKey(k)) k,
      if (data.video != null)
        for (final k in video.keys.whereType<String>())
          if (policies['video.$k'] == BackupPolicy.standard &&
              !videos.containsKey(k))
            'video.$k',
    ];
    final changed = <String>[
      for (final e in values.entries)
        if (!const DeepCollectionEquality().equals(setting.get(e.key), e.value))
          e.key,
      for (final e in videos.entries)
        if (!const DeepCollectionEquality().equals(video.get(e.key), e.value))
          'video.${e.key}',
      for (final e in cache.entries)
        if (!const DeepCollectionEquality().equals(
          localCache.get(e.key),
          e.value,
        ))
          'localCache.${e.key}',
    ];
    final raw = map['setting'] ?? map['settings'] ?? map;
    final skipped =
        (raw is Map
            ? SettingsTransfer.privateKeys.where(raw.containsKey).length
            : 0) +
        data.settings.length -
        values.length +
        (data.video?.length ?? 0) -
        videos.length +
        (data.localCache?.length ?? 0) -
        cache.length;
    return SettingsImport(changed, reset, skipped, (merge) async {
      await flushPreferences();
      final batch = await _batch();
      await batch.commit(() {
        if (!const DeepCollectionEquality().equals(
          snapshot,
          jsonDecode(exportAllSettings()),
        )) {
          throw StateError('设置已发生变化，请重新预览');
        }
        return {
          'setting': {
            if (!merge)
              for (final k in reset)
                if (!k.startsWith('video.')) k: null,
            for (final entry in values.entries)
              entry.key:
                  merge && entry.value is Map && setting.get(entry.key) is Map
                  ? {...setting.get(entry.key) as Map, ...entry.value as Map}
                  : entry.value,
          },
          if (data.video != null)
            'video': {
              if (!merge)
                for (final k in reset)
                  if (k.startsWith('video.')) k.substring(6): null,
              ...videos,
            },
          'localCache': cache,
        };
      });
    });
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
    await CoalescingWriter.flushAll();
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

final class SettingsImport {
  SettingsImport(
    List<String> changes,
    List<String> resets,
    this.skipped,
    this._apply,
  ) : changes = List.unmodifiable(changes),
      resets = List.unmodifiable(resets);
  final List<String> changes, resets;
  final int skipped;
  final Future<void> Function(bool) _apply;
  Future<void> apply({required bool merge}) => _apply(merge);
}
