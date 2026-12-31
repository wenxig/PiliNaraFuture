import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/presentation/details.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';

void main() {
  testWidgets(
    'a cancelled or stale dialog cannot submit a vote, a category keeps its exact wire ID',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final page = tester.element(find.byType(Scaffold));
      final item = SegmentModel(
        uuid: 'sample',
        segmentType: SegmentType.sponsor,
        segment: (0, 2000),
        skipType: SkipType.skipManually,
      );
      var active = true;
      final votes = <(String, int?, String?)>[];
      Future<void> start() => showSegmentDetails(
        page,
        items: [item],
        canVote: true,
        active: (target) => active && identical(item, target),
        color: (_) => Colors.blue,
        jump: (_) => fail('unexpected seek'),
        vote: ({required uuid, type, category}) async {
          votes.add((uuid, type, category));
          active = false;
          return const Success(null);
        },
      );
      for (var i = 0; i < 3; i++) {
        final done = start();
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ListTile));
        await tester.pumpAndSettle();
        expect(find.byType(DialogOption), findsNWidgets(3));
        switch (i) {
          case 0:
            Navigator.pop(page);
          case 1:
            active = false;
            await tester.tap(find.byType(DialogOption).first);
          case 2:
            await tester.tap(find.byType(DialogOption).last);
            await tester.pumpAndSettle();
            final option = find.textContaining(
              SegmentSubCategory.aigc_video.title,
              findRichText: true,
            );
            await tester.ensureVisible(option);
            await tester.pumpAndSettle();
            await tester.tap(option);
        }
        await tester.pumpAndSettle();
        await done;
        if (i < 2) expect(votes, isEmpty);
        active = true;
      }
      expect(votes, [('sample', null, 'aigc_video')]);
    },
  );
}
