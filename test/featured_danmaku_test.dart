import 'dart:convert';

import 'package:pilinarafuture/http/loading_state.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/pages/danmaku/featured_overlay.dart';

void main() {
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
    expect(find.text('4人'), findsOneWidget);
    expect(find.text('3票'), findsOneWidget);
    expect(find.textContaining('75%'), findsOneWidget);
  });
}
