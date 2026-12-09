import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/common/widgets/ai_reply_filter.dart';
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
    await ReplyFeedback.records;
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
    'runs the model review and preserves its captured configuration and log',
    () async {
      final filter = ReplyFilter();
      expect((await filter.evaluate(sample))['confidence'], isNull);
      await filter.update({'enabled': true});
      final decision = filter.evaluate(sample);
      await filter.update({'textHighThreshold': 95});
      final result = await decision;
      expect(result['config']['textLowThreshold'], 50);
      expect(result['config']['textHighThreshold'], 73);
      expect(result['decisions']['text']['likeDeepSeek'], true);
      expect(result['decisions']['username']['label'], 'avatar_match');
      expect(result['decisions']['image']['skipped'], isNotNull);
      expect(result['confidence'], inInclusiveRange(50, 73));
      expect(result['filtered'], true);
      expect(filter.logs.value.first['comment'], sample.toJson());
      const unknownAuthor = ReplySample(
        '2',
        '456',
        '10',
        '',
        '',
        '首先，我建议你试试！',
        [],
      );
      final fallback = await filter.evaluate(unknownAuthor);
      expect(fallback['filtered'], false);
      expect(fallback['decisions']['image']['skipped'], '头像为空');
      await filter.update({'textHighThreshold': 70});
      final direct = await filter.evaluate(unknownAuthor);
      expect(direct['filtered'], true);
      expect(direct['decisions']['username']['skipped'], contains('直接过滤'));
      await filter.update({'textHighThreshold': 95});
      await filter.update({'textLowThreshold': 80});
      expect((await filter.evaluate(sample))['filtered'], false);
      // Returning to a previously evaluated row must not flash it for a frame.
      bool? cached;
      filter
          .evaluate(sample)
          .then((value) => cached = value['filtered'] as bool);
      expect(cached, false);
    },
  );

  test('uses the model decision boundary as the 50% confidence point', () {
    expect(ReplyFilter.defaults['textLowThreshold'], 50);
    expect(ReplyFilter.defaults['textHighThreshold'], 73);
    expect(ReplyFilter.defaults['imageThreshold'], 50);
    expect(ReplyFilter.textConfidence(-0.65, -0.65), 50);
    expect(ReplyFilter.textConfidence(0.35, -0.65), closeTo(73.1, 0.2));
  });

  testWidgets('marking a comment shows a saved state and stores the comment', (
    tester,
  ) async {
    const markedSample = ReplySample(
      'marker-987',
      'marker-video',
      'marker-user',
      '测试用户',
      '',
      '',
      [],
    );
    await tester.runAsync(
      () => GStorage.setting.put('aiReplyFilter', {'enabled': false}),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AiReplyFilter(
            sample: markedSample,
            child: MarkAiReply(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => tester.tap(find.byTooltip('标记为 AI 评论')));
    // Hive writes to a real file while widget frames use the fake clock.
    for (var frame = 0; frame < 100; frame++) {
      await tester.pump();
      if (find.byTooltip('已标记为 AI 评论').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }

    expect(find.byTooltip('已标记为 AI 评论'), findsOneWidget);
    expect(find.byIcon(Icons.smart_toy), findsOneWidget);
    expect(await ReplyFeedback.isMarked(markedSample), true);
  });

  test('cancel and failed save preserve records, successful export keeps concurrent marks', () async {
    await (await ReplyFeedback.records).clear();
    final decision = Future.value(<String, dynamic>{
      'config': {'textLowThreshold': 50, 'textHighThreshold': 73},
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
          expect(record['config']['textLowThreshold'], 50);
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
    expect(await ReplyFeedback.isMarked(sample), true);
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
