import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/services/ai_reply/feedback.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';
import 'package:pilinarafuture/services/ai_reply/worker.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';

void main() {
  late Directory directory;
  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('ai-reply-test');
    appSupportDirPath = directory.path;
    Hive.init(directory.path);
    GStorage.setting = await Hive.openBox('setting');
  });
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  const sample = ReplySample(
    '123',
    '456',
    '789',
    '旅途中的大肥鱼',
    '',
    '首先，我建议你试试！',
    [],
  );
  test(
    'run embedded models and preserve original configuration on feedback',
    () async {
      final filter = ReplyFilter();
      expect((await filter.evaluate(sample))['score'], isNull);
      await filter.update({'enabled': true});
      final decision = filter.evaluate(sample);
      await filter.update({'threshold': 99});
      final result = await decision;
      expect(result['config']['threshold'], 75);
      expect(result['decisions']['text']['likeDeepSeek'], true);
      expect(result['decisions']['username']['label'], 'avatar_match');
      expect(result['decisions']['image']['skipped'], isNotNull);
      expect(result['score'], 90);
      expect(result['filtered'], true);
      expect((await filter.evaluate(sample))['filtered'], false);
      // Returning to a previously evaluated row must not flash it for a frame.
      bool? cached;
      filter
          .evaluate(sample)
          .then((value) => cached = value['filtered'] as bool);
      expect(cached, false);
    },
  );

  test('missing models only redistribute weight when configured', () {
    final decisions = {
      'image': {'present': 0.8},
      'text': {'error': 'unavailable'},
    };
    final config = Map<String, dynamic>.of(ReplyFilter.defaults);
    expect(ReplyFilter.weightedScore(decisions, config), 8);
    config['normalize'] = true;
    expect(ReplyFilter.weightedScore(decisions, config), 80);
    expect(ReplyFilter.weightedScore({}, config), isNull);
  });

  test('cancel and failed save preserve records, successful export keeps concurrent marks', () async {
    final decision = Future.value(<String, dynamic>{
      'config': {'threshold': 75},
      'decisions': {
        'text': {'score': 0.3},
      },
    });
    await ReplyFeedback.mark(sample, decision);
    final box = await ReplyFeedback.records;
    var opened = false;
    Future<void> openIssue() async {
      opened = true;
    }

    expect(
      await ReplyFeedback.export(
        save: (_) async => false,
        openIssue: openIssue,
      ),
      false,
    );
    await expectLater(
      ReplyFeedback.export(
        save: (_) => throw const FileSystemException('full disk'),
        openIssue: openIssue,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(box.length, 1);
    expect(opened, false);
    final originalKey = box.keys.single;
    expect(
      await ReplyFeedback.export(
        save: (bytes) async {
          final file = ZipDecoder().decodeBytes(bytes).single;
          final record = jsonDecode(utf8.decode(file.content));
          expect(record['comment'], sample.toJson());
          expect(record['config']['threshold'], 75);
          expect(record['decisions']['text']['score'], 0.3);
          await ReplyFeedback.mark(sample, decision);
          return true;
        },
        openIssue: openIssue,
      ),
      true,
    );
    expect(box.length, 1);
    expect(box.containsKey(originalKey), false);
    expect(opened, true);
  });

  final encoder = Platform.environment['ANTI_DEEPSEEK_TEST_ENCODER'];
  if (encoder != null) {
    test('release avatar model returns probability', () async {
      final result = await ReplyInferenceWorker().predict(
        encoder: encoder,
        avatar: File('assets/images/logo/logo_2.png').absolute.path,
      );
      expect(result['image']?['present'], inInclusiveRange(0, 1));
    });
  }
}
