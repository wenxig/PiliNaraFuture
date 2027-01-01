import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/application/media_queue.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/pages/video/medialist/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('media-queue', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  late MediaQueue queue;
  final current = signal('v2');
  final owner = Object();
  final removed = <int>[];
  late MediaRows items;
  setUp(() {
    removed.clear();
    current.value = 'v2';
    items = [
      for (final i in [1, 2, 3])
        MediaListItemModel.fromJson({
          'id': i,
          'bv_id': 'v$i',
          'type': i == 3 ? 24 : 2,
          'title': i == 3
              ? 'title 3 has a long name that wraps over two lines'
              : 'title $i',
          'intro': 'A long description of this item will span more than one line on a small screen',
          'upper': {'mid': i, 'name': 'name $i'},
          'cnt_info': {'play': 219608277, 'danmaku': 87654321},
          'pages': [
            {'id': i * 101},
          ],
        }),
    ];
    queue = MediaQueue(
      account: () => owner,
      current: () => current.value,
      initial: ListOrder.asc,
      count: 3,
      read: (_) async => Success(items),
      failed: (_) => fail('read failed'),
    );
  });
  tearDown(() => queue.close());
  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 798);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await queue.next();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: MediaListPanel(
            queue: queue,
            panelTitle: '收藏夹中的视频列表和更多收藏',
            onChangeEpisode: (episode, {manual = false}) async => true,
            onReverse: () {},
            onDelete: (item) {
              removed.add(item.aid!);
              queue.remove(item, () async => true);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a changed selection protects the correct row and removes only by identity',
    (tester) async {
      await open(tester);
      expect(find.byIcon(Icons.clear), findsNWidgets(2));
      current.value = 'v1';
      await tester.pumpAndSettle();
      await tester.longPress(find.byIcon(Icons.clear).first);
      await tester.pumpAndSettle();
      expect(removed, [2]);
      expect(find.text('title 2'), findsNothing);
      expect(find.text('title 1'), findsOneWidget);
      expect(find.textContaining('title 3'), findsOneWidget);
    },
  );
  testWidgets(
    'counts and descriptions fit a compact window with enlarged text',
    (tester) async {
      await open(tester, scale: 1.75, width: 320);
      expect(find.textContaining('title 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final delete = tester.getRect(find.byIcon(Icons.clear).first);
      for (final stat in find.byType(StatWidget).evaluate().take(2)) {
        final box = stat.findRenderObject()! as RenderBox;
        final end = box.localToGlobal(box.size.bottomRight(Offset.zero));
        expect(end.dx, lessThan(delete.left));
      }
      await tester.longPress(find.byIcon(Icons.clear).first);
      await tester.pumpAndSettle();
      expect(removed, [1]);
    },
  );
}
