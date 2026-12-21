import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyCardLabel, ReplyControl;
import 'package:pilinarafuture/pages/video/reply/widgets/reply_action_bar.dart';

void main() {
  testWidgets('UP 主点赞保留原文，换行后与正文对齐', (tester) async {
    const label = 'UP主觉得很赞';
    for (final noPad in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: noPad ? ThemeData.light() : ThemeData.dark(),
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 210,
              child: replyActionBarLayout(
                noPad: noPad,
                rightButton: const SizedBox(
                  key: ValueKey('like'),
                  width: 40,
                  height: 32,
                ),
                leftButtons: [
                  const SizedBox(width: 120, height: 32),
                  ReplyActionLabels(
                    control: ReplyControl(
                      cardLabels: [
                        ReplyCardLabel(textContent: label),
                        ReplyCardLabel(textContent: '精选'),
                      ],
                    ),
                    firstOnly: true,
                    textStyle: const TextStyle(fontSize: 12),
                    noPad: noPad,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text(label), findsOneWidget);
      expect(find.textContaining('精选'), findsNothing);
      expect(
        tester.getTopLeft(find.byType(PBadge)),
        Offset(noPad ? 6 : 45, 36),
      );
      expect(tester.getTopLeft(find.byKey(const ValueKey('like'))).dy, 0);
      expect(tester.takeException(), isNull);
    }
  });
}
