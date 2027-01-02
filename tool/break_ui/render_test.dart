import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fixnum/fixnum.dart';
import 'package:flutter/rendering.dart'
    show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/search_text.dart';
import 'package:pilinarafuture/common/widgets/sliver_wrap.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/design/list_editor_dialog.dart';
import 'package:pilinarafuture/design/slider_dialog.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart' as loading;
import 'package:pilinarafuture/features/dynamics/presentation/mention_item.dart';
import 'package:pilinarafuture/features/favorites/presentation/profile_card.dart';
import 'package:pilinarafuture/features/people/presentation/follow_item.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart' show Session;
import 'package:pilinarafuture/grpc/bilibili/dagw/component/avatar/v1.pb.dart'
    show Layer;
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyControl, ReplyCardLabel;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/item.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:pilinarafuture/models_new/live/live_search/user_item.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/list.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/models_new/space/space_article/item.dart';
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/models_new/space/space_shop/item.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/pages/download/widgets/folder_card.dart';
import 'package:pilinarafuture/pages/dynamics_select_topic/widgets/item.dart';
import 'package:pilinarafuture/pages/fav/article/widget/item.dart';
import 'package:pilinarafuture/pages/history/widgets/item.dart';
import 'package:pilinarafuture/pages/live/widgets/live_item_app.dart';
import 'package:pilinarafuture/pages/live_search/widgets/live_search_user.dart';
import 'package:pilinarafuture/pages/login/view.dart';
import 'package:pilinarafuture/pages/member_article/widget/item.dart';
import 'package:pilinarafuture/pages/member_audio/widgets/item.dart';
import 'package:pilinarafuture/pages/member_cheese/widgets/item.dart';
import 'package:pilinarafuture/pages/member_coin_arc/widgets/item.dart';
import 'package:pilinarafuture/pages/member_comic/widgets/item.dart';
import 'package:pilinarafuture/pages/member_shop/widgets/item.dart';
import 'package:pilinarafuture/pages/member_video/widgets/video_card_h_member_video.dart';
import 'package:pilinarafuture/pages/pgc_index/widgets/pgc_card_v_pgc_index.dart';
import 'package:pilinarafuture/pages/rcmd/grid_layout.dart';
import 'package:pilinarafuture/pages/search_panel/article/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/user/widgets/item.dart';
import 'package:pilinarafuture/pages/subscription/widgets/item.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_action_bar.dart';
import 'package:pilinarafuture/pages/whisper/widgets/item.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/video_end_screen.dart';
import 'package:pilinarafuture/presentation/multi_select.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/update.dart';

class _HistorySelection with MultiSelectMixin<HistoryItemModel> {
  _HistorySelection(this.list) {
    addTearDown(selection.dispose);
  }

  @override
  final List<HistoryItemModel> list;
}

const modes = [
  'Demo data',
  'Worst case',
  'Empty',
  'One',
  '1,000 rows',
  'Partial',
];
const profiles = [
  (390, 780, 1.0, false, false),
  (320, 640, 1.0, false, false),
  (2560, 1080, 1.0, false, false),
  (320, 640, 1.6, false, false),
  (320, 640, 2.0, false, false),
  (390, 780, 1.0, true, false),
  (390, 780, 1.0, false, true),
  (780, 320, 1.6, false, false),
  (280, 640, 1.0, false, false),
  (320, 640, 1.0, false, false),
];
const names = [
  'Aleksandra Wiśniewska-Kowalczyk',
  'J',
  '👩🏽‍💻 Priya',
  'Đặng Thị Ngọc Hân',
  'نور الهدى عبد الرحمن',
  '城市轨道交通摄影与文化传播协会',
  'Jo',
  '王秀英',
  '  Sam   Lee ',
  'Ólafur Darri Ólafsson',
  'Seán O’Brien',
  '🦊 Fox',
];
const title = '从入门到实践：城市轨道交通摄影与后期处理完整教程（2026 年修订版）';
const host =
    'edge-shanghai-telecom-01.northwind-industries-holdings.example.com';
Map<String, WidgetBuilder> cases(int mode, double scale) {
  final mentions = ItemSelection<MentionItem>.byValue();
  addTearDown(mentions.dispose);
  // Same data boundary in every capture. Empty only clears collections.
  final partial = mode == 5;
  final stress = mode == 1 || mode == 4;
  final n = [4, 12, 0, 1, 1000, 3][mode];
  final count = [98, 12345678, 0, 1, 1000, 0][mode];
  final replies = mode == 1 ? 128456 : count;
  final collectionSize = mode == 1 ? 1284 : count;
  String name(int i) => stress ? names[i % names.length] : '小明';
  String label(int i) => stress
      ? [title, host, '第一行\n第二行', '**实测** &amp; <b>对照</b>', '   ', ...names][i %
            17]
      : '周末旅行';
  Map<String, dynamic> video(int i) => {
    'id': i + 1,
    'aid': i + 1,
    'goto': 'av',
    'title': label(i),
    'duration': stress ? 46800 : 90,
    'pubdate': i == 1 ? 0 : 1700000000,
    'owner': {'mid': i + 1, 'name': partial ? null : name(i)},
    'stat': {'view': count, 'danmaku': replies},
    if (stress) 'rcmd_reason': {'content': '已关注'},
  };
  late final history = _HistorySelection(
    List.generate(
      n,
      (i) => HistoryItemModel.fromJson({
        'history': {'business': i.isEven ? 'pgc' : 'archive'},
        'title': label(i),
        'show_title': stress ? '第 128 集：远方的列车' : '第 1 集',
        'videos': partial
            ? null
            : i.isEven
            ? 12
            : 1,
        'view_at': 1700000000,
        'author_name': name(i),
        'duration': stress ? 46800 : 90,
        'progress': i.isEven ? -1 : 45,
      }),
    ),
  );
  Widget rows(Widget Function(int) build, {double? height, double? width}) =>
      LayoutBuilder(
        builder: (_, box) {
          final w = box.maxWidth;
          final columns = width == null ? 1 : (w / width).ceil();
          return ListView.builder(
            itemCount: n,
            itemBuilder: (_, i) => Align(
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(
                width: w / columns,
                height: height,
                child: build(i),
              ),
            ),
          );
        },
      );
  Widget folder(bool manage) => rows(
    (i) => DownloadFolderCard(
      title: stress ? '城市轨道交通摄影与后期处理完整教程（2026 年修订版）' : '旅行',
      count: collectionSize,
      trailing: manage
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.drive_file_rename_outline),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            )
          : null,
    ),
    height: 100,
  );
  return {
    '首页推荐': (_) => GridView.builder(
      padding: RcmdGridLayout.margin,
      gridDelegate: RcmdGridLayout.delegate(
        cardWidth: 240,
        textScaler: TextScaler.linear(scale),
      ),
      itemCount: n,
      itemBuilder: (_, i) =>
          VideoCardV(videoItem: RcmdVideoItemModel.fromJson(video(i))),
    ),
    '热门视频': (_) => rows(
      (i) => VideoCardH(videoItem: HotVideoItemModel.fromJson(video(i))),
      height: 110,
      width: 480,
    ),
    '空间投稿': (_) => rows(
      (i) => VideoCardHMemberVideo(
        videoItem: SpaceArchiveItem.fromJson({
          ...video(i),
          'param': '${i + 1}',
          'play': count,
          'danmaku': replies,
          'publish_time_text': '2023-11-14',
          'history': {
            'progress': partial
                ? 0
                : stress
                ? 142
                : 30,
            'duration': partial ? 0 : 100,
          },
        }),
      ),
      height: 110,
      width: 480,
    ),
    '空间音频': (_) => rows(
      (i) => MemberAudioItem(
        SpaceAudioItem.fromJson({
          'title': label(i),
          'ctime': partial ? 1700000000 : 1700000000000,
          if (!partial) 'statistic': {'play': count, 'comment': replies},
        }),
      ),
      height: 110,
      width: 480,
    ),
    '空间课程': (_) => rows(
      (i) => MemberCheeseItem(
        item: SpaceCheeseItem.fromJson({
          'title': label(i),
          'ctime': partial ? '' : '1700000000',
          'status': stress ? '已更新至第 128 课时' : '已完结',
        }),
      ),
      height: 110,
      width: 480,
    ),
    '空间专栏': (_) => rows(
      (i) => MemberArticleItem(
        SpaceArticleItem.fromJson({
          'title': label(i),
          'publish_time_text': partial ? null : '2023-11-14',
          'stats': {'view': count, 'reply': replies},
        }),
      ),
      height: 110,
      width: 480,
    ),
    '空间收藏夹': (_) => rows(
      (i) => ProfileFolderCard(
        item: SpaceFavItemModel.fromJson({
          'title': label(i),
          'type': 21,
          'media_count': collectionSize,
          'view_count': count,
          if (!partial) 'upper': {'name': name(i)},
        }),
      ),
      height: 110,
      width: 480,
    ),
    '番剧索引': (_) => GridView.builder(
      gridDelegate: CaptionGridDelegate(
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        maxCrossAxisExtent: 144,
        childAspectRatio: .75,
        captionExtent: 50 * scale,
      ),
      itemCount: n,
      itemBuilder: (_, i) => PgcCardVPgcIndex(
        item: PgcIndexItem.fromJson({
          'title': label(i),
          'index_show': partial ? null : '更新至第 $collectionSize 话',
          'badge': '会员专享',
          'order': stress ? '1234.5万追番' : '98追番',
        }),
      ),
    ),
    '登录错误': (_) => SingleChildScrollView(
      child: HttpError(
        isSliver: false,
        errMsg: stress
            ? '连接超时，请检查网络设置。https://$host/video/connection/test'
            : null,
        onReload: () {},
      ),
    ),
    '下载管理': (_) => folder(true),
    '下载排序': (_) => folder(false),
    '直播用户': (_) => rows(
      (i) => LiveSearchUserItem(
        item: LiveSearchUserItemModel.fromJson({
          'name': partial && i == 0 ? null : name(i),
          'live_status': i.isEven ? 1 : 0,
          'areaName': partial ? null : '虚拟主播',
          'fansNum': count,
        }),
      ),
      height: 60,
      width: 480,
    ),
    '用户搜索': (_) => rows(
      (i) => SearchUserItem(
        item: SearchUserItemModel(
          uname: name(i),
          level: partial ? null : 6,
          fans: count,
          videos: collectionSize,
          officialVerify: stress
              ? BaseOfficialVerify.fromJson({
                  'type': 1,
                  'desc': '城市轨道交通摄影与文化传播协会官方账号',
                })
              : null,
        ),
      ),
      height: 66,
      width: 480,
    ),
    '专栏搜索': (_) => rows(
      (i) => SearchArticleItem(
        item: SearchArticleItemModel(
          title: [(isEm: false, text: label(i))],
          imageUrls: i.isEven ? [''] : null,
          pubTime: i == 1 ? 0 : 1700000000,
          view: partial ? null : count,
          reply: partial ? null : replies,
        ),
      ),
      height: 110,
      width: 480,
    ),
    '收藏专栏': (_) => rows(
      (i) => FavArticleItem(
        onDelete: () {},
        item: FavArticleItemModel.fromJson({
          'author': {'name': name(i)},
          'cover': i.isEven ? <String, dynamic>{} : null,
          'stat': {'like': '$replies'},
          'pub_time': partial ? null : '2023-11-14',
          'content': label(i),
        }),
      ),
      height: 110,
      width: 480,
    ),
    '直播推荐': (context) => LayoutBuilder(
      builder: (_, b) {
        const gap = Style.cardSpace;
        final w = (b.maxWidth + gap) / (b.maxWidth / (240 + gap)).ceil() - gap;
        return rows(
          (i) => Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: w,
              child: LiveCardVApp(
                item: CardLiveItem.fromJson({
                  'roomid': i + 1,
                  'title': partial ? null : label(i),
                  'uname': partial ? null : name(i),
                  'area_name': partial
                      ? null
                      : stress
                      ? '英雄联盟赛事'
                      : '音乐',
                  'watched_show': {
                    'text_large': stress ? '1284.5万人看过' : '98人看过',
                  },
                }),
              ),
            ),
          ),
          height: w / Style.aspectRatio + 90 * scale,
        );
      },
    ),
    '会员商品': (_) => LayoutBuilder(
      builder: (_, b) {
        final w = (b.maxWidth + 12) / (b.maxWidth / 252).ceil() - 12;
        return rows(
          (i) => Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: w,
              child: MemberShopItem(
                item: SpaceShopItem.fromJson({
                  'title': label(i),
                  'netPrice': {
                    'priceSymbol': partial ? null : '¥',
                    'netPrice': stress ? '12999.00' : '39.90',
                    'pricePrefix': stress ? '券后' : null,
                  },
                  if (stress)
                    'benefitInfos': [
                      {'prefix': '满', 'amount': '1000', 'suffix': '减100'},
                    ],
                  'itemSourceName': '会员购',
                }),
              ),
            ),
          ),
        );
      },
    ),
    '动态提及': (_) => rows(
      (i) => DynMentionItem(
        item: MentionItem.fromJson({
          'name': partial && i == 0 ? null : name(i),
          'uid': '$i',
          'fans': partial ? null : count,
        }),
        onTap: () {},
        selection: mentions,
      ),
    ),
    '动态话题': (_) => rows(
      (i) => DynTopicItem(
        item: TopicItem.fromJson({
          'name': label(i),
          'id': i,
          'view': count,
          'discuss': replies,
        }),
        onTap: (_) {},
      ),
    ),
    '搜索标签': (_) => CustomScrollView(
      slivers: [
        SliverFixedWrap(
          mainAxisExtent: 16 + 14 * scale,
          spacing: 8,
          runSpacing: 8,
          delegate: SliverChildBuilderDelegate(
            (_, i) => SearchText(
              text: label(i),
              height: 1,
              maxLines: 1,
              fontSize: 14,
              overflow: TextOverflow.ellipsis,
              padding: const EdgeInsets.fromLTRB(11, 8, 11, 0),
            ),
            childCount: n,
          ),
        ),
      ],
    ),
    '评论标签': (_) => rows(
      (i) => replyActionBarLayout(
        noPad: false,
        rightButton: const SizedBox(
          width: 40,
          height: 32,
          child: Icon(Icons.thumb_up),
        ),
        leftButtons: [
          const SizedBox(width: 120, height: 32),
          ReplyActionLabels(
            control: ReplyControl(
              cardLabels: [
                for (final s in [
                  'UP主觉得很赞',
                  if (stress) ...['精选', '作者回复过', '置顶'],
                ])
                  ReplyCardLabel(textContent: s),
              ],
            ),
            firstOnly: false,
            textStyle: const TextStyle(fontSize: 12),
            noPad: false,
          ),
        ],
      ),
    ),
    '片尾推荐': (_) => ColoredBox(
      color: const Color(0xFF171719),
      child: EndScreenLayout(
        onExit: () {},
        onDismiss: () {},
        author: const Text('UP', style: TextStyle(color: Colors.white)),
        actions: const Icon(Icons.replay, color: Colors.white),
        items: List.generate(
          n,
          (i) => HotVideoItemModel.fromJson({
            'title': label(i),
            'duration': stress ? 46800 : 90,
            'owner': {'name': name(i)},
            'stat': {'view': count, 'danmaku': replies},
          }),
        ),
        onSelect: (_) {},
      ),
    ),
    '屏蔽词编辑': (_) => ListEditorDialog(
      title: '屏蔽关键词',
      initialItems: List.generate(n, label),
    ),
    '卡片宽度': (_) => DualSliderDialog(
      title: Text(tr('pages.setting.models.style_settings.text_0d8bebbb')),
      value1: stress ? 500 : 300,
      value2: stress ? 150 : 240,
      description1: Text(
        tr('pages.setting.models.style_settings.text_a29608af'),
      ),
      description2: Text(
        tr('pages.setting.models.style_settings.text_d2909f16'),
      ),
      min: 150,
      max: 500,
      divisions: 35,
      precise: 0,
      suffix: 'dp',
    ),
    '更新提示': (_) => UpdateDialog(
      version: stress ? '1.10.0-preview.1284' : '1.0.0',
      body: stress ? '## 更新说明\n- $title\n- $host\n' * 20 : '修复已知问题',
      actions: [
        TextButton(onPressed: () {}, child: const Text('稍后')),
        FilledButton(onPressed: () {}, child: const Text('立即更新')),
      ],
    ),
    '私信列表': (_) => rows((i) {
      final session = Session();
      final info = session.ensureSessionInfo()..sessionName = name(i);
      if (!partial) {
        info.ensureAvatar().ensureFallbackLayers().layers.add(Layer());
      }
      session.ensureMsgSummary().rawMsg = label(i);
      session.ensureUnread()
        ..style = .UNREAD_STYLE_NUMBER
        ..number = Int64(collectionSize);
      return WhisperSessionItem(
        item: session,
        onAction: (_) {},
        onOpen: () {},
        openFolder: (_) {},
      );
    }),
    '关注列表': (_) => rows(
      (i) => FollowItem(
        item: FollowItemModel(
          mid: i + 1,
          uname: partial ? null : name(i),
          sign: partial ? null : label(i),
          attribute: i.isEven ? 2 : -1,
        ),
        isOwner: true,
      ),
    ),
    '空间漫画': (_) => rows(
      (i) => MemberComicItem(
        SpaceArchiveItem.fromJson({
          ...video(i),
          if (!partial) 'styles': '冒险 / 历史 / 科幻',
          if (!partial) 'label': '更新至第 $collectionSize 话',
        }),
      ),
      height: 110,
      width: 480,
    ),
    '空间投币': (_) => GridView.builder(
      gridDelegate: CaptionGridDelegate(
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        maxCrossAxisExtent: 240,
        childAspectRatio: Style.aspectRatio,
        captionExtent: 75 * scale,
      ),
      itemCount: n,
      itemBuilder: (_, i) => MemberCoinLikeItem(
        item: CoinLikeArcItem.fromJson({
          'title': partial ? null : label(i),
          'ctime': 1700000000,
          'play': count,
          'danmaku': replies,
          'duration': stress ? 46800 : 90,
        }),
      ),
    ),
    '订阅合集': (_) => rows(
      (i) => SubItem(
        item: SubItemModel.fromJson({
          'id': i + 1,
          'title': label(i),
          'type': i.isEven ? 11 : 21,
          'media_count': collectionSize,
          if (!partial) 'upper': {'name': name(i)},
        }),
        cancelSub: () {},
      ),
      height: 110,
      width: 480,
    ),
    '观看历史': (_) => rows(
      (i) => HistoryItem(
        ctr: history,
        onDelete: () {},
        item: history.list[i],
      ),
      height: 110,
      width: 480,
    ),
    '扫码登录': (_) => Center(
      child: LoginQrDisplay(
        boundaryKey: GlobalKey(),
        onReload: () {},
        state: n == 0
            ? loading.LoadingState<({String authCode, String url})>.loading()
            : partial
            ? const loading.Failure('验证码已失效，请重新获取')
            : loading.Success((
                authCode: 'demo',
                url: stress
                    ? 'https://$host/login/confirmation?source=desktop'
                    : 'https://example.org/login',
              )),
      ),
    ),
  };
}

typedef _Frame = (String, String, String);

Map<_Frame, File> _references(Directory out, String folder) {
  if (FileSystemEntity.identicalSync(folder, out.path)) {
    throw ArgumentError('UI_BASELINE 和 UI_OUTPUT 不能指向同一目录');
  }
  final index = File('$folder/results.json').readAsStringSync();
  final images = <_Frame, File>{};
  for (final row in (jsonDecode(index) as List).cast<Map<String, dynamic>>()) {
    final key = (
      row['component'] as String,
      row['profile'] as String,
      row['mode'] as String,
    );
    final image = row['image'] as String;
    if (!RegExp(r'^\d+-\d+-\d+\.png$').hasMatch(image) ||
        images.containsKey(key)) {
      throw FormatException('基准图文件名无效或案例重复 $key');
    }
    images[key] = File('$folder/$image');
  }
  return images;
}

// A single-component run has a cold cache even for assets already decoded
// by earlier rows in the complete run. Wait for the actual variants in this
// layout. A pump with a long simulated duration does not wait for image IO.
Future<void> _loadAssets(WidgetTester tester) async {
  final assets = <ImageProvider<Object>, BuildContext>{};
  for (final element in tester.allElements) {
    final image = switch (element.widget) {
      Image(:final image) => image,
      DecoratedBox(
        decoration: BoxDecoration(image: DecorationImage(:final image)),
      ) =>
        image,
      _ => null,
    };
    if (image is AssetImage ||
        image is ResizeImage && image.imageProvider is AssetImage) {
      assets[image!] = element;
    }
  }
  if (assets.isEmpty) return;
  var pending = assets.length;
  for (final entry in assets.entries) {
    unawaited(
      precacheImage(entry.key, entry.value).whenComplete(() {
        pending--;
      }),
    );
  }
  await tester.idle();
  final stopwatch = Stopwatch()..start();
  while (pending > 0) {
    if (stopwatch.elapsed > const Duration(seconds: 10)) {
      fail('仍有 $pending 张本地图片没有显示首帧');
    }
    // Decoding needs the host event loop. Animated assets also wait for
    // a Flutter frame to deliver their first image, even on a paused clock.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

Future<double?> _capture(
  RenderRepaintBoundary boundary,
  File file,
  File? reference,
) async {
  final image = await boundary.toImage();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final png = Uint8List.sublistView(bytes!);
    file.writeAsBytesSync(png);
    if (reference == null) return null;
    final result = await GoldenFileComparator.compareLists(
      png,
      reference.readAsBytesSync(),
    );
    try {
      return result.diffPercent;
    } finally {
      result.dispose();
    }
  } finally {
    image.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final baseline = env['UI_BASELINE'];
  final filter = env['UI_COMPONENT'];
  final out = Directory(
    env['UI_OUTPUT'] ??
        (baseline == null && filter == null
            ? 'build/break-ui'
            : 'build/break-ui-comparison'),
  );
  setUpAll(() async {
    out.createSync(recursive: true);
    final dir = await Directory.systemTemp.createTemp('pili_ui_');
    Hive.init(dir.path);
    localBoxes.localCache = await Hive.openBox('localCache');
    localBoxes.setting = await Hive.openBox('setting');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    await loadChineseStrings();
    for (final (family, path) in [
      if (File('/System/Library/Fonts/SFArabic.ttf').existsSync())
        ('Arabic', '/System/Library/Fonts/SFArabic.ttf'),
      if (File('/System/Library/Fonts/Apple Color Emoji.ttc').existsSync())
        ('Emoji', '/System/Library/Fonts/Apple Color Emoji.ttc'),
      (
        'Fixture',
        Platform.environment['UI_FONT'] ??
            '/System/Library/Fonts/STHeiti Light.ttc',
      ),
      (
        'MaterialIcons',
        'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final loader = FontLoader(family)
        ..addFont(
          Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
        );
      await loader.load();
    }
  });
  testWidgets('capture component matrix', (tester) async {
    final data = <Map<String, Object>>[];
    final references = baseline == null ? null : _references(out, baseline);
    final components = cases(0, 1).keys;
    if (filter != null) expect(components, contains(filter));
    final original = FlutterError.onError;
    try {
      for (final (p, (width, height, scale, dark, rtl)) in profiles.indexed) {
        if (p == profiles.length - 1) {
          await tester.runAsync(() => loadAppStrings(const [englishLocale]));
        }
        await tester.binding.setSurfaceSize(
          Size(width.toDouble(), height.toDouble()),
        );
        for (final m in [0, 1, 2, 3, 4, 5]) {
          final widgets = cases(m, scale);
          for (final (i, entry) in widgets.entries.indexed) {
            if (filter != null && filter != entry.key) continue;
            final key = GlobalKey();
            final issues = <String>{};
            FlutterError.onError = (details) {
              // Keep the first cause instead of the cascade of unlaid render boxes.
              final message = details.exceptionAsString().split('\n').first;
              if (issues.isEmpty ||
                  message.startsWith('A RenderFlex overflowed')) {
                issues.add(message);
              }
            };
            await tester.pumpWidget(
              MaterialApp(
                key: UniqueKey(),
                theme: ThemeData(
                  fontFamily: 'Fixture',
                  fontFamilyFallback: const ['Arabic', 'Emoji'],
                  brightness: dark ? Brightness.dark : Brightness.light,
                ),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width.toDouble(), height.toDouble()),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: RepaintBoundary(
                      key: key,
                      child: Scaffold(body: Builder(builder: entry.value)),
                    ),
                  ),
                ),
              ),
            );
            await _loadAssets(tester);
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump();
            for (final r
                in tester.allRenderObjects.whereType<RenderParagraph>()) {
              if (RegExp(r'null|NaN|Infinity').hasMatch(r.text.toPlainText())) {
                issues.add(r.text.toPlainText());
              }
            }
            final file = '$i-$p-$m.png';
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final profile =
                '$width × $height · ${(scale * 100).round()}% ${appLocale.languageCode}${dark ? " dark" : ""}${rtl ? " RTL" : ""}';
            final identity = (entry.key, profile, modes[m]);
            final reference = references?.remove(identity);
            final output = File('${out.path}/$file');
            final diff = await tester.runAsync(
              () => _capture(boundary, output, reference),
            );
            expect(output.lengthSync(), greaterThan(0));
            if (references != null && reference == null) issues.add('缺少基准图');
            if (reference != null && diff == null) issues.add('未能对照基准图');
            final changed = diff != null && diff > 0;
            if (changed) reference!.copySync('${out.path}/ref-$file');
            data.add({
              'component': entry.key,
              'profile': profile,
              'mode': modes[m],
              'diff': ?diff,
              if (changed) 'reference': 'ref-$file',
              'image': file,
              'issues': issues.toList(),
            });
            if (issues.isNotEmpty) debugPrint('$file ${entry.key} $issues');
          }
          File('${out.path}/results.json').writeAsStringSync(jsonEncode(data));
        }
      }
      final template = File('tool/break_ui/gallery.html').readAsStringSync();
      File('${out.path}/index.html').writeAsStringSync(
        template.replaceFirst(
          '/*DATA*/[]',
          jsonEncode(data).replaceAll('<', r'\u003c'),
        ),
      );
      expect(
        data,
        hasLength(
          profiles.length *
              modes.length *
              (filter == null ? components.length : 1),
        ),
      );
      if (references != null) {
        expect(
          references.keys.where((key) => filter == null || key.$1 == filter),
          isEmpty,
          reason: '有基准案例未运行',
        );
      }
      expect(
        data.where((row) => (row['issues'] as List).isNotEmpty),
        isEmpty,
        reason: '检查 ${out.path}/results.json 中的异常和缺失文本',
      );
    } finally {
      FlutterError.onError = original;
      await tester.pumpWidget(const SizedBox());
      await tester.binding.setSurfaceSize(null);
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
