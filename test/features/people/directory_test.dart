import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';

void main() {
  late Box<dynamic> box;
  late PeopleDirectory directory;
  setUpAll(() async {
    final path = await Directory.systemTemp.createTemp('pili-people');
    Hive.init(path.path);
    appStorage.regAdapter();
    box = await Hive.openBox('localCache');
    addTearDown(() async {
      await Hive.close();
      await path.delete(recursive: true);
    });
  });
  setUp(() async {
    await box.clear();
    directory = PeopleDirectory(Settings(LocalBoxes()..localCache = box));
  });

  test(
    'readers retain a snapshot while other readers observe imports',
    () async {
      await directory.block(27);
      final old = directory.visibility;
      expect(old.accepts(27), isFalse);
      expect(directory.blocked, same(old.blocked));
      expect(old.blocked.clear, throwsUnsupportedError);
      await directory.allow(mid: 27, name: '  ');
      expect(directory.visibility.accepts(27), isTrue);
      expect(directory.allowed[27], 'UID:27');
      expect(old.accepts(27), isFalse);
      await box.put('whitelistMids', <int>{38});
      expect(directory.allowed, {38: 'UID:38'});
      await box.delete('blackMids');
      expect(directory.blocked, isEmpty);
      expect(old.blocked, {27});
    },
  );

  test('validate the full import before replacing any local IDs', () async {
    await directory.restoreBlocked([1, 1, 3]);
    await expectLater(
      directory.restoreBlocked([2, 'bad']),
      throwsFormatException,
    );
    expect(directory.blocked, {1, 3});
    await Future.wait([directory.block(5), directory.block(6)]);
    expect(directory.blocked, {1, 3, 5, 6});
    await directory.unblock(1);
    expect(directory.blocked, {3, 5, 6});
    await directory.restoreBlocked([]);
    expect(directory.blocked, isEmpty);
  });

  test(
    'scopes are independent and remarks keep internal line breaks',
    () async {
      await directory.hideRecommendations(3, 'a');
      await directory.hideDynamics(2);
      await directory.hideReplies(4, 'b');
      await directory.setRemark(5, ' hello\n world ');
      expect(directory.hiddenRecommendations, {3: 'a'});
      expect(directory.hiddenDynamics, {2});
      expect(directory.hiddenReplies, {4: 'b'});
      expect(directory.remarks, {5: 'hello\n world'});
      expect(() => directory.remarks[5] = 'changed', throwsUnsupportedError);
      await directory.setRemark(5, '  ');
      expect(directory.remarks, isEmpty);
      expect(directory.blocked, isEmpty);
    },
  );
}
