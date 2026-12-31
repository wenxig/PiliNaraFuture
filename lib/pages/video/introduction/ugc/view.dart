import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/common/widgets/expandable.dart';
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show ReloadScrollPhysics;
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/translucent_column.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/staff.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/page.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/season.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/ugc_action.dart';
import 'package:pilinarafuture/pages/video/widgets/playback_download_speed.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/bili_colors.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

class UgcIntroPanel extends StatefulWidget {
  const UgcIntroPanel({
    super.key,
    required this.heroTag,
    required this.showAiBottomSheet,
    required this.showAiChatBottomSheet,
    required this.showEpisodes,
    required this.onShowMemberPage,
    required this.isPortrait,
    required this.isHorizontal,
  });
  final String heroTag;
  final Function showAiBottomSheet;
  final VoidCallback showAiChatBottomSheet;
  final ShowEpisodes showEpisodes;
  final ValueChanged<int> onShowMemberPage;
  final bool isPortrait;
  final bool isHorizontal;

  @override
  State<UgcIntroPanel> createState() => _UgcIntroPanelState();
}

class _UgcIntroPanelState extends State<UgcIntroPanel> {
  late ColorScheme colorScheme;
  late final UgcIntroController introController;
  late final VideoDetailController videoDetailCtr =
      Get.find<VideoDetailController>(tag: widget.heroTag);

  @override
  void initState() {
    super.initState();
    introController = Get.putOrFind(
      () => UgcIntroController(videoDetailCtr),
      tag: widget.heroTag,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait = widget.isPortrait;
    final isHorizontal = !isPortrait && widget.isHorizontal;
    return SliverPadding(
      padding: const .only(
        left: Style.safeSpace,
        right: Style.safeSpace,
        top: 10,
      ),
      sliver: SignalBuilder(
        builder: (_) {
          final videoDetail = introController.videoDetail.value;
          final isLoading = videoDetail.bvid == null;
          return SliverToBoxAdapter(
            child: GestureDetector(
              onTap: isLoading
                  ? null
                  : () {
                      feedBack();
                      introController.expand.invert();
                    },
              child: TranslucentColumn(
                crossAxisAlignment: .start,
                children: [
                  NoTranslucentArea(
                    child: _buildOwnerInfo(
                      isLoading,
                      isPortrait,
                      isHorizontal,
                      videoDetail,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildTitle(isLoading, isHorizontal, videoDetail),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: .start,
                    children: [
                      Expanded(
                        child: _buildInfo(
                          videoDetail.stat,
                          videoDetail.pubdate,
                        ),
                      ),
                      if (introController.enableAi)
                        Padding(
                          padding: const .symmetric(horizontal: 8),
                          child: SizedBox(width: 18, height: 26, child: _aiBtn),
                        ),
                    ],
                  ),
                  if (introController.showArgueMsg)
                    if (videoDetail.argueInfo?.argueMsg case final argueMsg?
                        when argueMsg.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      _buildArgueInfo(argueMsg),
                    ],
                  if (isHorizontal && PlatformUtils.isDesktop)
                    ..._infos(videoDetail)
                  else
                    SignalBuilder(
                      builder: (_) => PassthroughArea(
                        child: ListMorph(
                          open: introController.expand.value,
                          origin: Alignment.topLeft,
                          child: TranslucentColumn(
                            mainAxisSize: .min,
                            crossAxisAlignment: .start,
                            children: _infos(videoDetail),
                          ),
                        ),
                      ),
                    ),
                  SignalBuilder(
                    builder: (_) => introController.status.value
                        ? const SizedBox.shrink()
                        : Center(
                            child: TextButton.icon(
                              icon: const Icon(Icons.refresh),
                              onPressed: () {
                                introController
                                  ..status.value = true
                                  ..queryVideoIntro();
                                if (videoDetailCtr.videoUrl.isNullOrEmpty &&
                                    !videoDetailCtr.isQuerying) {
                                  videoDetailCtr.queryVideoUrl();
                                }
                              },
                              label: Text(
                                tr(
                                  'pages.video.introduction.ugc.view.text_38002068',
                                ),
                              ),
                            ),
                          ),
                  ),
                  // 点赞收藏转发 布局样式2
                  if (!isHorizontal) ...[
                    const SizedBox(height: 8),
                    actionGrid(
                      context,
                      isLoading,
                      introController,
                      videoDetail.stat,
                    ),
                  ],
                  // 合集
                  if (!isLoading &&
                      (isPortrait ||
                          !videoDetailCtr
                              .plPlayerController
                              .horizontalSeasonPanel)) ...[
                    if (videoDetail.hasSeason)
                      NoTranslucentArea(
                        child: SeasonPanel(
                          showEpisodes: widget.showEpisodes,
                          ugcIntroController: introController,
                        ),
                      ),
                    if (videoDetail.hasParts)
                      NoTranslucentArea(
                        child: PagePanel(
                          ugcIntroController: introController,
                          bvid: introController.bvid,
                          showEpisodes: widget.showEpisodes,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildArgueInfo(String argueMsg) {
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: .middle,
            child: Padding(
              padding: const .only(right: 2),
              child: Icon(
                size: 13,
                Icons.error_outline,
                color: colorScheme.outline,
              ),
            ),
          ),
          TextSpan(text: argueMsg),
        ],
      ),
      style: TextStyle(fontSize: 12, color: colorScheme.outline),
    );
  }

  Widget _buildTitle(
    bool isLoading,
    bool isHorizontal,
    VideoDetailData videoDetail,
  ) {
    if (isLoading) {
      return _buildVideoTitle(videoDetail);
    } else if (isHorizontal && PlatformUtils.isDesktop) {
      return _buildVideoTitle(videoDetail, isSelectable: true);
    }
    return SignalBuilder(
      builder: (_) => ExpandablePanel(
        collapsed: _gestureVideoTitle(videoDetail),
        expanded: _gestureVideoTitle(videoDetail, isExpand: true),
        expand: introController.expand.value,
      ),
    );
  }

  Widget _gestureVideoTitle(
    VideoDetailData videoDetail, {
    bool isExpand = false,
  }) {
    return GestureDetector(
      onLongPress: () {
        Feedback.forLongPress(context);
        Utils.copyText(videoDetail.title ?? '');
      },
      child: _buildVideoTitle(videoDetail, isExpand: isExpand),
    );
  }

  List<Widget> _infos(VideoDetailData videoDetail) => [
    const SizedBox(height: 8, width: .infinity),
    Row(
      spacing: 12,
      mainAxisSize: .min,
      children: [
        GestureDetector(
          onTap: () => Utils.copyText(introController.bvid),
          child: Text(
            introController.bvid,
            style: TextStyle(fontSize: 14, color: colorScheme.secondary),
          ),
        ),
        GestureDetector(
          onTap: () => Utils.copyText('av${introController.aid}'),
          child: Text(
            tr('pages.video.introduction.ugc.view.text_6ef52c41', [
              introController.aid,
            ]),
            style: TextStyle(fontSize: 14, color: colorScheme.secondary),
          ),
        ),
      ],
    ),
    if (videoDetail.descV2 case final descV2? when descV2.isNotEmpty) ...[
      const SizedBox(height: 8),
      SelectionText.rich(
        buildDesc(descV2),
        style: const TextStyle(height: 1.4),
      ),
    ],
    NoTranslucentArea(
      child: SignalBuilder(
        builder: (_) {
          final videoTags = introController.videoTags.value;
          if (videoTags == null || videoTags.isEmpty) {
            return const SizedBox.shrink();
          }
          return _buildTags(videoTags);
        },
      ),
    ),
  ];

  WidgetSpan _labelWidget(String text, Color bgColor, Color textColor) {
    return WidgetSpan(
      alignment: .middle,
      child: Container(
        padding: const .symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: Text(
          text,
          textScaler: TextScaler.noScaling,
          strutStyle: const StrutStyle(leading: 0, height: 1, fontSize: 12),
          style: TextStyle(
            height: 1,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildVideoTitle(
    VideoDetailData videoDetail, {
    bool isExpand = false,
    bool isSelectable = false,
  }) {
    Widget child() {
      final videoLabel = videoDetailCtr.videoLabel.value;
      final textSpan = TextSpan(
        children: [
          if (videoLabel.isNotEmpty) ...[
            WidgetSpan(
              alignment: .middle,
              child: Container(
                padding: const .symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Stack(
                      clipBehavior: .none,
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: colorScheme.onSecondaryContainer,
                        ),
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 12,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ],
                    ),
                    Text(
                      videoLabel,
                      textScaler: TextScaler.noScaling,
                      strutStyle: const StrutStyle(
                        leading: 0,
                        height: 1,
                        fontSize: 13,
                      ),
                      style: TextStyle(
                        height: 1,
                        fontSize: 13,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const TextSpan(text: ' '),
          ],
          if (videoDetail.isUpowerExclusive == true) ...[
            _labelWidget(
              tr('pages.video.introduction.ugc.view.labelwidget_4997cd92'),
              colorScheme.isDark
                  ? colorScheme.error
                  : colorScheme.errorContainer,
              colorScheme.isDark
                  ? colorScheme.onError
                  : colorScheme.onErrorContainer,
            ),
            const TextSpan(text: ' '),
          ] else if (videoDetail.rights?.isSteinGate == 1) ...[
            _labelWidget(
              tr('pages.video.introduction.ugc.view.labelwidget_f6ee818b'),
              colorScheme.secondaryContainer,
              colorScheme.onSecondaryContainer,
            ),
            const TextSpan(text: ' '),
          ],
          TextSpan(text: videoDetail.title),
        ],
      );
      if (isSelectable) {
        return SelectionText.rich(
          textSpan,
          style: const TextStyle(fontSize: 16),
        );
      }
      return Text.rich(
        textSpan,
        maxLines: isExpand ? null : 2,
        overflow: isExpand ? null : .ellipsis,
        style: const TextStyle(fontSize: 16),
      );
    }

    if (videoDetailCtr.plPlayerController.enableSponsorBlock) {
      return SignalBuilder(builder: (_) => child());
    }
    return child();
  }

  Widget followButton(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        int attr = introController.followStatus.value.attribute ?? 0;
        return TextButton(
          onPressed: () => introController.actionRelationMod(context),
          style: TextButton.styleFrom(
            tapTargetSize: .shrinkWrap,
            visualDensity: const VisualDensity(vertical: -2.8),
            foregroundColor: attr != 0
                ? colorScheme.outline
                : colorScheme.onSecondaryContainer,
            backgroundColor: attr != 0
                ? colorScheme.onInverseSurface
                : colorScheme.secondaryContainer,
          ),
          child: Text(switch (attr) {
            1 => tr('pages.video.introduction.ugc.view.text_d2f0917c'),
            2 => tr('pages.video.introduction.ugc.view.text_9fe1d0c9'),
            4 || 6 => tr('pages.video.introduction.ugc.view.text_04bec655'),
            128 => tr('pages.video.introduction.ugc.view.text_7e661099'),
            -10 => tr('pages.video.introduction.ugc.view.text_54148812'),
            _ => tr('pages.video.introduction.ugc.view.text_e3a3699a'),
          }, style: const TextStyle(fontSize: 13)),
        );
      },
    );
  }

  Widget actionGrid(
    BuildContext context,
    bool isLoading,
    UgcIntroController introController,
    VideoStat? stat,
  ) {
    return SizedBox(
      height: 48,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          UgcAction(
            type: .like,
            intro: introController,
            count: () => !isLoading ? NumUtils.numFormat(stat!.like) : null,
          ),
          SignalBuilder(
            builder: (_) => ActionItem(
              icon: const Icon(FontAwesomeIcons.thumbsDown),
              selectIcon: const Icon(FontAwesomeIcons.solidThumbsDown),
              onTap: () => introController.handleAction(
                introController.actionDislikeVideo,
              ),
              selectStatus: introController.hasDislike.value,
              semanticsLabel: tr(
                'pages.video.introduction.ugc.view.semanticslabel_85b73b13',
              ),
              text: tr('pages.video.introduction.ugc.view.text_85b73b13'),
            ),
          ),
          UgcAction(
            type: .coin,
            intro: introController,
            count: () => !isLoading ? NumUtils.numFormat(stat!.coin) : null,
          ),
          UgcAction(
            type: .favorite,
            intro: introController,
            count: () => !isLoading ? NumUtils.numFormat(stat!.favorite) : null,
          ),
          if (Pref.showCacheBtn)
            ActionItem(
              icon: const Icon(CustomIcons.download),
              onTap: () => videoDetailCtr.onDownload(context),
              text: tr('pages.video.introduction.ugc.view.text_e3ca04a9'),
              semanticsLabel: tr(
                'pages.video.introduction.ugc.view.semanticslabel_e3ca04a9',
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
                'pages.video.introduction.ugc.view.semanticslabel_d2f25a68',
              ),
              text: tr('pages.video.introduction.ugc.view.text_d2f25a68'),
            ),
          ),
          ActionItem(
            icon: const Icon(FontAwesomeIcons.shareFromSquare),
            onTap: () => introController.actionShareVideo(context),
            selectStatus: false,
            semanticsLabel: tr(
              'pages.video.introduction.ugc.view.semanticslabel_7e564575',
            ),
            text: !isLoading ? NumUtils.numFormat(stat!.share!) : null,
          ),
          if (Pref.enableAiChat)
            ActionItem(
              icon: const Icon(Icons.auto_awesome),
              onTap: widget.showAiChatBottomSheet,
              selectStatus: false,
              semanticsLabel: tr(
                'pages.video.introduction.ugc.view.semanticslabel_27d19cdd',
              ),
              text: 'AI',
            ),
        ],
      ),
    );
  }

  static final RegExp urlRegExp = RegExp(
    Constants.urlRegex.pattern + r'|av\d+|bv[a-z\d]{10}|(?:\d+[:：])?\d+[:：]\d+',
    caseSensitive: false,
  );

  static final youtubeRegExp = RegExp(
    r'(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-z0-9_\-]{11})',
    caseSensitive: false,
  );

  TextSpan buildDesc(List<DescV2> descV2) {
    // type
    // 1 普通文本
    // 2 @用户
    final List<TextSpan> spanChildren = descV2.map((currentDesc) {
      switch (currentDesc.type) {
        case 1:
          final List<InlineSpan> spanChildren = <InlineSpan>[];
          currentDesc.rawText?.splitMapJoin(
            urlRegExp,
            onMatch: (Match match) {
              final matchStr = match[0]!;
              final matchStrLowerCase = matchStr.toLowerCase();
              if (matchStrLowerCase.startsWith('http')) {
                spanChildren.add(
                  TextSpan(
                    text: matchStr,
                    style: TextStyle(color: colorScheme.primary),
                    recognizer: NoDeadlineTapGestureRecognizer()
                      ..onTap = () async {
                        if (videoDetailCtr
                            .plPlayerController
                            .enableSponsorBlock) {
                          final duration =
                              videoDetailCtr.data.timeLength ??
                              videoDetailCtr
                                  .plPlayerController
                                  .durationInMilliseconds;
                          if (duration > 0) {
                            final ytbId = youtubeRegExp
                                .firstMatch(matchStr)
                                ?.group(1);
                            if (ytbId != null) {
                              final bvid = videoDetailCtr.bvid;
                              final cid = videoDetailCtr.cid.value;

                              SmartDialog.showLoading();
                              final hasPortVideo =
                                  (await SponsorBlock.getPortVideo(
                                    bvid: bvid,
                                    cid: cid,
                                  )).dataOrNull ==
                                  ytbId;
                              SmartDialog.dismiss();

                              if (!mounted) return;
                              final confirmed = await showConfirmDialog(
                                context: context,
                                title: Text(
                                  tr(
                                    'pages.video.introduction.ugc.view.text_6a6b213a',
                                  ),
                                ),
                                content: Text(
                                  tr(
                                    'pages.video.introduction.ugc.view.text_a7489597',
                                    [
                                      hasPortVideo
                                          ? ""
                                          : tr(
                                              'pages.video.introduction.ugc.view.argument_6de6dee8',
                                            ),
                                      hasPortVideo
                                          ? tr(
                                              'pages.video.introduction.ugc.view.argument_a3b445ef',
                                            )
                                          : "",
                                      ytbId,
                                    ],
                                  ),
                                ),
                              );
                              if (!hasPortVideo && confirmed) {
                                final res = await SponsorBlock.postPortVideo(
                                  bvid: bvid,
                                  cid: cid,
                                  ytbId: ytbId,
                                  videoDuration: (duration / 1000).round(),
                                );
                                SmartDialog.showToast(
                                  tr(
                                    'pages.video.introduction.ugc.view.showtoast_40b86c30',
                                    [
                                      res.isSuccess
                                          ? tr(
                                              'pages.video.introduction.ugc.view.argument_053461ce',
                                            )
                                          : tr(
                                              'pages.video.introduction.ugc.view.argument_ad0fce57',
                                              [res],
                                            ),
                                    ],
                                  ),
                                );
                                return;
                              }
                            }
                          }
                        }
                        PageUtils.handleWebview(matchStr);
                      },
                  ),
                );
              } else if (matchStrLowerCase.startsWith('av')) {
                try {
                  int aid = int.parse(matchStr.substring(2));
                  IdUtils.av2bv(aid);
                  spanChildren.add(
                    TextSpan(
                      text: matchStr,
                      style: TextStyle(color: colorScheme.primary),
                      recognizer: NoDeadlineTapGestureRecognizer()
                        ..onTap = () => PiliScheme.videoPush(aid, null),
                    ),
                  );
                } catch (e) {
                  spanChildren.add(TextSpan(text: matchStr));
                }
              } else if (matchStrLowerCase.startsWith('bv')) {
                try {
                  IdUtils.bv2av(matchStr);
                  spanChildren.add(
                    TextSpan(
                      text: matchStr,
                      style: TextStyle(color: colorScheme.primary),
                      recognizer: NoDeadlineTapGestureRecognizer()
                        ..onTap = () => PiliScheme.videoPush(null, matchStr),
                    ),
                  );
                } catch (e) {
                  spanChildren.add(TextSpan(text: matchStr));
                }
              } else {
                spanChildren.add(
                  TextSpan(
                    text: matchStr,
                    style: TextStyle(color: colorScheme.primary),
                    recognizer: NoDeadlineTapGestureRecognizer()
                      ..onTap = () {
                        try {
                          Get.find<VideoDetailController>(
                            tag: widget.heroTag,
                          ).plPlayerController.seekTo(
                            Duration(
                              seconds: DurationUtils.parseDuration(matchStr),
                            ),
                          );
                        } catch (_) {}
                      },
                  ),
                );
              }
              return '';
            },
            onNonMatch: (String nonMatchStr) {
              spanChildren.add(TextSpan(text: nonMatchStr));
              return '';
            },
          );
          return TextSpan(children: spanChildren);
        case 2:
          final Color colorSchemePrimary = colorScheme.primary;
          return TextSpan(
            text: '@${currentDesc.rawText}',
            style: TextStyle(color: colorSchemePrimary),
            recognizer: NoDeadlineTapGestureRecognizer()
              ..onTap = () => nav.space(currentDesc.bizId),
          );
        default:
          return const TextSpan();
      }
    }).toList();
    return TextSpan(children: spanChildren);
  }

  Widget _buildOwnerInfo(
    bool isLoading,
    bool isPortrait,
    bool isHorizontal,
    VideoDetailData videoDetail,
  ) {
    final mid = videoDetail.owner?.mid;
    return Row(
      children: [
        if (videoDetail.staff case final staff? when staff.isNotEmpty)
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: .horizontal,
              hitTestBehavior: .translucent,
              physics: ReloadScrollPhysics(controller: introController),
              child: Row(
                spacing: 25,
                children: staff
                    .map((e) => _buildStaff(isPortrait, mid, e))
                    .toList(),
              ),
            ),
          )
        else ...[
          Expanded(
            child: Align(
              alignment: .centerLeft,
              child: _buildAvatar(() {
                if (mid != null) {
                  feedBack();
                  if (!isPortrait && introController.horizontalMemberPage) {
                    widget.onShowMemberPage(mid);
                  } else {
                    nav.space(mid, fromViewAid: videoDetailCtr.aid);
                  }
                }
              }),
            ),
          ),
          followButton(context),
        ],
        if (isHorizontal) ...[
          const SizedBox(width: 10),
          Expanded(
            child: actionGrid(
              context,
              isLoading,
              introController,
              videoDetail.stat,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStaff(bool isPortrait, int? ownerMid, Staff item) {
    void onTap() => nav.space(item.mid, fromViewAid: videoDetailCtr.aid);
    return GestureDetector(
      behavior: .opaque,
      onTap: () {
        if (ownerMid != null &&
            item.mid == ownerMid &&
            !isPortrait &&
            introController.horizontalMemberPage) {
          widget.onShowMemberPage(ownerMid);
        } else {
          onTap();
        }
      },
      onSecondaryTap:
          PlatformUtils.isDesktop && introController.horizontalMemberPage
          ? onTap
          : null,
      child: Row(
        children: [
          Stack(
            clipBehavior: .none,
            children: [
              PendantAvatar(
                item.face,
                size: 35,
                mid: item.mid,
              ),
              if (item.official?.type case final type? when type != -1)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: .circle,
                      color: colorScheme.surface,
                    ),
                    child: item.official?.type == 0
                        ? const Icon(
                            Icons.offline_bolt,
                            color: BiliColors.yellow,
                            size: 14,
                          )
                        : const Icon(
                            Icons.offline_bolt,
                            color: Colors.lightBlueAccent,
                            size: 14,
                          ),
                  ),
                ),
              Positioned(
                top: 0,
                right: -6,
                child: SignalBuilder(
                  builder: (_) {
                    if (introController.staffRelations['status'] == true &&
                        introController.staffRelations['${item.mid}'] == null) {
                      return Material(
                        type: .circle,
                        color: colorScheme.secondaryContainer,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => RequestUtils.actionRelationMod(
                            context: context,
                            mid: item.mid,
                            isFollow: false,
                            afterMod: (val) =>
                                introController.staffRelations['${item.mid}'] =
                                    true,
                          ),
                          child: Padding(
                            padding: const .all(2),
                            child: Icon(
                              MdiIcons.plus,
                              size: 16,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(
                remarkedName(
                  item.mid is int ? item.mid : int.tryParse('${item.mid}'),
                  item.name!,
                ),
                maxLines: 1,
                overflow: .ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: (item.vip?.status ?? 0) > 0 && item.vip?.type == 2
                      ? colorScheme.vipColor
                      : null,
                ),
              ),
              Text(
                item.title!,
                style: TextStyle(fontSize: 12, color: colorScheme.outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(VoidCallback onPushMember) => GestureDetector(
    onTap: onPushMember,
    behavior: .opaque,
    onSecondaryTap:
        PlatformUtils.isDesktop && introController.horizontalMemberPage
        ? () => nav.space(
            introController.userStat.value.card?.mid,
            fromViewAid: videoDetailCtr.aid,
          )
        : null,
    child: SignalBuilder(
      builder: (_) {
        final userStat = introController.userStat.value;
        final isVip = (userStat.card?.vip?.status ?? 0) > 0;
        final ownerMid = int.tryParse(userStat.card?.mid ?? '');
        return Row(
          spacing: 10,
          mainAxisSize: .min,
          children: [
            PendantAvatar(
              userStat.card?.face,
              size: 35,
              badgeSize: 14,
              pendantImage: userStat.card?.pendant?.image,
              vipStatus: userStat.card?.vip?.status,
              officialType: userStat.card?.official?.type,
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text.rich(
                    maxLines: 1,
                    overflow: .ellipsis,
                    TextSpan(
                      children: [
                        TextSpan(
                          text: remarkedName(
                            ownerMid,
                            userStat.card?.name ?? '',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: isVip && userStat.card?.vip?.type == 2
                                ? colorScheme.vipColor
                                : null,
                          ),
                        ),
                        if (!replaceNames && remarkOf(ownerMid) != null)
                          TextSpan(
                            text: '（${remarkOf(ownerMid)}）',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    tr('pages.video.introduction.ugc.view.text_6e791c2a', [
                      NumUtils.numFormat(userStat.follower),
                      tr(
                        'pages.video.introduction.ugc.view.argument_c4fc91f5',
                        [
                          NumUtils.numFormat(userStat.archiveCount),
                        ],
                      ),
                    ]),
                    style: TextStyle(fontSize: 12, color: colorScheme.outline),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildInfo(VideoStat? stat, int? pubdate) {
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatWidget(type: .play, value: stat?.view, color: colorScheme.outline),
        StatWidget(
          type: .danmaku,
          value: stat?.danmaku,
          color: colorScheme.outline,
        ),
        Text(
          DateFormatUtils.format(pubdate),
          style: TextStyle(fontSize: 12, color: colorScheme.outline),
        ),
        ValueListenableBuilder(
          valueListenable: activeAccounts.anonymity,
          builder: (_, anonymous, child) =>
              anonymous ? child! : const SizedBox.shrink(),
          child: Icon(
            MdiIcons.incognito,
            size: 15,
            color: colorScheme.outline,
            semanticLabel: tr(
              'pages.video.introduction.ugc.view.semanticlabel_21abaa39',
            ),
          ),
        ),
        if (introController.isShowOnlineTotal)
          SignalBuilder(
            builder: (_) => Text(
              tr('pages.video.introduction.ugc.view.text_04768d50', [
                introController.total.value,
              ]),
              style: TextStyle(fontSize: 12, color: colorScheme.outline),
            ),
          ),
        if (!videoDetailCtr.isFileSource)
          PlaybackDownloadSpeed(
            controller: videoDetailCtr.plPlayerController,
            inlineColor: colorScheme.outline,
          ),
      ],
    );
  }

  Widget get _aiBtn => Center(
    child: GestureDetector(
      behavior: .opaque,
      onTap: () async {
        if (introController.aiConclusionResult == null) {
          await introController.aiConclusion();
        }
        if (introController.aiConclusionResult case AiConclusionResult(
          :final summary,
          :final outline,
        )) {
          if (summary?.isNotEmpty == true || outline?.isNotEmpty == true) {
            widget.showAiBottomSheet();
          } else {
            SmartDialog.showToast(
              tr('pages.video.introduction.ugc.view.showtoast_9da5a110'),
            );
          }
        }
      },
      child: Image.asset(
        semanticLabel: tr(
          'pages.video.introduction.ugc.view.semanticlabel_9d84b691',
        ),
        Assets.ai,
        height: 18,
        width: 18,
        cacheHeight: 18.cacheSize(context),
      ),
    ),
  );

  Widget _buildTags(List<VideoTagItem> tags) {
    return Padding(
      padding: const .only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: tags
            .map(
              (item) => SearchText(
                fontSize: 13,
                text: switch (item.tagType) {
                  'bgm' => item.tagName!.replaceFirst('发现', '♫ BGM：'),
                  'topic' => '#${item.tagName}',
                  _ => item.tagName!,
                },
                onTap: switch (item.tagType) {
                  'bgm' => (_) => nav.open(
                    RouteId.musicDetail,
                    parameters: {'musicId': item.musicId!},
                  ),
                  'topic' => (_) => nav.open(
                    RouteId.dynTopic,
                    parameters: {'id': item.tagId!.toString()},
                  ),
                  _ => nav.results,
                },
                onLongPress: Utils.copyText,
              ),
            )
            .toList(),
      ),
    );
  }
}
