import 'dart:typed_data';

import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/user/info.dart';

/// One instance per open profile. Readers can depend on the handles without
/// depending on startup, account activation, backups or shutdown.
final class LocalBoxes {
  late final Box<UserInfoData> userInfo;
  static const _profileKey = 'userInfoCache';
  UserInfoData? get cachedProfile => userInfo.get(_profileKey);
  Future<void> cacheProfile(UserInfoData profile) =>
      userInfo.put(_profileKey, profile);
  Future<void> clearProfile() => userInfo.delete(_profileKey);

  late final Box<dynamic> historyWord;
  late final Box<dynamic> localCache;
  late final Box<dynamic> setting;
  late final Box<dynamic> video;
  late final Box<int> watchProgress;
  late final Box<Uint8List>? reply;
}

final localBoxes = LocalBoxes();
