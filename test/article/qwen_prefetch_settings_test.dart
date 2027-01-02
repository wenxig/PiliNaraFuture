// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:typed_data';

import 'package:pilinarafuture/pages/article/listen/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox(
      'qwen-prefetch',
      bytes: Uint8List(0),
    );
  });
  setUp(() async {
    await localBoxes.setting.clear();
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDownAll(() => localBoxes.setting.close());

  test('prefetch defaults to five and persists a selected value', () async {
    expect((await ArticleSpeechSettings.load()).qwenPrefetchParagraphs, 5);
    final settings = ArticleSpeechSettings()..qwenPrefetchParagraphs = 15;
    await settings.save();
    expect((await ArticleSpeechSettings.load()).qwenPrefetchParagraphs, 15);
  });

  test(
    'imported prefetch values are constrained to the supported range',
    () async {
      await localBoxes.setting.put('articleSpeechSettings', {
        'qwenPrefetchParagraphs': 99,
      });
      expect((await ArticleSpeechSettings.load()).qwenPrefetchParagraphs, 15);
      await localBoxes.setting.put('articleSpeechSettings', {
        'qwenPrefetchParagraphs': -1,
      });
      expect((await ArticleSpeechSettings.load()).qwenPrefetchParagraphs, 0);
    },
  );
}
