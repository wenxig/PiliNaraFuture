import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/flutter/chat_list_view.dart';

void main() {
  testWidgets('short chat starts at the top and long chat scrolls in reverse', (
    tester,
  ) async {
    final controller = ScrollController();
    final viewport = GlobalKey();
    Future<void> pump(int count) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            key: viewport,
            height: 200,
            width: 150,
            child: ChatListView.separated(
              controller: controller,
              maxExtent: 150,
              itemCount: count,
              padding: const EdgeInsets.all(kChatListPadding),
              itemBuilder: (_, index) =>
                  SizedBox(height: 24, key: ValueKey(index)),
              separatorBuilder: (_, _) => const SizedBox(height: 2),
            ),
          ),
        ),
      ),
    );
    await pump(2);
    final top = tester.getTopLeft(find.byKey(viewport)).dy;
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(1))).dy,
      top + kChatListPadding,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(0))).dy,
      top + kChatListPadding + 26,
    );
    expect(controller.position.maxScrollExtent, 0);
    await pump(40);
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey(0))).dy,
      top + 200 - kChatListPadding,
    );
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(39))).dy,
      top + kChatListPadding,
    );
    await pump(0);
    await tester.pumpAndSettle();
    expect(controller.position.maxScrollExtent, 0);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
