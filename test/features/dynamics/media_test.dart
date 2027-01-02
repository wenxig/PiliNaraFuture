import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/features/dynamics/domain/media.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dyn_content.dart';
import 'package:pilinarafuture/storage/boxes.dart';

DynamicItemModel _post(String type, Map<String, dynamic> major) =>
    DynamicItemModel.fromJson({
      'id_str': '44',
      'type': 'DYNAMIC_TYPE_$type',
      'modules': {
        'module_dynamic': {'major': major},
      },
    });

DynamicItemModel _broadcast(bool subscription, {String? content}) {
  final card = {
    'content':
        content ??
        jsonEncode({
          'live_play_info': {
            'room_id': '23',
            'live_status': 0,
            'title': '活动直播',
            'cover': '',
            'area_name': '生活',
          },
        }),
  };
  return subscription
      ? _post('SUBSCRIPTION_NEW', {
          'type': 'MAJOR_TYPE_SUBSCRIPTION_NEW',
          'subscription_new': {'live_rcmd': card},
        })
      : _post('LIVE_RCMD', {'live_rcmd': card});
}

Future<void> _pump(
  WidgetTester tester,
  DynamicItemModel item, {
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: SingleChildScrollView(
            child: SizedBox(
              width: 280,
              child: LinkBuilder(
                linkOwner: item,
                builder: (context, links) => Column(
                  children: dynContent(
                    context,
                    links: links,
                    theme: Theme.of(context),
                    item: item,
                    isDetail: false,
                    isSave: false,
                    floor: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  test(
    'video metadata has a single source, watch later omits courses and PGC',
    () {
      for (final (post, field, queued) in [
        ('AV', 'archive', true),
        ('UGC_SEASON', 'ugc_season', true),
        ('PGC', 'pgc', false),
        ('PGC_UNION', 'pgc', false),
        ('COURSES_SEASON', 'courses', false),
      ]) {
        final item = _post(post, {
          field: {'cover': 'c', 'title': 'lesson', 'bvid': 'video'},
        });
        expect(item.attachedVideo?.cover, 'c');
        expect(item.postCover, (
          url: 'c',
          title: 'lesson',
          bvid: queued ? 'video' : null,
        ));
        expect(item.queueVideoId, queued ? 'video' : null);
      }
      expect(_post('WORD', {}).postCover, isNull);
    },
  );

  testWidgets(
    'subscription and regular stream decode the same content without losing badge colors',
    (tester) async {
      for (final subscription in [false, true]) {
        final item = _broadcast(subscription);
        expect(item.broadcast?.roomId, 23);
        expect(item.broadcast?.title, '活动直播');
        await _pump(tester, item);
        expect(find.text('活动直播'), findsOneWidget);
        final badge = tester
            .widgetList<PBadge>(find.byType(PBadge))
            .singleWhere((item) => item.text == '直播结束');
        expect(badge.type, subscription ? PBadgeType.primary : PBadgeType.gray);
        for (final content in ['{', '{}', '[]', '{"live_play_info":null}']) {
          final missing = _broadcast(subscription, content: content);
          expect(missing.broadcast, isNull);
          await _pump(tester, missing);
        }
      }
    },
  );

  testWidgets(
    'missing original, missing author and long names keep a post readable',
    (tester) async {
      final post = _post('FORWARD', {});
      await _pump(tester, post);
      expect(find.text('已失效'), findsOneWidget);
      post.orig = _post('NONE', {
        'type': 'MAJOR_TYPE_NONE',
        'none': {'tips': '原文已删除'},
      });
      await _pump(tester, post);
      expect(find.text('原文已删除'), findsOneWidget);
      for (final showAuthor in [true, false]) {
        post.orig = DynamicItemModel.fromJson({
          'id_str': '45',
          'type': 'DYNAMIC_TYPE_WORD',
          'modules': {
            if (showAuthor)
              'module_author': {
                'name': '很长的作者名' * 20,
                'mid': 12,
                'type': 'AUTHOR_TYPE_NORMAL',
                'pub_ts': 1700111111,
              },
            'module_dynamic': {
              'desc': {'text': '转发正文'},
            },
          },
        });
        await _pump(tester, post, scale: 2);
        expect(find.textContaining('转发正文', findRichText: true), findsWidgets);
        expect(
          find.textContaining('@很长的作者名'),
          showAuthor ? findsOneWidget : findsNothing,
        );
      }
    },
  );
}
