import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/shorts/item.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);

  testWidgets('Shorts switches between blurred cover and black', (
    tester,
  ) async {
    await ShortsGate.setBackgroundMode(.blurredCover);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShortsItem(
            controller: ShortsController(),
            isActive: false,
            onReject: (_, {reason}) {},
            video: const ShortsVideo(
              bvid: 'test',
              aid: 1,
              cid: 2,
              title: 'test',
              cover: 'https://example.com/cover.jpg',
              duration: 10,
            ),
          ),
        ),
      ),
    );
    final image = find.descendant(
      of: find.byType(ImageFiltered),
      matching: find.byType(CachedNetworkImage),
    );
    expect(image, findsOneWidget);
    expect(tester.getSize(image), tester.getSize(find.byType(ShortsItem)));
    await ShortsGate.setBackgroundMode(.black);
    await tester.pump();
    expect(image, findsNothing);
    await ShortsGate.setBackgroundMode(.blurredCover);
    await tester.pump();
    expect(image, findsOneWidget);
  });
}
