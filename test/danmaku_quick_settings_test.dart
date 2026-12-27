import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/menu_row.dart';
import 'package:pilinarafuture/pages/video/widgets/header_mixin.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class _Player extends Fake implements PlPlayerController {
  @override
  final isFullScreen = false.obs;
  @override
  final fullDanmaku = false.obs;
  @override
  final fullDanmakuSettings = 0.obs;
  @override
  final danmakuMergeRevision = 0.obs;
  @override
  final danmakuOpacity = 0.8.obs;
  @override
  RuleFilter filters = RuleFilter.empty();
  @override
  int? cid;
  @override
  Null get danmakuController => null;
}

class _Panel extends StatefulWidget {
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> with HeaderMixin<_Panel> {
  @override
  final plPlayerController = _Player();

  late StatefulWidgetBuilder panel;

  @override
  Future<void>? showBottomSheet(
    StatefulWidgetBuilder builder, {
    ValueGetter<EdgeInsets>? padding,
  }) {
    panel = builder;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    showSetDanmaku();
    return StatefulBuilder(builder: panel);
  }
}

void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });

  testWidgets('快速设置同步合并规则，小号转大号按反向选中状态调整字号', (tester) async {
    await tester.pumpWidget(MaterialApp(home: _Panel()));
    final player = tester
        .state<_PanelState>(find.byType(_Panel))
        .plPlayerController;
    expect(find.text('全弹幕播放'), findsNothing);
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(Pref.mergeDanmaku, isFalse);
    expect(player.danmakuMergeRevision.value, 1);
    await tester.tap(find.text('合并弹幕'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('启用合并弹幕'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch).at(1)).value, isTrue);
    expect(player.danmakuMergeRevision.value, 2);

    final chip = find.widgetWithText(ActionRowLineItem, '小号转大号');
    for (final selected in [true, false]) {
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.widget<ActionRowLineItem>(chip).selectStatus, selected);
      expect(
        DanmakuOptions.get(notFullscreen: true).smallFontScale,
        selected ? 1 : 2 / 3,
      );
    }
    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(find.text('全弹幕播放'), findsOneWidget);
  });
}
