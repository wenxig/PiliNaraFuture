import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/presentation/like_button.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';

void main() {
  testWidgets(
    'preview shows count before a thumb and reflects the like state',
    (
      tester,
    ) async {
      final reply = ReplyInfo(like: Int64(12345), replyControl: ReplyControl());
      Widget build() => MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              const Expanded(child: Text('子评论')),
              ReplyLikeButton(replyItem: reply, preview: true),
            ],
          ),
        ),
      );
      await tester.pumpWidget(build());
      expect(
        tester.getSemantics(find.text('12345')),
        isSemantics(
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(find.byIcon(FontAwesomeIcons.thumbsDown), findsNothing);
      expect(find.byIcon(FontAwesomeIcons.thumbsUp), findsOneWidget);
      expect(
        tester.getCenter(find.text('12345')).dx,
        lessThan(tester.getCenter(find.byIcon(FontAwesomeIcons.thumbsUp)).dx),
      );
      reply.replyControl.action = Int64.ONE;
      await tester.pumpWidget(build());
      final icon = tester.widget<Icon>(
        find.byIcon(FontAwesomeIcons.solidThumbsUp),
      );
      final context = tester.element(find.byType(ReplyLikeButton));
      expect(icon.color, ColorScheme.of(context).primary);
      expect(find.byIcon(FontAwesomeIcons.thumbsUp), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
