import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/skeleton/skeleton.dart';

void main() {
  testWidgets('grid shares one ticker and stops when reduced', (t) async {
    Future<void> show(bool reduced, {bool shared = true}) => t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: shared
              ? SkeletonScope(
                  child: Row(
                    children: List.generate(
                      10,
                      (_) =>
                          const Skeleton(child: SizedBox.square(dimension: 10)),
                    ),
                  ),
                )
              : const Skeleton(child: SizedBox()),
        ),
      ),
    );
    await show(false);
    expect(find.byType(ShaderMask), findsNWidgets(10));
    expect(t.binding.transientCallbackCount, 1);
    await show(true);
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(ShaderMask), findsNothing);
    expect(t.binding.transientCallbackCount, 0);
    await show(false);
    expect(t.binding.transientCallbackCount, 1);
    await show(false, shared: false);
    expect(t.binding.transientCallbackCount, 1);
    await t.pumpWidget(const SizedBox());
    expect(t.binding.transientCallbackCount, 0);
  });
}
