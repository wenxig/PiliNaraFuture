import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';

Future<LocalBoxes> _memory(String name) async {
  Future<Box<dynamic>> open(String suffix) =>
      Hive.openBox('$name-$suffix', bytes: Uint8List(0));
  return LocalBoxes()
    ..setting = await open('setting')
    ..video = await open('video')
    ..localCache = await open('cache');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Hive.close);

  test('observers handle nested changes, stored keys and teardown in one subscription per box', () async {
    final handles = await _memory('subscriptions');
    final store = Settings(handles);
    final events = <String>[];
    final detach = store.observe({
      K.articleFontSize: () => events.add('font'),
      K.rcmdSources: () => events.add('sources'),
      K.saveReply: () => events.add('reply'),
    });
    expect(events, isEmpty);
    await store.write(K.articleFontSize.to(19));
    await handles.setting.put('articleReadingSettings', {
      'fontSize': 19,
      'color': 2,
    });
    await store.write(K.rcmdSources.to(['one']));
    await store.write(K.rcmdSources.to(['one']));
    await store.write(K.rcmdSources.to(['two']));
    await store.write(K.saveReply.to(false));
    await store.write(K.articleFontSize.clear);
    await Future<void>.delayed(Duration.zero);
    expect(events, ['font', 'sources', 'sources', 'reply', 'font']);
    detach();
    detach();
    await store.write(K.articleFontSize.to(20));
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(5));
  });

  test(
    'a settings store and its export only touch the injected boxes',
    () async {
      final a = await _memory('first');
      final b = await _memory('second');
      final first = Settings(a);
      final second = Settings(b);
      await first.write(K.articleFontSize.to(19));
      await second.write(K.articleFontSize.to(22));
      expect(first.read(K.articleFontSize), 19);
      expect(second.read(K.articleFontSize), 22);
      final output = jsonDecode(
        LocalStorage(a, AccountRecords()).exportAllSettings(),
      );
      expect(output['setting']['articleReadingSettings']['fontSize'], 19);
      await first.clearAll();
      expect(second.read(K.articleFontSize), 22);
      expect(first.read(K.articleFontSize), 17);
    },
  );

  test('every schema field still addresses the original Hive key', () async {
    final handles = await _memory('inventory');
    final settings = Settings(handles);
    for (final field in [...storedFields.values, ...registeredFields.values]) {
      final address = field.address;
      final parts = address.split('.');
      final Box<dynamic> source;
      if (address.startsWith('video.')) {
        source = handles.video;
        parts.removeAt(0);
      } else if (address.startsWith('localCache.')) {
        source = handles.localCache;
        parts.removeAt(0);
      } else {
        source = handles.setting;
      }
      final root = parts.removeAt(0);
      Object value = 42;
      for (final segment in parts.reversed) {
        value = {segment: value};
      }
      expect(settings.contains(field), isFalse, reason: address);
      await source.put(root, value);
      expect(settings.contains(field), isTrue, reason: address);
      await settings.write(field.clear);
      expect(settings.contains(field), isFalse, reason: address);
      await source.delete(root);
    }
  });

  test('an invalid batch cannot write even its first field', () async {
    final handles = await _memory('batch');
    final settings = Settings(handles);
    for (final other in [K.saveReply.to(true), K.historyPause.to(true)]) {
      await expectLater(
        settings.writeAll([K.saveReply.to(false), other]),
        throwsArgumentError,
      );
      expect(settings.contains(K.saveReply), isFalse);
      expect(settings.contains(K.historyPause), isFalse);
    }
  });
}
