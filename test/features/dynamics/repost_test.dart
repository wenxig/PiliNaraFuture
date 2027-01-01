import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    final folder = await Directory.systemTemp.createTemp('repost_settings_');
    Hive.init(folder.path);
    localBoxes.setting = await Hive.openBox('setting');
    addTearDown(() async {
      await Hive.close();
      await folder.delete(recursive: true);
    });
  });
  for (final reduced in [false, true]) {
    testWidgets(
      'repost focuses on mount without taking focus back, reduced=$reduced',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(800, 600),
                disableAnimations: reduced,
              ),
              child: const Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: RepostPanel(dynIdStr: '1', title: 'source'),
                ),
              ),
            ),
          ),
        );
        final panel = find.byType(RepostPanel);
        final collapsed = tester.getSize(panel).height;
        await tester.tap(
          find.text(tr('pages.dynamics_repost.view.text_21fbaf3a')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final field = tester.widget<RichTextField>(find.byType(RichTextField));
        final focus = field.focusNode!;
        expect(focus.hasFocus, isTrue);
        expect(
          tester.getSize(panel).height,
          reduced ? 600 : inInclusiveRange(collapsed, 599.9),
        );
        focus.unfocus();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(focus.hasFocus, isFalse);
        expect(tester.getSize(panel).height, 600);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
