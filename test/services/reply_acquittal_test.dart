import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/features/replies/domain/hidden.dart';
import 'package:pilinarafuture/features/replies/presentation/ai_reply_filter.dart';
import 'package:pilinarafuture/features/replies/presentation/filtered_replies.dart';
import 'package:pilinarafuture/pages/setting/pages/ai_reply_log.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

import '../support/review_models.dart';

const ai = ReplySample(
  '101',
  '456',
  '789',
  '旅途中的大肥鱼',
  '',
  '具体来说，这个问题没有标准答案。关键是找到适合自己的方式。',
  [],
  replyType: 1,
  rootId: '92',
);
const rule = ReplySample(
  '102',
  '456',
  '790',
  '另一位用户',
  '',
  'rule_keyword',
  [],
  replyType: 1,
  rootId: '93',
);
const other = ReplySample(
  '103',
  '457',
  '791',
  '不同视频',
  '',
  'rule_keyword',
  [],
  replyType: 1,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('reply-acquittal');
    appSupportDirPath = directory.path;
    await installReviewFixtures(directory);
    Hive.init(directory.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
    await ReplyFeedback.records;
    await Hive.openBox<bool>('aiReplyAcquittals');
  });
  setUp(() async {
    await (await ReplyFeedback.records).clear();
    await (await Hive.openBox<bool>('aiReplyAcquittals')).clear();
    await localBoxes.setting.putAll({
      SettingBoxKey.banWordForReply: 'rule_keyword',
      'aiReplyFilter': {
        'enabled': true,
        'textHighThreshold': 60,
        'baselineEnabled': false,
        'logging': true,
      },
    });
  });
  tearDownAll(() async {
    await ReplyFilter.shutdown();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('one page produces one notification, unchanged rows none, changed rules refresh the count', () async {
    final filter = ReplyFilter();
    addTearDown(filter.dispose);
    var changes = 0;
    filter.filteredChanges.addListener(() => changes++);
    for (var i = 0; i < 2; i++) {
      final input = [rule, other];
      filter.prune(input, (row) => row);
      expect(input, isEmpty);
      expect(changes, 1);
    }
    expect(filter.filteredCount('456', replyType: 1, rootId: '93'), 1);
    expect(filter.filteredCount('456', replyType: 11), 0);
    expect(filter.filteredCount('456', rootId: '92'), 0);
    await prefs.write(K.banWordForReply.to('different'));
    await Future<void>.delayed(Duration.zero);
    expect(changes, 2);
    expect(filter.filteredCount('456'), 0);
    expect(filter.filteredFor('457'), isEmpty);
  });

  test(
    'rule changes keep the intro context and an independent blocked reason',
    () async {
      await prefs.write(K.filterIntro.to(true));
      addTearDown(() => prefs.write(K.filterIntro.clear));
      addTearDown(() => prefs.write(K.blackMids.clear));
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      filter
        ..prune([rule], (row) => row, intro: rule.text)
        ..prune([other], (row) => row);
      await prefs.write(K.blackMids.to({791}));
      await prefs.write(K.banWordForReply.to('unmatched'));
      await Future<void>.delayed(Duration.zero);
      expect(filter.filteredFor('456').single.decision['reason'], '评论复制简介');
      expect(filter.filteredFor('457').single.decision['reason'], '全局黑名单');
      await prefs.write(K.filterIntro.to(false));
      await Future<void>.delayed(Duration.zero);
      expect(filter.filteredFor('456'), isEmpty);
      expect(filter.filteredCount('457'), 1);
    },
  );

  test('eviction and refreshing a record update both subject indexes', () {
    final hidden = HiddenReplies(limit: 2);
    FilteredReply row(ReplySample sample, String reason) =>
        FilteredReply(sample, {'reason': reason});
    hidden
      ..remember(row(ai, 'first'))
      ..remember(row(other, 'second'))
      ..remember(row(ai, 'new'))
      ..remember(row(rule, 'third'));
    expect(hidden.count('457'), 0);
    expect(hidden.rows('457'), isEmpty);
    expect(hidden.count('456'), 2);
    expect(hidden.rows('456').map((r) => r.sample), [rule, ai]);
    expect(hidden.rows('456', rootId: '92').single.decision['reason'], 'new');
    expect(hidden.remove(('456', '102')), isTrue);
    expect(hidden.count('456'), 1);
    expect(hidden.clear(), isTrue);
    expect(hidden.count('456'), 0);
  });

  test('changing accounts invalidates unfinished work and clears only transient history', () async {
    final filter = ReplyFilter.instance;
    addTearDown(ReplyFilter.shutdown);
    final verdict = await filter.evaluate(ai);
    await filter.acquit(ai.toJson(), verdict);
    filter.prune([rule], (row) => row);
    expect(filter.logs.value, isNotEmpty);
    expect(filter.filteredFor('456'), hasLength(1));
    expect(filter.isAcquitted(('456', '101')), isTrue);
    final pending = filter.evaluate(other, manual: true);
    ReplyFilter.accountChanged();
    expect((await pending)['cancelled'], isTrue);
    expect(filter.logs.value, isEmpty);
    expect(filter.filteredFor('456'), isEmpty);
    expect(filter.isAcquitted(('456', '101')), isFalse);
    expect((await filter.evaluate(ai))['acquitted'], isTrue);
    expect((await ReplyFeedback.records).length, 1);
  });

  test(
    'shutdown drains submitted feedback and cancels outstanding reviews',
    () async {
      final filter = ReplyFilter.instance;
      final verdict = await filter.evaluate(ai);
      final write = filter.acquit(ai.toJson(), verdict);
      final pending = filter.evaluate(rule);
      final end = ReplyFilter.shutdown();
      expect(end, same(filter.close()));
      await end;
      await write;
      expect((await pending)['cancelled'], isTrue);
      expect((await filter.evaluate(ai))['cancelled'], isTrue);
      expect(await ReplyFeedback.isAcquitted(('456', '101')), isTrue);
      final next = ReplyFilter.instance;
      addTearDown(ReplyFilter.shutdown);
      expect(next, isNot(same(filter)));
      expect(next.logs.value, isEmpty);
    },
  );

  test('tracks rule and AI reasons independently of the log and scopes by video and thread', () async {
    final filter = ReplyFilter();
    addTearDown(filter.dispose);
    await filter.update({'logging': false});
    final rows = [rule, other, ai];
    filter.prune(rows, (row) => row);
    expect(rows, [ai]);
    final verdict = await filter.evaluate(ai);
    expect(verdict['filtered'], isTrue);
    expect(filter.logs.value, isEmpty);
    final list = filter.filteredFor('456', replyType: 1);
    expect(list.map((row) => row.sample), [ai, rule]);
    expect(list.last.decision['reason'], '命中评论关键词');
    expect(filter.canAcquit(rule.toJson(), list.last.decision), isFalse);
    expect(filter.filteredFor('456', rootId: '92').single.sample, ai);
    expect(filter.filteredFor('456', replyType: 11), isEmpty);
    expect(filter.filteredFor('457').single.sample, other);
  });

  test('acquits once, preserves the original verdict, exports both types and never bypasses rules', () async {
    final filter = ReplyFilter();
    addTearDown(filter.dispose);
    final verdict = await filter.evaluate(ai);
    expect(verdict['filtered'], isTrue);
    final log = filter.logs.value.single;
    await Future.wait([
      filter.acquit(ai.toJson(), verdict),
      filter.acquit(ai.toJson(), log),
    ]);
    expect(filter.filteredFor('456'), isEmpty);
    expect((await filter.evaluate(ai))['filtered'], isFalse);
    expect((await filter.evaluate(ai))['acquitted'], isTrue);
    expect(filter.logs.value.single['filtered'], isTrue);
    expect(await ReplyFeedback.isMarked(ai), isFalse);
    final feedback = await ReplyFeedback.records;
    expect(feedback.length, 1);
    final row = jsonDecode(feedback.values.single) as Map;
    expect(row['type'], '错误屏蔽');
    expect(row['comment']['text'], ai.text);
    expect(row['reason'], verdict['reason']);
    await ReplyFeedback.mark(other, Future.value(const {}));

    final exported = await ReplyFeedback.export(
      save: (bytes) async {
        final zip = ZipDecoder().decodeBytes(bytes);
        final data = utf8.decode(zip.findFile('records.jsonl')!.content);
        final entries = data.trim().split('\n').map(jsonDecode);
        expect(entries.map((dynamic r) => r['type']), ['错误屏蔽', '标记为 AI 评论']);
        return true;
      },
      openIssue: () async {},
    );
    expect(exported, isTrue);
    expect(feedback.values, isEmpty);
    await (await Hive.openBox<bool>('aiReplyAcquittals')).close();

    final reopened = ReplyFilter();
    addTearDown(reopened.dispose);
    expect((await reopened.evaluate(ai))['filtered'], isFalse);
    expect(reopened.isAcquitted(('456', '101')), isTrue);
    await localBoxes.setting.put(SettingBoxKey.banWordForReply, '关键');
    final rows = [ai];
    reopened.prune(rows, (row) => row);
    expect(rows, isEmpty);
    expect((await reopened.evaluate(ai))['origin'], 'rule');
    expect((await reopened.evaluate(ai))['filtered'], isTrue);
  });

  testWidgets('filter sheet and log share acquittal and restore the row', (
    tester,
  ) async {
    late final ReplyFilter filter;
    await tester.runAsync(() async {
      filter = ReplyFilter.instance;
      await filter.update({'enabled': true, 'textHighThreshold': 60});
      filter.prune([rule], (row) => row);
      expect((await filter.evaluate(ai))['filtered'], isTrue);
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: FlutterSmartDialog.init(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                const AiReplyFilter(sample: ai, child: Text('原位评论')),
                const FilteredRepliesButton(oid: '456', replyType: 1),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AiReplyLogPage(),
                    ),
                  ),
                  child: const Text('测试日志入口'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('原位评论'), findsNothing);
    await tester.tap(find.byType(FilteredRepliesButton));
    await tester.pumpAndSettle();
    expect(find.text('规则 · 命中评论关键词'), findsOneWidget);
    expect(find.text(ai.text), findsOneWidget);
    expect(find.text('平反'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('测试日志入口'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '已保留'));
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的日志'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '已过滤'));
    await tester.pumpAndSettle();
    expect(find.text('平反'), findsOneWidget);
    await tester.runAsync(() async {
      final changed = Completer<void>();
      void listener() => changed.complete();
      filter.logs.addListener(listener);
      await tester.tap(find.text('平反'));
      try {
        await changed.future.timeout(const Duration(seconds: 5));
      } finally {
        filter.logs.removeListener(listener);
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的日志'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '错误屏蔽'));
    await tester.pumpAndSettle();
    expect(find.text('评论 101 · 错误屏蔽'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('原位评论'), findsOneWidget);

    await tester.tap(find.byType(FilteredRepliesButton));
    await tester.pumpAndSettle();
    expect(find.text('规则 · 命中评论关键词'), findsOneWidget);
    expect(find.text('平反'), findsNothing);
  });
}
