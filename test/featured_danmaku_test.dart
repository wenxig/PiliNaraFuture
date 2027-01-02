import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/presentation/entrance.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart'
    show CommandDm, DmWebViewReply;
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/pages/danmaku/featured_overlay.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Player extends Fake implements PlPlayerController {
  @override
  final danmakuClock = DanmakuClock();

  @override
  int positionInMilliseconds = 0;
}

void main() {
  testWidgets('大字号和长票数不会挤掉投票标题或选项', (tester) async {
    for (final selected in [0, 1]) {
      final cue = FeaturedDanmakuCue.parse(
        CommandDm(
          command: '#VOTE#',
          extra: jsonEncode({
            'vote_id': 1,
            'question': '你更喜欢哪个选项',
            'cnt': 1234567,
            'my_vote': selected,
            'options': [
              {'idx': 1, 'desc': '选项', 'cnt': 1234567},
            ],
          }),
        ),
      )!;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: cue.build(() {})),
          ),
        ),
      );
      expect(tester.getSize(find.text('你更喜欢哪个选项')).width, 108);
      expect(tester.getSize(find.text('选项')).width, greaterThan(0));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('投票和打分弹幕在大小窗口均放大并适配窗口，关闭按钮可点击', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (_) async => null,
    );
    await tester.runAsync(() async {
      final temp = await Directory.systemTemp.createTemp('featured-danmaku-');
      Hive.init(temp.path);
      addTearDown(() async {
        await networkSession.close();
        await Hive.close();
        await temp.delete(recursive: true);
      });
      localBoxes.setting = await Hive.openBox('setting');
    });
    final reply = DmWebViewReply(
      commandDms: [
        CommandDm(
          command: '#VOTE#',
          extra: jsonEncode({
            'vote_id': 123,
            'question': '投票',
            'cnt': 4,
            'options': [
              {'idx': 1, 'desc': '选项', 'cnt': 4},
            ],
          }),
        ),
        CommandDm(
          command: '#GRADE#',
          progress: 5000,
          extra: jsonEncode({
            'grade_id': 456,
            'msg': '打分',
            'count': 1,
            'avg_score': 8,
          }),
        ),
      ],
    );
    biliHttp.api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              data: options.path == '/x/v2/dm/web/view'
                  ? reply.writeToBuffer()
                  : {
                      'code': 0,
                      'data': {'b_3': 'test', 'b_4': 'test'},
                    },
            ),
          );
        },
      ),
    );

    final player = _Player();
    final card = find.byKey(const ValueKey('featured-card'));
    for (final (position, title) in [(0, '投票'), (5000, '打分')]) {
      for (final width in [360.0, 800.0]) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: width,
                height: width * 9 / 16,
                child: FeaturedDanmakuOverlay(aid: 1, cid: 2, player: player),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        player.positionInMilliseconds = position;
        player.danmakuClock.sample(Duration(milliseconds: position));
        await tester.pump();
        expect(find.text(title), findsOneWidget);
        final fade = find
            .descendant(
              of: find.byType(DanmakuEntrance),
              matching: find.byType(Opacity),
            )
            .first;
        if (width == 360 && position == 5000) {
          expect(tester.widget<Opacity>(fade).opacity, 0);
          await tester.pump(const Duration(milliseconds: 48));
          expect(tester.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
        }
        await tester.pumpAndSettle();
        expect(tester.widget<Opacity>(fade).opacity, 1);
        final transform = find
            .descendant(of: card, matching: find.byType(Transform))
            .first;
        final base = tester.getSize(transform);
        if (title == '投票') expect(base.width, closeTo(150, 0.001));
        final expected = applyBoxFit(
          BoxFit.scaleDown,
          base * (4 / 3),
          Size(width, width * 9 / 16),
        ).destination;
        final actual = tester.getRect(card).size;
        expect(actual.width, closeTo(expected.width, 0.001));
        expect(actual.height, closeTo(expected.height, 0.001));
        if (width == 800) {
          await tester.runAsync(
            () => localBoxes.setting.put('featuredDanmakuScale', 0.5),
          );
          await tester.pumpAndSettle();
          expect(
            tester.getSize(card).width,
            closeTo(expected.width / 2, 0.001),
          );
          await tester.runAsync(
            () => localBoxes.setting.delete('featuredDanmakuScale'),
          );
          await tester.pumpAndSettle();
          expect(tester.getSize(card).width, closeTo(expected.width, 0.001));
        }
      }

      if (position == 0) {
        player.danmakuClock.preview(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('打分'), findsOneWidget);
        player.danmakuClock.cancelPreview(0);
        await tester.pumpAndSettle();
        expect(find.text('投票'), findsOneWidget);
      }
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(card, findsOneWidget);
      expect(card.hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byType(DanmakuEntrance),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    }
  });

  testWidgets('点击第四颗星提交八分，半秒后收拢并显示平均分', (tester) async {
    final submitted = <int>[];
    final cue = FeaturedDanmakuCue.parse(
      CommandDm(
        command: '#GRADE#',
        extra: jsonEncode({
          'grade_id': 8660323,
          'msg': '听完老通透了',
          'count': 153564,
          'avg_score': 9.8,
          'mid_score': 0,
        }),
      ),
      submitGrade: (id, score) async {
        expect(id, 8660323);
        submitted.add(score);
        return const Success(null);
      },
    )!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: cue.build(() {})),
      ),
    );
    final fourth = find.byIcon(Icons.star_outline_rounded).at(3);
    final before = tester.getCenter(fourth);
    await tester.tap(fourth);
    await tester.pump(const Duration(milliseconds: 499));
    expect(submitted, [8]);
    expect(tester.getCenter(find.byIcon(Icons.star_rounded).last), before);
    expect(find.text('平均 '), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    final after = tester.getCenter(find.byIcon(Icons.star_rounded).last);
    expect(after.dx, lessThan(before.dx));
    expect(after.dy, greaterThan(before.dy));
    expect(find.text('9.8'), findsOneWidget);
    expect(find.text('15.4万人参与'), findsOneWidget);
  });

  testWidgets('已投票卡片同时显示票数、占比和参与人数', (tester) async {
    final cue = FeaturedDanmakuCue.parse(
      CommandDm(
        command: '#VOTE#',
        progress: 3000,
        extra: jsonEncode({
          'duration': 7000,
          'vote_id': 123,
          'question': 'gpt的实力',
          'cnt': 4,
          'my_vote': 2,
          'options': [
            {'idx': 1, 'desc': '高玩', 'cnt': 1},
            {'idx': 2, 'desc': '凡人', 'cnt': 3},
          ],
        }),
      ),
    )!;
    expect(cue.end, 10000);
    for (final primary in [Colors.purple, Colors.orange]) {
      await tester.pumpWidget(
        Theme(
          data: ThemeData(colorScheme: ColorScheme.light(primary: primary)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: cue.build(() {})),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient?.colors.first ==
                  primary,
        ),
        findsOneWidget,
      );
    }
    expect(
      tester.getCenter(find.text('4人')).dy,
      tester.getCenter(find.text('gpt的实力')).dy,
    );
    expect(
      tester.getCenter(find.text('3票')).dy,
      tester.getCenter(find.text('凡人')).dy,
    );
    expect(find.text('4人'), findsOneWidget);
    expect(find.text('3票'), findsOneWidget);
    expect(find.textContaining('75%'), findsOneWidget);
  });
}
