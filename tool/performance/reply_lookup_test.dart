import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

void main() {
  test(
    'review hits and local feedback lookups on rebuilt comment rows',
    () async {
      final directory = await Directory.systemTemp.createTemp('review-bench');
      appSupportDirPath = directory.path;
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      localBoxes.setting = await Hive.openBox('setting');
      localBoxes.localCache = await Hive.openBox('localCache');
      final feedback = await ReplyFeedback.records;
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      await filter.update({'enabled': false});
      final intro = '视频简介示例内容' * 100;
      ReplySample sample(int i) => ReplySample(
        '$i',
        '123',
        '${i % 50}',
        '用户$i',
        'avatar/${i % 50}',
        '测试 $i @甲 @乙，${'正文' * 30}',
        ['p/$i'],
        ctime: 1,
        level: 3,
        replyType: 1,
        mentions: {'甲', '乙'},
      );
      await feedback.addAll(
        List.generate(
          1000,
          (i) => jsonEncode({
            'comment': sample(i).toJson(),
            'type': '标记为 AI 评论',
          }),
        ),
      );
      bool visible() => true;
      final reviews = List.generate(
        200,
        (i) => filter.watch(sample(i), visible, intro: intro),
      );
      await Future.wait(reviews.map((r) => r.decision));
      final rebuild = <int>[], lookup = <int>[], event = <int>[];
      for (var round = 0; round < 9; round++) {
        var hits = 0;
        final clock = Stopwatch()..start();
        for (var i = 0; i < 8000; ++i) {
          final row = i % reviews.length;
          if (identical(
            reviews[row],
            filter.watch(sample(row), visible, intro: intro),
          )) {
            hits++;
          }
        }
        rebuild.add(clock.elapsedMicroseconds);
        expect(hits, 8000);
        clock.reset();
        final turn = Future<int>(() => clock.elapsedMicroseconds);
        final marks = await Future.wait(
          List.generate(60, (i) => ReplyFeedback.isMarked(sample(970 + i))),
        );
        lookup.add(clock.elapsedMicroseconds);
        event.add(await turn);
        expect(marks.where((m) => m), hasLength(30));
      }
      for (final review in reviews) {
        filter.release(review, visible);
      }
      // ignore: avoid_print
      print('REVIEWS $rebuild FEEDBACK $lookup EVENT $event');
    },
  );
}
