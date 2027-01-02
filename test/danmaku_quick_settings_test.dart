import 'dart:async';
import 'dart:typed_data';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/features/danmaku/data/merge/client.dart';
import 'package:pilinarafuture/features/player/presentation/settings_actions.dart';
import 'package:pilinarafuture/features/player/presentation/settings_sheet.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/pages/setting/models/dm_settings.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Player extends Fake implements PlPlayerController {
  @override
  final isFullScreen = signal(false);
  @override
  final fullDanmaku = signal(false);
  @override
  final fullDanmakuSettings = signal(0);
  @override
  final danmakuOpacity = signal(0.8);
  @override
  RuleFilter filters = RuleFilter.empty();
  @override
  int? cid;
  @override
  DanmakuController<DanmakuExtra>? danmakuController;
  @override
  final enableShowDanmaku = signal(false);
  @override
  double get playbackSpeed => 1;
  @override
  final danmakuMaskPath = ValueNotifier<Path?>(null);

  @override
  final danmakuClock = DanmakuClock();
  @override
  int positionInMilliseconds = 0;
  @override
  bool showDanmaku = true;
  @override
  bool get showVipDanmaku => true;
  @override
  PlayerStatus playerStatus = PlayerStatus.paused;
  @override
  final duration = signal(1800);
  final requests = <int, Completer<SegmentResult>>{};
  @override
  late final segments = DanmakuSegments(
    revision: () => 0,
    collect: (_, _) {},
    fetch: (_, index) => (requests[index] = Completer<SegmentResult>()).future,
  );
  final metadata = <String, VideoDanmaku>{};
  @override
  VideoDanmaku videoDanmaku(
    int cid,
    int id,
    String mid, {
    int like = 0,
    bool isHot = false,
  }) => metadata.putIfAbsent(
    mid,
    () => VideoDanmaku(cid: cid, account: 0, id: id, mid: mid),
  );
  final statuses = <ValueChanged<PlayerStatus>>{};
  @override
  void addStatusListener(ValueChanged<PlayerStatus> listener) =>
      statuses.add(listener);
  @override
  void removeStatusListener(ValueChanged<PlayerStatus> listener) =>
      statuses.remove(listener);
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
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });

  testWidgets('弹幕设置页反向显示并保存原有小号弹幕偏好', (tester) async {
    final item = dmSettings.firstWhere((item) => item.title == '小号转大号');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: item.widget)));
    bool selected() => tester.widget<Switch>(find.byType(Switch)).value;
    expect(selected(), isFalse);
    for (final target in [find.text('小号转大号'), find.byType(Switch)]) {
      final next = !selected();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(selected(), next);
      expect(prefs.read(K.enableSmallDanmaku), !next);
      expect(DanmakuOptions.enableSmallDanmaku, !next);
    }
  });

  testWidgets('快速设置同步合并规则，小号转大号按反向选中状态调整字号', (tester) async {
    await tester.pumpWidget(MaterialApp(home: _Panel()));
    expect(find.text('全弹幕播放'), findsNothing);
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(prefs.read(K.mergeDanmaku), isFalse);
    bool enabled() => tester.widget<Switch>(find.byType(Switch).at(1)).value;
    expect(enabled(), isFalse);
    await prefs.write(K.mergeDanmaku.to(true));
    await tester.pumpAndSettle();
    expect(enabled(), isTrue);
    await prefs.write(K.mergeDanmaku.to(false));
    await tester.pumpAndSettle();
    expect(enabled(), isFalse);
    await tester.tap(find.text('合并弹幕'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('启用合并弹幕'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch).at(1)).value, isTrue);
    expect(prefs.read(K.mergeDanmaku), isTrue);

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

  testWidgets('仅合并算法的变更重建画布，样式变化不影响正在播放的弹幕', (tester) async {
    final player = _Player();
    final worker = DanmakuMergeWorkerClient.shared((_) async => '');
    addTearDown(worker.dispose);
    await tester.runAsync(() => worker.warmUp(preloadPinyin: false));
    await prefs.writeAll([
      K.mergeDanmaku.to(true),
      K.mergeDanmakuUsePinyin.to(false),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: PlDanmaku(
          cid: 1,
          playerController: player,
          isFullScreen: true,
          isFileSource: true,
          size: const Size(800, 450),
        ),
      ),
    );
    await tester.pump();
    Future<void> save(Change value) async {
      await prefs.write(value);
      await tester.pump();
      expect(player.danmakuClock.listenerCount, 1);
      expect(player.statuses, hasLength(1));
    }

    final original = player.danmakuController;
    expect(original, isNotNull);
    await save(K.mergeDanmakuMarkPosition.to(1));
    await save(K.danmakuEnlargeLogBase.to(4));
    await save(K.blockToast.to(false));
    await save(K.mergeDanmakuWindowSeconds.to(20));
    expect(player.danmakuController, same(original));
    await save(K.mergeDanmakuWindowSeconds.to(21));
    expect(player.danmakuController, isNot(same(original)));
    await save(K.mergeDanmaku.to(false));
    final disabled = player.danmakuController;
    expect(disabled, isNotNull);
    await save(K.mergeDanmakuCrossMode.to(false));
    expect(player.danmakuController, same(disabled));
    await tester.pumpWidget(const SizedBox());
    expect(player.danmakuController, isNull);
    expect(player.danmakuClock.listenerCount, 0);
    expect(player.statuses, isEmpty);
    player.danmakuMaskPath.dispose();
  });
  testWidgets('暂停时跨段跳转会补上两侧的在屏弹幕，预览只读缓存，晚回包不能反跳', (tester) async {
    await prefs.write(K.mergeDanmaku.to(false));
    final player = _Player()
      ..positionInMilliseconds = 361000
      ..enableShowDanmaku.value = true;
    final clock = player.danmakuClock..sample(const Duration(seconds: 361));
    await tester.pumpWidget(
      MaterialApp(
        home: PlDanmaku(
          cid: 1,
          playerController: player,
          isFullScreen: true,
          isFileSource: false,
          size: const Size(720, 405),
        ),
      ),
    );
    final canvas = player.danmakuController!;
    expect(canvas.running, isFalse);
    List<String> visible() => [
      for (final lane in canvas.scrollDanmaku)
        for (final item in lane) item.content.text,
    ];
    Future<void> reply(int index, int ms, String text) async {
      player.requests[index]!.complete(
        Success(
          DmSegMobileReply(
            elems: [
              DanmakuElem(
                idStr: '$ms',
                midHash: '$ms',
                progress: ms,
                mode: 1,
                weight: 8,
                content: text,
                fontsize: 25,
                color: 0xffffff,
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    expect(player.requests.keys, [1, 0]);
    final own = player.videoDanmaku(1, 360500, '360500');
    player.segments
        .submissions(1, create: true)!
        .add(
          own,
          positionMs: 360500,
          text: 'new',
          mode: 1,
          fontSize: 25,
          color: 0xffffff,
          colorful: false,
        );
    clock.refresh(0);
    await tester.pump();
    expect(visible(), ['new']);
    await reply(1, 360500, 'new');
    expect(visible(), ['new']);
    expect(canvas.scrollDanmaku.first.single.content.selfSend, isTrue);
    await reply(0, 359100, 'tail');
    expect(visible(), unorderedEquals(['tail', 'new']));
    clock.preview(const Duration(milliseconds: 359900));
    await tester.pump();
    expect(visible(), ['tail']);
    clock.preview(const Duration(seconds: 900));
    await tester.pump();
    expect(visible(), ['tail']);
    expect(player.requests.keys, [1, 0]);
    clock.cancelPreview(0);
    await tester.pump();
    expect(visible(), unorderedEquals(['tail', 'new']));
    player.metadata['359100']!.markRecalled();
    clock.refresh(0);
    await tester.pump();
    expect(visible(), ['new']);
    await clock.seek(const Duration(seconds: 900), (_) async {}, () => 0);
    expect(player.requests.keys, [1, 0, 2]);
    await clock.seek(const Duration(seconds: 361), (_) async {}, () => 0);
    await reply(2, 899800, 'wrong');
    expect(visible(), ['new']);
    player.enableShowDanmaku.value = false;
    await tester.pump();
    await clock.seek(const Duration(seconds: 900), (_) async {}, () => 0);
    player.enableShowDanmaku.value = true;
    await tester.pump();
    expect(visible(), ['wrong']);
    expect(canvas.running, isFalse);
    await tester.pumpWidget(const SizedBox());
    expect(clock.listenerCount, 0);
    player.segments.close();
    player.danmakuMaskPath.dispose();
  });
}
