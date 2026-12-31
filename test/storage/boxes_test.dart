import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';

Future<LocalBoxes> _memory(String name) async {
  Future<Box> open(String suffix) =>
      Hive.openBox('$name-$suffix', bytes: Uint8List(0));
  return LocalBoxes()
    ..setting = await open('setting')
    ..video = await open('video')
    ..localCache = await open('cache');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Hive.close);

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
      final output = jsonDecode(LocalStorage(a).exportAllSettings());
      expect(output['setting']['articleReadingSettings']['fontSize'], 19);
      await first.clearAll();
      expect(second.read(K.articleFontSize), 22);
      expect(first.read(K.articleFontSize), 17);
    },
  );
}
