import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/replies/data/feedback_marks.dart';

void main() {
  late Directory temp;
  late Box<String> box;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('feedback-marks');
    Hive.init(temp.path);
    box = await Hive.openBox<String>('feedback');
  });
  tearDown(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });
  String mark(int id, {bool restore = false}) => jsonEncode({
    'comment': {'oid': 42, 'rpid': '$id'},
    if (restore) 'type': '错误屏蔽',
  });
  test('duplicates, edits and legacy records track the open box', () async {
    await box.putAll({
      1: mark(1),
      2: mark(1),
      3: mark(2, restore: true),
      4: 'bad',
      5: '[]',
      6: '{"comment":{}}',
    });
    final index = FeedbackMarks(box);
    expect(FeedbackMarks(box), same(index));
    expect(index.lookup('42', '1'), isNull);
    expect(await index.contains('42', '1'), isTrue);
    expect(index.lookup('42', '1'), isTrue);
    expect(index.lookup('42', '2'), isFalse);
    expect(await index.contains('42', '2'), isFalse);
    expect(await index.contains('24', '1'), isFalse);
    await box.delete(1);
    expect(await index.contains('42', '1'), isTrue);
    await box.put(2, mark(3));
    expect(await index.contains('42', '1'), isFalse);
    expect(await index.contains('42', '3'), isTrue);
    await box.clear();
    expect(await index.contains('42', '3'), isFalse);
    await box.close();
    expect(index.lookup('42', '1'), isNull);
    box = await Hive.openBox<String>('feedback');
    expect(FeedbackMarks(box), isNot(same(index)));
  });
  test(
    'marks and exports can change rows while a shared initial scan yields',
    () async {
      await box.putAll({for (int i = 1; i <= 640; i++) i: mark(i)});
      final index = FeedbackMarks(box);
      var ready = false;
      final initial = index
          .contains('42', '11')
          .whenComplete(() => ready = true);
      await Future<void>.delayed(Duration.zero);
      expect(ready, isFalse);
      expect(index.lookup('42', '11'), isNull);
      await box.deleteAll([11, 640]);
      await box.put(633, mark(799));
      await box.add(mark(777));
      await initial;
      for (final i in [11, 640, 633]) {
        expect(await index.contains('42', '$i'), isFalse);
      }
      for (final i in [100, 639, 777, 799]) {
        expect(await index.contains('42', '$i'), isTrue);
      }
      await box.delete(633);
      expect(await index.contains('42', '799'), isFalse);
    },
  );
}
