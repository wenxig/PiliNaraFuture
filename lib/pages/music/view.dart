import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/hero.dart';
import 'package:pilinarafuture/common/widgets/marquee.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_to_box_adapter.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/http/music.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_page.dart';
import 'package:pilinarafuture/pages/music/controller.dart';
import 'package:pilinarafuture/pages/music/video/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class MusicDetailPage extends StatefulWidget {
  const MusicDetailPage({super.key, required this.id});
  final String id;

  @override
  State<MusicDetailPage> createState() => _MusicDetailPageState();
}

class _MusicDetailPageState extends CommonDynPageState<MusicDetailPage>
    with ModelOwner {
  @override
  late final MusicDetailController controller = own(
    MusicDetailController(widget.id),
  );

  @override
  ReplyShare shareReply() {
    final item = controller.infoState.peek().dataOrNull;
    final date = DateTime.tryParse(item?.musicPublish ?? '');
    return ReplyShare(
      enterUri: controller.shareUrl,
      cover: item?.mvCover,
      title: item?.musicTitle,
      square: true,
      publishedAt: date == null ? null : date.millisecondsSinceEpoch ~/ 1000,
    );
  }

  @override
  Widget build(BuildContext context) {
    return fabAnimWrapper(
      child: SimpleScaffold(
        appBar: _buildAppBar(),
        body: Padding(
          padding: EdgeInsets.only(left: padding.left, right: padding.right),
          child: isPortrait
              ? AppRefresh(
                  onRefresh: controller.onRefresh,
                  child: _buildBody(),
                )
              : _buildBody(),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    title: Padding(
      padding: const EdgeInsets.only(right: 12),
      child: SignalBuilder(
        builder: (_) {
          if (controller.infoState.value case Success(:final response)) {
            final showTitle = controller.showTitle.value;
            return AnimatedOpacity(
              curve: AppMotion.out,
              opacity: showTitle ? 1 : 0,
              duration: AppMotion.duration(context, AppMotion.title),
              child: IgnorePointer(
                ignoring: !showTitle,
                child: Row(
                  spacing: 8,
                  children: [
                    NetworkImgLayer(
                      src: response.mvCover,
                      width: 36,
                      height: 36,
                      type: ImageType.avatar,
                    ),
                    Text(response.musicTitle!),
                  ],
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    ),
    actions: isPortrait
        ? null
        : [ratioWidget(maxWidth), const SizedBox(width: 16)],
  );

  Widget _buildBody() => SignalBuilder(
    builder: (_) {
      switch (controller.infoState.value) {
        case Success(:final response):
          double padding = max(maxWidth / 2 - Grid.smallCardWidth, 0);
          final Widget child;
          if (isPortrait) {
            child = Padding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxWithOffsetAdapter(
                    offset: 45,
                    onVisibilityChanged: controller.showTitle.set,
                    child: _buildCard(response, maxWidth),
                  ),
                  SliverToBoxAdapter(child: _buildChart(response, maxWidth)),
                  buildReplyHeader(),
                  LoadView.sliver(
                    source: controller.loadingState,
                    builder: (_, state) => replyList(state),
                  ),
                ],
              ),
            );
          } else {
            padding = padding / 4;
            final flex = controller.ratio[0].toInt();
            final flex1 = controller.ratio[1].toInt();
            final leftWidth =
                (maxWidth - this.padding.horizontal) * (flex / (flex + flex1)) -
                padding;
            child = Row(
              children: [
                Expanded(
                  flex: flex,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.only(left: padding),
                        sliver: SliverToBoxAdapter(
                          child: _buildCard(response, leftWidth),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.only(
                          left: padding,
                          bottom: this.padding.bottom + 100,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _buildChart(response, leftWidth),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: flex1,
                  child: Padding(
                    padding: EdgeInsets.only(right: padding),
                    child: MiniScaffold(
                      body: AppRefresh(
                        onRefresh: controller.onRefresh,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            buildReplyHeader(),
                            LoadView.sliver(
                              source: controller.loadingState,
                              builder: (_, state) => replyList(state),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return ScaffoldLayout(body: child, fab: _buildBottom(response));
        default:
          return const SizedBox.shrink();
      }
    },
  );

  Widget _buildBottom(MusicDetail item) {
    if (!controller.showDynActionBar) {
      return Padding(
        padding: const .only(right: kFloatingActionButtonMargin),
        child: SlideTransition(position: fabAnimation, child: fabButton),
      );
    }

    final primary = theme.colorScheme.primary;
    final outline = theme.colorScheme.outline;
    final style = TextButton.styleFrom(
      tapTargetSize: .padded,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      foregroundColor: outline,
    );

    Widget textIconButton({
      required IconData icon,
      required String text,
      int? count,
      bool status = false,
      required VoidCallback onPressed,
      IconData? activatedIcon,
    }) {
      final color = status ? primary : outline;
      return TextButton.icon(
        onPressed: onPressed,
        icon: Icon(status ? activatedIcon : icon, size: 16, color: color),
        style: style,
        label: Text(
          count != null ? NumUtils.numFormat(count) : text,
          style: TextStyle(color: color),
        ),
      );
    }

    return SlideTransition(
      position: fabAnimation,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              right: kFloatingActionButtonMargin,
              bottom: kFloatingActionButtonMargin,
            ),
            child: replyButton,
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.08),
                ),
              ),
            ),
            padding: EdgeInsets.only(bottom: padding.bottom),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // TODO
                // Expanded(
                //   child: textIconButton(
                //     icon: FontAwesomeIcons.shareFromSquare,
                //     text: '转发',
                //     count: item.musicShares,
                //     onPressed: () {
                //       final data = controller.infoState.value.dataOrNull;
                //       if (data != null) {
                //         showModalBottomSheet(
                //           context: context,
                //           isScrollControlled: true,
                //           useSafeArea: true,
                //           builder: (context) => RepostPanel(
                //             rid: controller.oid,
                //             dynType: null,
                //             pic: data.mvCover,
                //             title: data.musicTitle,
                //           ),
                //         );
                //       }
                //     },
                //   ),
                // ),
                Expanded(
                  child: textIconButton(
                    icon: CustomIcons.share_node,
                    text: tr('pages.music.view.text_7e564575'),
                    onPressed: () => ShareUtils.shareText(controller.shareUrl),
                  ),
                ),
                Expanded(
                  child: Builder(
                    builder: (context) => textIconButton(
                      icon: FontAwesomeIcons.thumbsUp,
                      activatedIcon: FontAwesomeIcons.solidThumbsUp,
                      text: tr('pages.music.view.text_aced5d7f'),
                      count: item.wishCount,
                      status: item.wishListen ?? false,
                      onPressed: () async {
                        if (!activeAccounts.main.isLogin) {
                          SmartDialog.showToast(
                            tr('pages.music.view.showtoast_48144f96'),
                          );
                          return;
                        }
                        final hasLike = item.wishListen ?? false;
                        final res = await MusicHttp.wishUpdate(
                          controller.musicId,
                          hasLike,
                        );
                        if (res.isSuccess) {
                          if (hasLike) {
                            item.wishCount--;
                          } else {
                            item.wishCount++;
                          }
                          item.wishListen = !hasLike;
                          if (context.mounted) {
                            (context as Element).markNeedsBuild();
                          }
                        } else {
                          res.toast();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtist(Artist artist, TextStyle? style) {
    Widget child = Text('${artist.identity}: ${artist.name}', style: style);
    if (!artist.face.isNullOrEmpty) {
      child = Row(
        spacing: 2,
        mainAxisSize: MainAxisSize.min,
        children: [
          PendantAvatar(
            artist.face,
            size: 15,
            mid: artist.mid,
          ),
          child,
        ],
      );
    }
    child = PressTarget(
      onTap: artist.mid == null || artist.mid == 0
          ? () => Utils.copyText(artist.name!)
          : () => nav.space(artist.mid),
      child: child,
    );
    return child;
  }

  Widget _buildRank(int? rank, String name, [VoidCallback? onTap]) {
    final outline = theme.colorScheme.outline;
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(NumUtils.numFormat(rank)),
        Text(name, style: theme.textTheme.bodySmall!.copyWith(color: outline)),
      ],
    );
    return onTap == null
        ? child
        : InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  child,
                  Icon(size: 18, color: outline, Icons.keyboard_arrow_right),
                ],
              ),
            ),
          );
  }

  Widget _buildCard(MusicDetail item, double maxWidth) {
    final textTheme = theme.textTheme;
    return SizedBox(
      width: maxWidth,
      child: Card(
        margin: const EdgeInsets.all(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PressTarget(
                    onTap: () => showGallery(
                      imgList: [SourceModel(url: item.mvCover!)],
                    ),
                    child: fromHero(
                      tag: item.mvCover!,
                      child: NetworkImgLayer(
                        src: item.mvCover,
                        width: 80,
                        height: 80,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      spacing: 2,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PressTarget(
                          onTap: () => _searchMusic(item),
                          onLongPress: () => Utils.copyText(item.musicTitle!),
                          behavior: HitTestBehavior.opaque,
                          child: MarqueeText(
                            item.musicTitle!,
                            spacing: 30,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            if (!item.artistsList.isNullOrEmpty)
                              for (final artist in item.artistsList!)
                                _buildArtist(artist, textTheme.bodySmall),
                            if (!item.musicPublish.isNullOrEmpty)
                              Text(
                                tr('pages.music.view.text_fa479789', [
                                  item.musicPublish,
                                ]),
                                style: textTheme.bodySmall!.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 16,
                          children: [
                            if (item.achievement.isNotEmpty)
                              for (var i in item.achievement)
                                if (i.isNotEmpty)
                                  PBadge(
                                    text: i,
                                    type: .secondary,
                                    isStack: false,
                                    fontSize: 11,
                                  ),
                            if (item.mvCid != 0)
                              PressTarget(
                                onTap: () => openVideo(
                                  bvid: item.mvBvid,
                                  coverTag: item.mvCover,
                                  cid: item.mvCid,
                                  aid: item.mvAid,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: const .all(.circular(4)),
                                    color: theme.colorScheme.secondaryContainer
                                        .withValues(alpha: 0.5),
                                  ),
                                  child: Padding(
                                    padding: const .symmetric(
                                      vertical: 3,
                                      horizontal: 4,
                                    ),
                                    child: Row(
                                      mainAxisSize: .min,
                                      children: [
                                        Icon(
                                          Icons.play_circle_outline,
                                          size: 11,
                                          color: theme
                                              .colorScheme
                                              .onSecondaryContainer,
                                        ),
                                        Text(
                                          tr('pages.music.view.text_72be802d'),
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onSecondaryContainer,
                                            height: 1,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          strutStyle: const StrutStyle(
                                            leading: 0,
                                            height: 1,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SelectionText(
                [
                  if (!(item.originArtist ?? item.originArtistList)
                      .isNullOrEmpty)
                    tr('pages.music.view.selectiontext_2a2021f6', [
                      item.originArtist ?? item.originArtistList,
                    ]),
                  if (!item.album.isNullOrEmpty)
                    tr('pages.music.view.selectiontext_09832ccb', [item.album]),
                  if (!item.musicSource.isNullOrEmpty)
                    tr('pages.music.view.selectiontext_5ddfb71e', [
                      item.musicSource,
                    ]),
                ].join('\n'),
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('pages.music.view.text_cbaa5596')),
                  _buildRank(
                    item.hotSongHeat?.lastHeat,
                    tr('pages.music.view.buildrank_095f31ef'),
                  ),
                  _buildRank(
                    item.listenPv,
                    tr('pages.music.view.buildrank_dd1bd2ef'),
                  ),
                  _buildRank(
                    item.musicRelation,
                    tr('pages.music.view.buildrank_8221330c'),
                    () => openPage<void>(
                      context,
                      (_) => MusicRecommendPage(
                        input: (id: controller.musicId, item: item),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildChart(MusicDetail item, double maxWidth) {
    final heat = item.hotSongHeat?.songHeat;
    if (heat == null || heat.isEmpty) return null;
    final colorScheme = theme.colorScheme;
    int maxHeat = heat.first.heat;
    int minHeat = heat.first.heat;
    for (int i = 1; i < heat.length; i++) {
      final h = heat[i].heat;
      if (h > maxHeat) maxHeat = h;
      if (h < minHeat) minHeat = h;
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        spacing: 8,
        children: [
          Text(
            tr('pages.music.view.text_fc1e51ae', [heat.length]),
            style: theme.textTheme.titleMedium,
          ),
          SizedBox(
            width: maxWidth,
            height: maxWidth * 0.5,
            child: Padding(
              padding: const EdgeInsetsGeometry.only(top: 4, right: 22),
              child: LineChart(
                LineChartData(
                  lineTouchData: const LineTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        reservedSize: 55,
                        showTitles: true,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30 * sqrt2,
                        getTitlesWidget: (index, meta) {
                          return SideTitleWidget(
                            angle: -pi / 4,
                            space: 8 * sqrt2,
                            meta: meta,
                            child: Text(
                              DateFormatUtils.shortFormat.format(
                                DateTime.fromMillisecondsSinceEpoch(
                                  heat[index.toInt()].date * 1000,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: colorScheme.onSurface),
                  ),
                  minX: 0,
                  maxX: (heat.length - 1).toDouble(),
                  minY: minHeat.toDouble(),
                  maxY: maxHeat.toDouble(),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(
                        heat.length,
                        (index) => FlSpot(
                          index.toDouble(),
                          heat[index].heat.toDouble(),
                        ),
                      ),
                      color: colorScheme.primary,
                      barWidth: 1,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colorScheme.primary.withValues(alpha: 0.5),
                            colorScheme.onPrimary.withValues(alpha: 0.5),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: AppMotion.duration(context, AppMotion.title),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _searchMusic(MusicDetail item) {
    if (!PlatformUtils.isAndroid ||
        !PiliAndroidHelper.openMusic(
          item.musicTitle!,
          item.originArtist ?? item.originArtistList,
          item.album,
        )) {
      Utils.copyText(item.musicTitle!);
    }
  }
}
