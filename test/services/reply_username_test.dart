import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/replies/data/review_preferences.dart';
import 'package:pilinarafuture/features/replies/domain/rules.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('昵称规则不匹配正文，并遵守 UP 主保留设置', () async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
    addTearDown(Hive.close);
    await localBoxes.setting.put(SettingBoxKey.banWordForReplyUpName, '^bot');
    await localBoxes.setting.put(SettingBoxKey.keepUpOwnerReply, true);
    final rules = reviewPreferences.rules();
    ReplySample sample(String name, {bool owner = false}) =>
        ReplySample('1', '2', '3', name, '', 'bot', const [], owner: owner);
    expect(rules.match(sample('Bot123')), ReplyRule.keyword);
    expect(rules.match(sample('普通用户')), isNull);
    expect(rules.match(sample('Bot123', owner: true)), ReplyRule.owner);
  });
}
