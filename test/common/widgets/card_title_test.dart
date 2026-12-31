import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';

void main() {
  testWidgets('横卡按可用高度显示完整标题行，恢复宽松布局后允许两行', (tester) async {
    const title = '周末的城市轨道交通摄影与后期处理';
    for (final (height, scale, lines) in [
      (60.0, 1.0, 2),
      (60.0, 1.6, 1),
      (32.0, 2.0, 1),
      (90.0, 1.6, 2),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(
                width: 120,
                height: height,
                child: const Column(
                  children: [ExpandedCardTitle(child: Text(title))],
                ),
              ),
            ),
          ),
        ),
      );
      final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
      expect(paragraph.maxLines, lines);
      expect(paragraph.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    }
  });
}
