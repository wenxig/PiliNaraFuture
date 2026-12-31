import 'dart:io';

import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/pages/shorts/interaction.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/share_dialog.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/view.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

class _OfflineReplies extends VideoReplyController {
  _OfflineReplies()
    : super(
        heroTag: 'offline',
        standalone: (aid: 170001, sheetKey: GlobalKey<MiniScaffoldState>()),
      );

  @override
  ReplySortType get prefSortType => .hot;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    loadingState.value = const Success([]);
  }
}

void main() {
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('shorts-reply-');
    appSupportDirPath = directory.path;
    Hive.init(directory.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
  });

  testWidgets('半屏评论内返回先关楼中楼，再关评论面板', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final key = GlobalKey<MiniScaffoldState>();
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => MiniScaffold(key: key, body: const Text('评论列表')),
    );
    await tester.pumpAndSettle();
    key.currentState!.showBottomSheet(
      (_) => const SizedBox(height: 160, child: Text('楼中楼')),
    );
    await tester.pumpAndSettle();
    expect(find.text('楼中楼'), findsOneWidget);
    Navigator.pop(context);
    await tester.pumpAndSettle();
    expect(find.text('楼中楼'), findsNothing);
    expect(find.text('评论列表'), findsOneWidget);
    Navigator.pop(context);
    await tester.pumpAndSettle();
    expect(find.text('评论列表'), findsNothing);
  });

  testWidgets('独立评论面板展示常规排序和发评入口', (tester) async {
    final replies = _OfflineReplies();
    Get.put<VideoReplyController>(replies, tag: replies.heroTag);
    addTearDown(() => Get.delete<VideoReplyController>(tag: replies.heroTag));
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: MiniScaffold(
            key: replies.standalone!.sheetKey,
            body: VideoReplyPanel(heroTag: replies.heroTag, isNested: false),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(ReplySortType.hot.desc), findsOneWidget);
    expect(find.byIcon(Icons.reply), findsOneWidget);
    replies.sortType.value = ReplySortType.time;
    await tester.pump();
    expect(find.text(ReplySortType.time.desc), findsOneWidget);
    expect(find.text(ReplySortType.hot.desc), findsNothing);
  });

  testWidgets('分享菜单只在 Shorts 提供打开详情，播放后提供进度复制', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SizedBox())),
    );
    final context = tester.element(find.byType(Scaffold));
    final detail = find.text(tr('pages.shorts.item.text_0d95c517'));
    for (final shorts in [false, true]) {
      showVideoShareDialog(
        context,
        isLogin: false,
        bvid: 'BV17x411w7KC',
        aid: 170001,
        title: '视频',
        detail: null,
        cid: null,
        position: shorts ? const Duration(seconds: 2) : Duration.zero,
        onOpenDetail: shorts ? () {} : null,
      );
      await tester.pumpAndSettle();
      expect(detail, shorts ? findsOneWidget : findsNothing);
      expect(
        find.byIcon(Icons.timer_outlined),
        shorts ? findsOneWidget : findsNothing,
      );
      Navigator.pop(context);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('操作按钮在常规、悬浮和紧凑布局间切换', (tester) async {
    var taps = 0;
    var holds = 0;
    Future<void> show({bool overlay = false, bool expand = true}) async {
      final action = ActionItem(
        overlay: overlay,
        expand: expand,
        icon: const Icon(Icons.star_border),
        selectIcon: const Icon(Icons.star, color: Colors.amberAccent),
        selectStatus: overlay,
        semanticsLabel: '收藏',
        text: '123',
        onTap: () => taps++,
        onLongPress: () => holds++,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: overlay
                ? Column(mainAxisSize: MainAxisSize.min, children: [action])
                : Row(children: [action]),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show();
    expect(find.text('123'), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.star_border)).size, 18);
    await show(overlay: true);
    expect(find.text('123'), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.star));
    expect(icon.size, 32);
    expect(icon.color, Colors.amberAccent);
    await tester.tap(find.text('123'));
    await tester.longPress(find.byIcon(Icons.star));
    expect((taps, holds), (1, 1));
    await show(expand: false);
    expect(find.text('123'), findsNothing);
    expect(find.byIcon(Icons.star_border), findsOneWidget);
    await show();
    expect(find.text('123'), findsOneWidget);
  });

  test('独立评论面板无需注册详情控制器，收藏与评论使用同一视频', () {
    const video = ShortsVideo(
      bvid: 'BV17x411w7KC',
      aid: 170001,
      cid: null,
      title: '',
      cover: '',
      duration: 0,
    );
    final replies = VideoReplyController(
      heroTag: 'shorts',
      standalone: (aid: video.aid, sheetKey: GlobalKey<MiniScaffoldState>()),
    );
    expect(replies.oid, video.aid);
    expect(replies.replyType, 1);
    expect(replies.sourceId, video.bvid);
    expect(replies.mentionItem, isNull);
    final actions = ShortsInteraction(video);
    expect(actions.getFavRidType, (video.aid, 2));
    actions
      ..setReplyCount(5)
      ..setReplyCount(0)
      ..updateFavCount(1);
    expect(actions.meta.reply, 0);
    expect(actions.meta.favorite, 1);
    actions.updateFavCount(-1);
    expect(actions.meta.favorite, 0);
  });

  test('分享进度兼容分 P 参数和未起播视频', () {
    const position = Duration(milliseconds: 1250);
    expect(VideoUtils.playedTimePos(position, true), '&t=1.25');
    expect(VideoUtils.playedTimePos(position, false), '?t=1.25');
    expect(VideoUtils.playedTimePos(Duration.zero, false), '');
    expect(VideoUtils.playedTimePos(null, true), '');
  });
}
