import 'dart:math';

import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/hero.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/stat.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/episode.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/season.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/section.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/widgets/playback_download_speed.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class PgcIntroPage extends StatefulWidget {
  final String heroTag;
  final ShowEpisodes showEpisodes;
  final Function(PgcInfoModel videoDetail, List<VideoTagItem>? videoTags)
  showIntroDetail;
  final double maxWidth;
  final bool isPortrait;

  const PgcIntroPage({
    super.key,
    required this.heroTag,
    required this.showEpisodes,
    required this.showIntroDetail,
    required this.maxWidth,
    required this.isPortrait,
  });

  @override
  State<PgcIntroPage> createState() => _PgcIntroPageState();
}

class _PgcIntroPageState extends State<PgcIntroPage> {
  late final PgcIntroController introController;
  late final VideoDetailController videoDetailCtr;
  late ColorScheme colorScheme;

  @override
  void initState() {
    super.initState();
    introController = Get.putOrFind(
      () => PgcIntroController(
        Get.find<VideoDetailController>(tag: widget.heroTag),
      ),
      tag: widget.heroTag,
    );
    videoDetailCtr = introController.videoDetailCtr;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    final item = introController.pgcItem;
    final isPortrait = widget.isPortrait;
    Widget sliver = SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              _buildCover(item),
              Expanded(child: _buildInfoPanel(isPortrait, item)),
            ],
          ),
          const SizedBox(height: 6),
          // 点赞收藏转发 布局样式2
          if (introController.isPgc) actionGrid(item.stat!, introController),
          if (isPortrait ||
              !videoDetailCtr.plPlayerController.horizontalSeasonPanel) ...[
            // seasons
            if (item.hasSeasons)
              Padding(
                padding: const .only(top: 5),
                child: SeasonPanel(
                  pgcController: introController,
                  onSeasonChanged: () {
                    if (mounted) setState(() {});
                  },
                ),
              ),
            // 番剧分集
            if (item.hasEpisodes)
              EpisodePanel(
                pgcController: introController,
                showEpisodes: widget.showEpisodes,
                onChangeEpisode: introController.onChangeEpisode,
              ),
          ],
          if (item.hasSections)
            SectionPanel(
              pgcController: introController,
              showEpisodes: widget.showEpisodes,
              onChangeEpisode: introController.onChangeEpisode,
            ),
        ],
      ),
    );
    if (!introController.isPgc) {
      final brief = _buildBrief(item);
      if (brief != null) {
        sliver = SliverMainAxisGroup(slivers: [sliver, brief]);
      }
    }
    return SliverPadding(
      padding: const .fromLTRB(
        Style.safeSpace,
        Style.safeSpace,
        Style.safeSpace,
        Style.safeSpace + 50,
      ),
      sliver: sliver,
    );
  }

  Widget? _buildBrief(PgcInfoModel item) {
    final img = item.brief?.img;
    if (img != null && img.isNotEmpty) {
      final maxWidth = widget.maxWidth - 24;
      double padding = max(0, maxWidth - 400);
      final imgWidth = maxWidth - padding;
      padding = padding / 2;
      return SliverPadding(
        padding: .only(top: 10, left: padding, right: padding),
        sliver: SliverMainAxisGroup(
          slivers: img.map((e) {
            return SliverToBoxAdapter(
              child: NetworkImgLayer(
                type: .emote,
                src: e.url,
                width: imgWidth,
                height: imgWidth * e.aspectRatio,
              ),
            );
          }).toList(),
        ),
      );
    }
    return null;
  }

  Widget _buildCover(PgcInfoModel item) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => showGallery(imgList: [SourceModel(url: item.cover!)]),
          child: fromHero(
            tag: item.cover!,
            child: NetworkImgLayer(width: 115, height: 153, src: item.cover!),
          ),
        ),
        if (item.rating != null)
          PBadge(
            text: tr('pages.video.introduction.pgc.view.text_25b0979a', [
              item.rating!.score!,
            ]),
            top: null,
            right: 6,
            bottom: 6,
            left: null,
          ),
        if (!introController.isPgc)
          Positioned(
            right: 6,
            bottom: 6,
            child: SignalBuilder(
              builder: (_) {
                final isFav = introController.isFav.value;
                return iconButton(
                  size: 28,
                  iconSize: 26,
                  tooltip: tr(
                    'pages.video.introduction.pgc.view.tooltip_3d6a15eb',
                    [
                      isFav
                          ? tr(
                              'pages.video.introduction.pgc.view.argument_2cd0f3be',
                            )
                          : '',
                    ],
                  ),
                  onPressed: () => introController.onFavPugv(isFav),
                  icon: isFav
                      ? const Icon(Icons.star_rounded)
                      : const Icon(Icons.star_border_rounded),
                  bgColor: isFav
                      ? colorScheme.secondaryContainer
                      : colorScheme.onInverseSurface,
                  iconColor: isFav
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildInfoPanel(bool isPortrait, PgcInfoModel item) {
    if (introController.isPgc) {
      Widget subBtn() => SignalBuilder(
        builder: (_) {
          final isFollowed = introController.isFollowed.value;
          final followStatus = introController.followStatus.value;
          final target = introController.isAnime
              ? FollowTarget.anime
              : FollowTarget.series;
          return FilledButton.tonal(
            style: FilledButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              visualDensity: VisualDensity.compact,
              foregroundColor: isFollowed ? colorScheme.outline : null,
              backgroundColor: isFollowed ? colorScheme.onInverseSurface : null,
            ),
            onPressed: followStatus == -1
                ? null
                : () {
                    if (isFollowed) {
                      showPgcFollowDialog(
                        context: context,
                        target: target,
                        followStatus: followStatus,
                        onUpdateStatus: (followStatus) {
                          if (followStatus == -1) {
                            introController.pgcDel();
                          } else {
                            introController.pgcUpdate(followStatus);
                          }
                        },
                      );
                    } else {
                      introController.pgcAdd();
                    }
                  },
            child: Text(
              isFollowed ? target.following : target.follow,
            ),
          );
        },
      );
      Widget title() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          Expanded(
            child: Text(
              item.title!,
              style: const TextStyle(fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          subBtn(),
        ],
      );
      List<Widget> desc() => [
        Text(
          item.newEp!.desc!,
          style: TextStyle(fontSize: 12, color: colorScheme.outline),
        ),
        Text.rich(
          TextSpan(
            children: [
              if (item.areas?.isNotEmpty == true)
                TextSpan(text: '${item.areas!.first.name!}  '),
              TextSpan(text: item.publish!.pubTimeShow!),
            ],
          ),
          style: TextStyle(fontSize: 12, color: colorScheme.outline),
        ),
      ];
      Widget stat() => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 2,
        children: [
          StatWidget(type: .play, value: item.stat!.view),
          StatWidget(type: .danmaku, value: item.stat!.danmaku),
          if (!videoDetailCtr.isFileSource)
            PlaybackDownloadSpeed(
              inlineColor: colorScheme.outline.withValues(alpha: 0.8),
              controller: videoDetailCtr.plPlayerController,
            ),
          if (!isPortrait) ...desc(),
        ],
      );
      return GestureDetector(
        onTap: () =>
            widget.showIntroDetail(item, introController.videoTags.value),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 153,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title(),
              stat(),
              const SizedBox(height: 5),
              if (isPortrait) ...desc(),
              const SizedBox(height: 5),
              Expanded(
                child: Text(
                  tr('pages.video.introduction.pgc.view.text_2dca7822', [
                    item.evaluate,
                  ]),
                  style: TextStyle(fontSize: 13, color: colorScheme.outline),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // pugv
    Widget upInfo(int mid, String avatar, String name, {String? role}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => nav.space(mid),
          child: Row(
            spacing: 8,
            mainAxisSize: MainAxisSize.min,
            children: [
              PendantAvatar(
                avatar,
                size: 35,
                mid: mid,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name),
                  if (role != null && role.isNotEmpty)
                    Text(
                      role,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.outline,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.cooperators?.isNotEmpty == true) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 25,
              children: item.cooperators!.map((e) {
                return upInfo(e.mid!, e.avatar!, e.nickName!, role: e.role);
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
        ] else if (item.upInfo?.mid != null) ...[
          upInfo(item.upInfo!.mid!, item.upInfo!.avatar!, item.upInfo!.uname!),
          const SizedBox(height: 6),
        ],
        Text(item.title!, style: const TextStyle(fontSize: 16)),
        if (item.subtitle?.isNotEmpty == true) ...[
          const SizedBox(height: 5),
          Text(
            item.subtitle!,
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }

  Widget actionGrid(PgcStat stat, PgcIntroController introController) {
    final hold = context.watchFeature<TripleInput>();
    return SizedBox(
      height: 48,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: hold.progress,
              icon: const Icon(FontAwesomeIcons.thumbsUp),
              selectIcon: const Icon(FontAwesomeIcons.solidThumbsUp),
              selectStatus: introController.hasLike.value,
              semanticsLabel: tr(
                'pages.video.introduction.pgc.view.semanticslabel_aced5d7f',
              ),
              text: NumUtils.numFormat(stat.like),
              onStartTriple: hold.start,
              onCancelTriple: hold.end,
            ),
          ),
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: hold.progress,
              icon: const Icon(FontAwesomeIcons.b),
              selectIcon: const Icon(FontAwesomeIcons.b),
              onTap: () => introController.actionCoinVideo(context),
              selectStatus: introController.hasCoin,
              semanticsLabel: tr(
                'pages.video.introduction.pgc.view.semanticslabel_9e7e005e',
              ),
              text: NumUtils.numFormat(stat.coin),
            ),
          ),
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: hold.progress,
              icon: const Icon(FontAwesomeIcons.star),
              selectIcon: const Icon(FontAwesomeIcons.solidStar),
              onTap: () => introController.showFavBottomSheet(context),
              onLongPress: () => introController.showFavBottomSheet(
                context,
                isLongPress: true,
              ),
              selectStatus: introController.hasFav.value,
              semanticsLabel: tr(
                'pages.video.introduction.pgc.view.semanticslabel_60a53514',
              ),
              text: NumUtils.numFormat(stat.favorite),
            ),
          ),
          if (Pref.showCacheBtn)
            ActionItem(
              icon: const Icon(CustomIcons.download),
              onTap: () => videoDetailCtr.onDownload(context),
              text: tr('pages.video.introduction.pgc.view.text_e3ca04a9'),
              semanticsLabel: tr(
                'pages.video.introduction.pgc.view.semanticslabel_e3ca04a9',
              ),
            ),
          SignalBuilder(
            builder: (_) => ActionItem(
              icon: const Icon(FontAwesomeIcons.clock),
              selectIcon: const Icon(FontAwesomeIcons.solidClock),
              onTap: () =>
                  introController.handleAction(introController.viewLater),
              selectStatus: introController.hasLater.value,
              semanticsLabel: tr(
                'pages.video.introduction.pgc.view.semanticslabel_d2f25a68',
              ),
              text: tr('pages.video.introduction.pgc.view.text_d2f25a68'),
            ),
          ),
          ActionItem(
            icon: const Icon(FontAwesomeIcons.shareFromSquare),
            onTap: () => introController.actionShareVideo(context),
            selectStatus: false,
            semanticsLabel: tr(
              'pages.video.introduction.pgc.view.semanticslabel_02107ba3',
            ),
            text: NumUtils.numFormat(stat.share),
          ),
        ],
      ),
    );
  }
}
