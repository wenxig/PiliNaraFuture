// Offline deterministic inputs for profile runs and widget contract checks.
import 'dart:io';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/dynamic_card.dart';
import 'package:pilinarafuture/common/skeleton/skeleton.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, Member, Content;
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/widgets/chat_panel.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

late final Directory _sandbox;
Future<void> closeFixtureStorage() async {
  await ReplyFilter.shutdown();
  await Hive.close();
  await _sandbox.delete(recursive: true);
}

Future<void> openFixtureStorage({
  Future<void> Function(Directory)? prepare,
}) async {
  _sandbox = await Directory.systemTemp.createTemp('pili_scroll_');
  appSupportDirPath = _sandbox.path;
  tmpDirPath = _sandbox.path;
  Hive.init(_sandbox.path);
  Future<Box<dynamic>> memory(String name) =>
      Hive.openBox('bench_$name', bytes: Uint8List(0));
  localBoxes.setting = await memory('setting');
  localBoxes.video = await memory('video');
  localBoxes.localCache = await memory('cache');
  // Positive synthetic member IDs otherwise request decorations over HTTP.
  // Set the preference before the first avatar reads it.
  await prefs.write(K.showDecorate.to(false));
  // Finish filesystem work on the real clock, before the first widget
  // creates a review in the test binding's simulated frame loop.
  await prepare?.call(_sandbox);
  await ReplyFilter.instance.models.open();
}

const _messages = [
  '刚开始学习的时候，最有用的办法是先把原理画下来，再用自己的话讲一遍。',
  '从海边一路骑到山里，沿途看到的风景完全不同。',
  '这段镜头的光影很漂亮。期待下次更新！',
  '从最初的线稿到完整场景，中间每一个步骤都看得很清楚。\n谢谢分享过程。',
];

RcmdVideoItemModel _video(int i) => RcmdVideoItemModel.fromJson({
  'id': i + 1,
  'bvid': 'BV1xx411c7Xg',
  'cid': i + 1,
  'goto': 'av',
  'title': _messages[i % _messages.length],
  'duration': 100 + i,
  'pubdate': 1740000000 - i * 120,
  'owner': <String, dynamic>{'name': '制作组 ${i % 16}', 'mid': i + 1},
  'stat': <String, dynamic>{'view': i * 1317, 'like': i * 4, 'danmaku': i * 7},
});

ReplyInfo _comment(int i, {bool previews = false}) {
  final child = previews && i % 3 == 0 ? _comment(240 + i) : null;
  return ReplyInfo(
    id: Int64(i + 1),
    mid: Int64(i + 2),
    oid: Int64(1),
    like: Int64(i * 105),
    ctime: Int64(1740000000 + i),
    content: Content(message: _messages[i % _messages.length]),
    member: Member(name: '观众 ${i % 23}', mid: Int64(i + 2), level: Int64(4)),
    count: child == null ? Int64.ZERO : Int64.ONE,
    replies: [?child],
  );
}

DanmakuMsg _message(int i) => DanmakuMsg(
  name: '观众 ${i % 19}',
  text: _messages[i % _messages.length],
  extra: LiveDanmaku(id: i, mid: i + 1, dmType: 0, ts: i, ct: i),
);

/// Keep inputs and controllers outside the timed interval. No login, network
/// transport, production cache or persisted preferences are initialized.
class ScrollFixture with DynMixin {
  ScrollFixture(this.scene, {this.homeCard, this.previews = false})
    : assert(!previews || scene == Scene.comments);
  final bool previews;
  String get label => scene == Scene.other
      ? 'bands'
      : previews
      ? 'commentThreads'
      : scene.name;
  final Widget Function(RcmdVideoItemModel, double)? homeCard;
  final Scene scene;
  final controller = ScrollController();
  static const cases = [
    Scene.home,
    Scene.comments,
    Scene.settings,
    Scene.live,
    Scene.dynamics,
  ];

  late final Widget body = _create();
  late final LiveRoomController live = LiveRoomController('fixture', 1)
    // Offset zero now starts at the bottom. Keep the sequence of messages
    // encountered while scrolling the same as the original forward list.
    ..chat.prepend([for (var i = 239; i >= 0; i--) PublicMessage(_message(i))]);

  Widget _create() {
    switch (scene) {
      case Scene.other:
        // Keep the viewport, gestures, frame scheduling and clipping, but
        // remove all app cards, text, textures and network dependencies.
        return ListView.builder(
          controller: controller,
          itemExtent: 80,
          itemCount: 240,
          addRepaintBoundaries: false,
          itemBuilder: (_, i) => i.isEven
              ? const ColoredBox(color: Color(0xffccdde0))
              : const ColoredBox(color: Color(0xffaac5ce)),
        );
      case Scene.home:
        final videos = List.generate(240, _video);
        const grid = SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 210,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        );
        return LayoutBuilder(
          builder: (_, box) {
            // Production obtains the same width from ReflowGrid's tile geometry.
            final width =
                (box.maxWidth - grid.crossAxisSpacing) / grid.crossAxisCount;
            return GridView.builder(
              controller: controller,
              itemCount: videos.length,
              gridDelegate: grid,
              itemBuilder: (_, i) =>
                  homeCard?.call(videos[i], width) ??
                  VideoCardV(videoItem: videos[i], tileWidth: width),
            );
          },
        );
      case Scene.comments:
        final replies = List.generate(
          240,
          (i) => _comment(i, previews: previews),
        );
        return ListView.builder(
          controller: controller,
          itemCount: replies.length,
          itemBuilder: (_, i) =>
              ReplyItemGrpc(replyItem: replies[i], replyLevel: 1),
        );
      case Scene.settings:
        final fields = catalogEntries().toList();
        return ListView.builder(
          controller: controller,
          itemCount: fields.length,
          itemBuilder: (_, i) =>
              CatalogTile(node: fields[i].$1, path: fields[i].$2),
        );
      case Scene.live:
        return LiveRoomChatPanel(
          liveRoomController: live,
          isPP: false,
          controller: controller,
        );
      case Scene.dynamics:
        return SkeletonScope(
          child: GridView.builder(
            controller: controller,
            gridDelegate: skeDelegate,
            itemCount: 240,
            itemBuilder: (_, _) => const DynamicCardSkeleton(),
          ),
        );
      default:
        throw UnsupportedError(scene.name);
    }
  }

  void dispose() {
    if (scene == Scene.live) live.chat.dispose();
    controller.dispose();
  }
}
