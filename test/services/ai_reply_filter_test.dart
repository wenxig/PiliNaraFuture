import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:cached_network_image_ce/cached_network_image.dart'
    show DefaultCacheManager;
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/application/review.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/presentation/ai_reply_filter.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    as pb;
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

import '../support/review_models.dart';

void main() {
  late Directory directory;
  late Map<ReviewStage, InstalledModel> weights;
  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('ai-reply-test');
    appSupportDirPath = directory.path;
    weights = await installReviewFixtures(directory);
    Hive.init(directory.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
    await ReplyFeedback.records;
  });
  tearDownAll(() async {
    await ReplyFilter.shutdown();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  const sample = ReplySample(
    '123',
    '456',
    '789',
    '旅途中的大肥鱼',
    '',
    '具体来说，这个问题没有标准答案。关键是找到适合自己的方式。',
    [],
  );
  test(
    'goods links are filtered before pinned owner retention only when enabled',
    () async {
      const short = 'https://b23.tv/example';
      const target = 'https://gaoneng.bilibili.com/tetris/page';
      ReplySample grpc(pb.Url url) => ReplySample.grpc(
        pb.ReplyInfo(
          mid: Int64(42),
          ctime: Int64(1744675200),
          replyControl: pb.ReplyControl(isUpTop: true),
          content: pb.Content(message: short, urls: [MapEntry(short, url)]),
        ),
        upMid: 42,
      );
      ReplySample http(Map<String, dynamic> url) => ReplySample.http(
        ReplyItemModel.fromJson({
          'mid': 42,
          'content': {
            'message': short,
            'jump_url': {short: url},
          },
        }),
        upMid: 42,
        pinned: true,
      );
      final ads = [
        grpc(pb.Url(extra: pb.Url_Extra(goodsItemId: Int64(123)))),
        grpc(
          pb.Url(
            appUrlSchema:
                'bilibili://browser?url=${Uri.encodeComponent(target)}',
          ),
        ),
        grpc(pb.Url(extra: pb.Url_Extra(goodsClickReport: 'report'))),
        http({'pc_url': target}),
        http({
          'extra': {'goods_cm_control': '1'},
        }),
      ];
      final ordinary = [
        grpc(pb.Url(appUrlSchema: 'bilibili://video/123')),
        http({
          'extra': {'is_word_search': true},
        }),
      ];
      addTearDown(
        () => localBoxes.setting.delete(SettingBoxKey.antiGoodsReply),
      );
      for (final enabled in [true, false]) {
        await localBoxes.setting.put(SettingBoxKey.antiGoodsReply, enabled);
        final filter = ReplyFilter();
        addTearDown(filter.dispose);
        final rows = [...ads, ...ordinary];
        filter.prune(rows, (r) => r);
        expect(rows, [if (!enabled) ...ads, ...ordinary]);
      }
    },
  );

  test(
    'runs the model review and preserves its captured configuration and log',
    () async {
      final filter = ReplyFilter();
      expect(filter.enabled, ReplyFilter.supported);
      await filter.selectPreset('正文先行');
      await filter.update({'enabled': false});
      expect((await filter.evaluate(sample))['confidence'], isNull);
      await filter.update({'enabled': true});
      final decision = filter.evaluate(sample);
      await filter.update({'textHighThreshold': 95});
      final result = await decision;
      expect(result['config']['modelVersion'], 'v1.3.0');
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
        '具体来说，这个问题没有标准答案。关键是找到适合自己的方式。',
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

  test('defaults on but preserves an explicit AI filter opt-out', () async {
    await localBoxes.setting.delete('aiReplyFilter');
    final defaults = ReplyFilter();
    addTearDown(defaults.dispose);
    expect(defaults.config['enabled'], true);
    expect(defaults.config['preset'], '发送者先行');
    expect(defaults.config['baselineDate'], '2026-09-01');
    expect(localBoxes.setting.containsKey('aiReplyFilter'), false);

    await localBoxes.setting.put('aiReplyFilter', {
      'enabled': false,
      'baselineDate': '2026-07-01',
    });
    final optedOut = ReplyFilter();
    addTearDown(optedOut.dispose);
    expect(optedOut.config['enabled'], false);
    expect(optedOut.config['baselineDate'], '2026-07-01');
    await localBoxes.setting.delete('aiReplyFilter');
  });

  test(
    'baseline skips only automatic AI checks before local midnight',
    () async {
      await localBoxes.setting.put('aiReplyFilter', {
        'enabled': true,
        'baselineDate': '2026-02-31',
      });
      await localBoxes.setting.put(SettingBoxKey.banWordForReply, 'keyword');
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      expect(filter.config['baselineEnabled'], true);
      expect(filter.config['baselineDate'], '2026-09-01');
      final boundary = DateTime(2026, 9).millisecondsSinceEpoch ~/ 1000;
      ReplySample at(int? seconds) =>
          ReplySample('1', '2', '3', '', '', 'keyword', [], ctime: seconds);
      final before = at(boundary - 1);
      final exact = at(boundary);
      final rows = [before, exact, at(null), at(0)];
      filter.prune(rows, (r) => r);
      expect(rows, isEmpty);
      expect((await filter.evaluate(before))['reason'], '命中评论关键词');
      expect((await filter.evaluate(exact))['filtered'], true);
      ReplySample normal(int time) =>
          ReplySample('4', '2', '3', '', '', sample.text, [], ctime: time);
      final old = normal(boundary - 1);
      final result = await filter.evaluate(old);
      expect(result['reason'], '早于时间基线');
      expect(result['filtered'], false);
      expect(result['confidence'], isNull);
      expect(result['decisions']['text']['skipped'], '早于时间基线');
      expect((await filter.evaluate(normal(boundary)))['origin'], 'ai');
      await filter.update({'baselineDate': '2026-09-02'});
      expect((await filter.evaluate(normal(boundary)))['reason'], '早于时间基线');
      expect((await filter.evaluate(exact))['filtered'], true);
      await filter.update({'baselineEnabled': false});
      expect((await filter.evaluate(old))['origin'], 'ai');
      await localBoxes.setting.delete(SettingBoxKey.banWordForReply);
    },
  );

  test(
    'external retention skips model stages and respects higher priority blocks',
    () async {
      await localBoxes.setting.put('aiReplyFilter', {'enabled': true});
      await localBoxes.setting.putAll({
        SettingBoxKey.keepUpLikeReply: true,
        SettingBoxKey.keepUpReplyReply: true,
      });
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      expect(filter.config['followRetention'], true);
      for (final (upMid, pinned, like, reply, reason) in [
        (42, false, false, false, 'UP 主自己的评论'),
        (1, true, false, false, '置顶评论'),
        (1, false, true, false, 'UP 主点赞'),
        (1, false, false, true, 'UP 主参与回复'),
      ]) {
        final r = ReplySample.http(
          ReplyItemModel.fromJson({
            'mid': 42,
            'up_action': {'like': like, 'reply': reply},
          }),
          upMid: upMid,
          pinned: pinned,
        );
        final decision = await filter.evaluate(r);
        expect(decision['filtered'], false);
        expect(decision['decisions']['text']['skipped'], reason);
      }
      await localBoxes.localCache.put(LocalCacheKey.whitelistMids, {789: '保留'});
      expect((await filter.evaluate(sample))['reason'], '评论白名单');
      await filter.update({'followRetention': false});
      expect(
        (await filter.evaluate(sample))['decisions']['text']['likeDeepSeek'],
        true,
      );
      await localBoxes.localCache.put(LocalCacheKey.replyBlockedMids, {
        789: '屏蔽',
      });
      expect((await filter.evaluate(sample))['reason'], '评论屏蔽用户');
      await localBoxes.localCache.deleteAll([
        LocalCacheKey.whitelistMids,
        LocalCacheKey.replyBlockedMids,
      ]);
    },
  );

  test(
    'restoring and clearing saved AI settings invalidates existing reviews',
    () async {
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      await filter.update({'enabled': false, 'logging': false});
      bool visible() => true;
      final original = filter.watch(sample, visible);
      await original.decision;
      await localBoxes.setting.put('aiReplyFilter', {
        'enabled': false,
        'customRules': [1, 'image', 'text'],
      });
      expect(filter.config['logging'], isTrue);
      final replacement = filter.watch(sample, visible);
      expect(replacement, isNot(same(original)));
      await replacement.decision;
      filter
        ..release(original, visible)
        ..release(replacement, visible);
      await localBoxes.setting.delete('aiReplyFilter');
      expect(filter.config, ReplyFilter.defaults);
    },
  );
  test(
    'review reuse accounts for all sample fields and the description',
    () async {
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      await filter.update({'enabled': false});
      bool visible() => true;
      ReplySample row([String? diff]) => ReplySample(
        diff == 'rpid' ? '11' : '1',
        diff == 'oid' ? '22' : '2',
        diff == 'mid' ? '33' : '3',
        diff == 'username' ? 'another' : 'name',
        diff == 'avatar' ? 'another' : 'face',
        diff == 'text' ? 'edited' : 'body',
        [if (diff == 'pictures') 'img'],
        ctime: diff == 'ctime' ? 10 : 20,
        level: diff == 'level' ? 3 : 4,
        replyType: diff == 'replyType' ? 2 : 1,
        rootId: diff == 'rootId' ? '10' : null,
        owner: diff == 'owner',
        pinned: diff == 'pinned',
        upLiked: diff == 'upLiked',
        upReplied: diff == 'upReplied',
        goods: diff == 'goods',
        nested: diff == 'nested',
        hasEmotes: diff == 'hasEmotes',
        mentions: diff == 'mentions' ? {'a'} : {'a', 'b'},
      );
      final sample = row();
      appPerformance.start();
      addTearDown(appPerformance.clear);
      final initial = filter.watch(sample, visible, intro: 'abc');
      expect(filter.watch(row(), visible, intro: 'abc'), same(initial));
      await initial.decision;
      expect(filter.watch(row(), visible, intro: 'abc'), same(initial));
      await appPerformance.stop();
      final stats = appPerformance.report!.caches[CacheKind.replyReview]!;
      expect((stats.hits, stats.shared, stats.misses), (1, 1, 1));
      final changed = [
        filter.watch(row(), visible),
        for (final field in sample.toJson().keys)
          filter.watch(row(field), visible, intro: 'abc'),
      ];
      expect({initial, ...changed}, hasLength(changed.length + 1));
      for (final review in [initial, ...changed]) {
        await review.decision;
        filter.release(review, visible);
      }
    },
  );

  test('only the last detached viewer cancels an unfinished review', () async {
    final filter = ReplyFilter();
    addTearDown(filter.dispose);
    await filter.update({'enabled': true, 'preset': '纯正文'});
    bool visible() => true;
    bool prefetch() => false;
    final first = filter.watch(sample, visible);
    expect(filter.watch(sample, prefetch), same(first));
    filter.release(first, visible);
    expect(filter.watch(sample, prefetch), same(first));
    filter.release(first, prefetch);
    final second = filter.watch(sample, visible);
    expect(second, isNot(same(first)));
    await first.decision;
    expect(filter.logs.value, isEmpty);
    expect((await second.decision)['confidence'], isA<double>());
    filter.release(second, visible);
  });

  test('reset between worker requests preserves both replies and close drains once', () async {
    final worker = ReplyInferenceWorker();
    final first = worker.predict(models: weights, username: '鲸鱼');
    final reset = worker.reset();
    final second = worker.predict(models: weights, text: sample.text);
    final close = worker.close();
    expect(worker.close(), same(close));
    await expectLater(
      worker.predict(models: weights, text: 'after'),
      throwsStateError,
    );
    expect((await first)['username']?['label'], 'control');
    await reset;
    expect((await second)['text']?['score'], isA<num>());
    await close;
  });

  test('concurrent worker requests keep their responses separate', () async {
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    final results = await Future.wait([
      worker.predict(models: weights, text: '你好'),
      worker.predict(models: weights, username: '鲸鱼'),
      worker.predict(models: weights, text: sample.text),
    ]);
    expect(results[0]['text']?['score'], isA<num>());
    expect(results[1]['username']?['label'], 'control');
    expect(
      results[2]['text']?['threshold'],
      lessThan(results[0]['text']!['threshold'] as num),
    );
  });

  test(
    'applies each reply’s threshold before normalization at 24 code points',
    () async {
      final filter = ReplyFilter();
      addTearDown(filter.dispose);
      await filter.update({'enabled': true, 'preset': '纯正文'});
      // The emoji counts once, and NFKC would expand the ligature.
      final short = '${'好' * 21} 😀ﬃ';
      Future<Json> predict(String text) async {
        final result = await filter.evaluate(
          ReplySample(text, '2', '3', '', '', text, []),
        );
        final decision = result['decisions']['text'] as Json;
        final score = decision['score'] as double;
        final threshold = decision['threshold'] as double;
        expect(
          result['confidence'],
          textConfidence(score, threshold),
        );
        expect(
          decision['likeDeepSeek'],
          score >= threshold,
        );
        return decision;
      }

      final shortDecision = await predict('  $short  ');
      final longDecision = await predict('$short好');
      expect(
        shortDecision['threshold'],
        greaterThan(longDecision['threshold'] as num),
      );
      expect(
        (await predict('首先，我建议你试试！'))['threshold'],
        shortDecision['threshold'],
      );
    },
  );

  test('uses the model decision boundary as the 50% confidence point', () {
    expect(ReplyFilter.defaults['textLowThreshold'], 50);
    expect(ReplyFilter.defaults['textHighThreshold'], 75);
    expect(ReplyFilter.defaults['imageThreshold'], 50);
    expect(textConfidence(-0.65, -0.65), 50);
    expect(textConfidence(0.35, -0.65), closeTo(73.1, 0.2));
  });

  test('retention keeps a comment with its real text confidence', () async {
    final filter = ReplyFilter();
    addTearDown(filter.dispose);
    await filter.update({
      'enabled': true,
      'preset': '纯正文',
      'followRetention': true,
      'textLowThreshold': 50,
      'textHighThreshold': 60,
    });
    final ordinary = await filter.evaluate(sample);
    expect(ordinary['filtered'], true);
    await localBoxes.localCache.put(LocalCacheKey.whitelistMids, {789: '保留'});
    final retained = await filter.evaluate(sample);
    expect(retained['retained'], true);
    expect(retained['reason'], '评论白名单');
    expect(retained['confidence'], ordinary['confidence']);
    expect(retained['confidence'], isA<double>());
    expect(retained['filtered'], false);
    expect(retained['decisions']['text']['confidence'], ordinary['confidence']);
    expect(retained['decisions']['username']['skipped'], '评论白名单');
    await filter.update({'followRetention': false});
    expect((await filter.evaluate(sample))['filtered'], true);
    await filter.update({'enabled': false});
    expect((await filter.evaluate(sample))['confidence'], isNull);
    await localBoxes.localCache.delete(LocalCacheKey.whitelistMids);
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
    await tester.runAsync(() async {
      final filter = ReplyFilter.instance;
      await filter.update({'enabled': true});
      // File verification and the worker's request chain use the real event
      // loop, independent of Flutter's simulated frame clock.
      await filter.models.open();
    });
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

  testWidgets('AI rate follows the text decision and filter visibility', (
    tester,
  ) async {
    final filter = ReplyFilter.instance;
    await tester.runAsync(() async {
      await filter.update({'enabled': true, 'preset': '纯正文'});
      // Seed the cached decision so formatting can be checked independently
      // of the inference model's score for this sample.
      final decision = await filter
          .evaluate(sample)
          .timeout(const Duration(seconds: 15));
      decision['filtered'] = false;
      decision['confidence'] = 12.345;
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AiReplyFilter(sample: sample, child: MarkAiReply()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('12.3%'), findsOneWidget);
    final label = tester.widget<Text>(find.text('12.3%'));
    expect(label.style!.fontWeight, FontWeight.w300);
    expect(find.byTooltip('标记为 AI 评论'), findsOneWidget);

    await tester.runAsync(() => filter.update({'enabled': false}));
    await tester.pumpAndSettle();
    expect(find.byTooltip('标记为 AI 评论'), findsNothing);
    expect(find.byTooltip('已标记为 AI 评论'), findsNothing);
    expect(find.text('12.3%'), findsNothing);

    await tester.runAsync(() async {
      await filter.update({'enabled': true});
      final decision = await filter
          .evaluate(sample)
          .timeout(const Duration(seconds: 15));
      decision['filtered'] = false;
      decision['confidence'] = null;
    });
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    expect(find.byTooltip('标记为 AI 评论'), findsOneWidget);

    await tester.runAsync(() async {
      await filter.update({'textHighThreshold': 99});
      final decision = await filter
          .evaluate(sample)
          .timeout(const Duration(seconds: 15));
      decision['filtered'] = false;
      decision['retained'] = true;
      decision['confidence'] = 98.765;
    });
    await tester.pumpAndSettle();
    final retained = find.text('被保留(98.8%)');
    expect(retained, findsOneWidget);
    expect(tester.widget<Text>(retained).style!.fontStyle, FontStyle.italic);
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

  testWidgets(
    'aggressive preset shows text while avatar is pending and updates the open menu',
    (tester) async {
      late ReplyFilter filter;
      late _DelayedCache cache;
      const row = ReplySample(
        'delay',
        '123',
        '1',
        '鲸鱼',
        'https://example.org/a.jpg',
        '这个问题没有标准答案。',
        [],
      );
      late Future<Json> verdict;
      await tester.runAsync(() async {
        await ReplyFilter.shutdown();
        // Exercise real on-disk discovery. The failing avatar fetch never
        // reaches inference, so this test doesn't need the large encoder.
        final store = ModelStore(
          Directory.fromUri(directory.uri.resolve('anti-deepseek/')),
        );
        final bytes = [1, 2, 3];
        final digest = sha256.convert(bytes).toString();
        final package = ModelPackage.fromRelease({
          'tag_name': 'v1.3.0',
          'assets': [
            for (final asset in [ModelAsset.encoder, ModelAsset.imageHead])
              ModelBlob(asset, bytes.length, digest).toJson(),
          ],
        })[ReviewStage.image]!;
        await store.write(
          .image,
          package.graph,
          (file) => file.writeAsBytes(bytes),
        );
        await store.activate(package);
        filter = ReplyFilter.instance;
        cache = _DelayedCache();
        CacheManager.manager = cache;
        await filter.update({'enabled': true});
        await filter.selectPreset('激进');
        verdict = filter.evaluate(row);
        await cache.started.future.timeout(const Duration(seconds: 10));
      });
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AiReplyFilter(sample: row, child: MarkAiReply()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('21.8%'), findsOneWidget);
      await tester.tap(find.text('21.8%'));
      await tester.pumpAndSettle();
      expect(find.text('正文'), findsOneWidget);
      expect(find.text('未匹配'), findsOneWidget);
      expect(find.text('等待中'), findsOneWidget);
      await tester.runAsync(() async {
        cache.release.complete();
        final result = await verdict;
        expect(result['filtered'], false);
        expect(result['confidence'], closeTo(21.84, 0.01));
      });
      await tester.pumpAndSettle();
      expect(cache.calls, 2);
      expect(find.text('检测失败'), findsOneWidget);
      expect(find.text('21.8%'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        cache.nextRequest();
        final before = filter.logs.value.length;
        final pending = filter.evaluate(
          const ReplySample(
            'pending',
            '123',
            '1',
            '鲸鱼',
            'https://example.org/b.jpg',
            '这个问题没有标准答案。',
            [],
          ),
        );
        await cache.started.future.timeout(const Duration(seconds: 10));
        await filter.models.remove(.image);
        cache.release.complete();
        expect((await pending)['cancelled'], isTrue);
        expect(filter.logs.value, hasLength(before));
        expect(cache.calls, 1);
      });
    },
  );

  test(
    'removal invalidates cached verdicts, not ordinary keyword rules',
    () async {
      await ReplyFilter.shutdown();
      final filter = ReplyFilter.instance;
      await filter.update({
        'enabled': true,
        'preset': '纯正文',
        'textHighThreshold': 55,
      });
      await filter.models.open();
      expect(filter.textEnabled, isTrue);
      final first = await filter.evaluate(sample);
      expect(first['origin'], 'ai');
      expect(first['filtered'], isTrue);
      expect(filter.logs.value, hasLength(1));
      try {
        await filter.models.remove(.text);
        expect(filter.textEnabled, isFalse);
        final next = await filter.evaluate(sample);
        expect(next.containsKey('origin'), isFalse);
        expect(next['filtered'], isFalse);
        expect(next['decisions']['text']['skipped'], ReviewStage.text.missing);
        await localBoxes.setting.put(SettingBoxKey.banWordForReply, '标准答案');
        final rows = [sample];
        filter.prune(rows, (row) => row);
        expect(rows, isEmpty);
        expect(filter.logs.value, hasLength(1));
      } finally {
        await localBoxes.setting.delete(SettingBoxKey.banWordForReply);
        await ReplyFilter.shutdown();
        weights = await installReviewFixtures(directory);
      }
    },
  );

  if (Platform.environment['PILI_MODEL_TEST_AVATAR'] == '1') {
    test('release avatar model returns probability', () async {
      final worker = ReplyInferenceWorker();
      addTearDown(worker.close);
      final result = await worker.predict(
        models: {ReviewStage.image: await releaseFixture(.image)},
        avatar: File('assets/images/logo/logo_2.png').absolute.path,
      );
      expect(result['image']?['present'], inInclusiveRange(0, 1));
    });
  }
}

class _DelayedCache implements DefaultCacheManager {
  var started = Completer<void>();
  var release = Completer<void>();
  int calls = 0;

  void nextRequest() {
    started = Completer<void>();
    release = Completer<void>();
    calls = 0;
  }

  @override
  Future<File> getSingleFile(
    String url, {
    String? key,
    Map<String, String>? headers,
  }) async {
    if (++calls == 1) started.complete();
    await release.future;
    throw const FileSystemException('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
