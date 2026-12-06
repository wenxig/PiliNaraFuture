import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_builder.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/pages/member_opus/widgets/opus_grid.dart';

void main() {
  for (final opus in [false, true]) {
    testWidgets('${opus ? 'Opus' : 'Image'} grid preserves keyed children', (
      tester,
    ) async {
      Future<void> pump(List<String> ids) async {
        final children = [
          for (final (i, id) in ids.indexed)
            LayoutId(key: ValueKey(id), id: i, child: const SizedBox()),
        ];
        await tester.pumpWidget(
          opus
              ? OpusGridBuilder(
                  childCount: ids.length,
                  expand: ids.length > 2,
                  gridDelegate: const OpusGridDelegate(
                    maxCrossAxisExtent: 200,
                    childAspectRatio: 1,
                  ),
                  builder: (_, _) => children,
                )
              : ImageGridBuilder(
                  picArr: [
                    for (final id in ids)
                      ImageModel(width: 100, height: 100, url: id),
                  ],
                  onTap: (_) {},
                  onSecondaryTapUp: null,
                  onLongPressStart: null,
                  builder: (_, _) => children,
                ),
        );
      }

      await pump(['a', 'b']);
      final kept = find.byKey(const ValueKey('b'));
      final original = tester.element(kept);
      final before = tester.getTopLeft(kept);
      await pump(['b', 'c', 'd']);
      expect(tester.element(kept), same(original));
      expect(tester.getTopLeft(kept).dx, lessThan(before.dx));
      expect(find.byKey(const ValueKey('a')), findsNothing);
      expect(find.byKey(const ValueKey('d')), findsOneWidget);
    });
  }
}
