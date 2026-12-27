import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';

void main() {
  testWidgets('刷新只接受从内容区开始的拖动，松手或取消后重置', (tester) async {
    const list = ColoredBox(color: Color(0xFFFFFFFF), child: SizedBox.expand());
    await tester.pumpWidget(
      const Column(
        children: [
          SizedBox(height: 200, width: double.infinity),
          Expanded(child: RefreshGestureRegion(child: list)),
        ],
      ),
    );
    final context = tester.element(find.byWidget(list));
    bool allowed() => RefreshGestureRegion.allowsRefresh(context);
    final header = await tester.startGesture(const Offset(100, 100));
    await header.moveTo(const Offset(100, 350));
    expect(allowed(), isFalse);
    await header.up();

    final drag = await tester.startGesture(const Offset(100, 300));
    expect(allowed(), isTrue);
    await drag.cancel();
    expect(allowed(), isFalse);

    final next = await tester.startGesture(const Offset(100, 300));
    expect(allowed(), isTrue);
    await next.up();
    expect(allowed(), isFalse);
    expect(
      RefreshGestureRegion.allowsRefresh(tester.element(find.byType(Column))),
      isTrue,
    );
  });
}
