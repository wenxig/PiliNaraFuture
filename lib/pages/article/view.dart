import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:html/parser.dart' as parser;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/common/widgets/sliver/sliver_reverse.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_to_box_adapter.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/dynamics/article_content_model.dart'
    show Pic;
import 'package:pilinarafuture/models/dynamics/result.dart'
    show DynamicStat, Tribee;
import 'package:pilinarafuture/pages/article/controller.dart';
import 'package:pilinarafuture/pages/article/listen/settings_view.dart';
import 'package:pilinarafuture/pages/article/listen/speech_text.dart';
import 'package:pilinarafuture/pages/article/listen/view.dart';
import 'package:pilinarafuture/pages/article/widgets/article_ops.dart';
import 'package:pilinarafuture/pages/article/widgets/html_render.dart';
import 'package:pilinarafuture/pages/article/widgets/opus_content.dart';
import 'package:pilinarafuture/pages/article/widgets/reading_settings.dart';
import 'package:pilinarafuture/pages/article/widgets/sliver_to_box_adapter.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_page.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class ArticlePage extends StatefulWidget {
  const ArticlePage({super.key, required this.params, required this.startAt});
  final ReplyStart startAt;
  final Map<String, String> params;

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends CommonDynPageState<ArticlePage>
    with DynReplyLocateStateMixin, ModelOwner {
  @override
  late final ArticleController controller;
  @override
  bool get isArticle => true;

  @override
  ReplyShare shareReply() =>
      ReplyShare(enterUri: 'bilibili://following/detail/${controller.id}');

  StreamSubscription<dynamic>? _readingSettingsSubscription;
  ArticleReadingSettings readingSettings = ArticleReadingSettings.load();

  Future<void> _loadReadingFont() async {
    final family = readingSettings.fontFamily;
    if (family == null) return;
    await FontUtils.loadFontIfNecessary(family);
    if (mounted) setState(() {});
  }

  Future<void> _showReadingSettings() async {
    setState(() => readingSettings = ArticleReadingSettings.load());
    await showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.colorScheme.surface,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      builder: (_) => ArticleReadingSettingsPanel(
        settings: readingSettings,
        onSpeechSettings: _showSpeechSettings,
        onChanged: (value) {
          setState(() => readingSettings = value);
          value.save().catchError((Object error) {
            SmartDialog.showToast(tr('pages.article.view.showtoast_13c45d19'));
          });
        },
      ),
    );
  }

  UniqueKey? _centerKey;

  Future<void> _showSpeechSettings() async {
    await showArticleSpeechSettings(context);
  }

  bool get reverse => _centerKey != null;

  @override
  void initState() {
    final params = widget.params;
    controller = own(ArticleController(params, startAt: widget.startAt));
    if (params.containsKey('viewComment') || controller.rootRpId != null) {
      _centerKey = UniqueKey();
    }
    super.initState();
    _loadReadingFont();
    _readingSettingsSubscription = prefs
        .watchStored(K.articleReadingSettings)
        .listen((_) {
          if (!mounted) return;
          setState(() => readingSettings = ArticleReadingSettings.load());
          _loadReadingFont();
        });
  }

  @override
  void dispose() {
    _readingSettingsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final readerTheme = readingSettings.readerTheme(baseTheme);
    theme = readerTheme;
    final page = Theme(
      data: readerTheme,
      child: Builder(
        builder: (_) => fabAnimWrapper(
          child: SimpleScaffold(
            backgroundColor: readingSettings.backgroundFor(
              baseTheme.brightness,
            ),
            appBar: _buildAppBar(),
            body: Padding(
              padding: .only(left: padding.left, right: padding.right),
              child: _buildPage(),
            ),
            fab: SlideTransition(position: fabAnimation, child: _buildBottom()),
          ),
        ),
      ),
    );
    final overlay =
        readerTheme.appBarTheme.systemOverlayStyle ??
        (baseTheme.brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarDividerColor: Colors.transparent,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarContrastEnforced: false,
            );
    return AnnotatedRegion<SystemUiOverlayStyle>(value: overlay, child: page);
  }

  Widget _buildPage() {
    double padding = max(maxWidth / 2 - Grid.smallCardWidth, 0);
    if (isPortrait) {
      return Padding(
        padding: .symmetric(horizontal: padding),
        child: SelectionArea(
          child: CustomScrollView(
            primary: true,
            key: _centerKey,
            center: _centerKey,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _buildContent(
                max(
                  1,
                  maxWidth -
                      this.padding.horizontal -
                      2 * padding -
                      2 * readingSettings.pageMargin,
                ),
              ),
              SelectionContainer.disabled(
                child: SliverToBoxAdapter(
                  child: Divider(
                    thickness: 8,
                    color: theme.dividerColor.withValues(alpha: 0.05),
                  ),
                ),
              ),
              SelectionContainer.disabled(
                key: _centerKey,
                child: buildReplyHeader(),
              ),
              SelectionContainer.disabled(
                child: LoadView.sliver(
                  source: controller.loadingState,
                  builder: (_, state) => replyList(state),
                ),
              ),
            ],
          ),
        ),
      );
    }

    _centerKey = null;
    padding = padding / 4;
    final flex = controller.ratio[0].toInt();
    final flex1 = controller.ratio[1].toInt();
    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          flex: flex,
          child: SelectionArea(
            child: CustomScrollView(
              primary: true,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: .only(
                    left: padding,
                    bottom: this.padding.bottom + 100,
                  ),
                  sliver: _buildContent(
                    max(
                      1,
                      (maxWidth - this.padding.horizontal) *
                              flex /
                              (flex + flex1) -
                          padding -
                          8 -
                          2 * readingSettings.pageMargin,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        VerticalDivider(
          thickness: 8,
          color: theme.dividerColor.withValues(alpha: 0.05),
        ),
        Expanded(
          flex: flex1,
          child: Padding(
            padding: .only(right: padding),
            child: MiniScaffold(
              body: refreshIndicator(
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

  Widget _buildContent(double maxWidth) => SliverPadding(
    padding: EdgeInsets.symmetric(
      horizontal: readingSettings.pageMargin,
      vertical: 8,
    ),
    sliver: SignalBuilder(
      builder: (_) {
        if (controller.isLoaded.value) {
          final Widget content;
          late final modules = controller.opusData?.modules;
          if (controller.opus != null) {
            // if (kDebugMode) debugPrint('json page');
            content = OpusContent(
              opus: controller.opus!,
              images: controller.images,
              maxWidth: maxWidth,
              opusId: controller.id,
              reverse: reverse,
              readingSettings: readingSettings,
            );
          } else if (modules?.moduleBlocked case final moduleBlocked?) {
            // if (kDebugMode) debugPrint('moduleBlocked');
            content = SliverToBoxAdapter(
              child: moduleBlockedItem(
                context,
                theme.colorScheme,
                moduleBlocked,
              ),
            );
          } else if (controller.articleData?.content != null) {
            if (controller.articleData?.type == 3) {
              // json
              content = ArticleOpus(
                reverse: reverse,
                ops: controller.articleData?.ops,
                readingSettings: readingSettings,
                maxWidth: maxWidth,
              );
            } else {
              // if (kDebugMode) debugPrint('html page');
              final res = parser.parse(controller.articleData!.content!);
              if (res.body!.children.isEmpty) {
                content = SliverToBoxAdapter(
                  child: htmlRender(
                    context: context,
                    html: controller.articleData!.content!,
                    maxWidth: maxWidth,
                    readingSettings: readingSettings,
                    readingBackground: readingSettings.backgroundFor(
                      Theme.of(context).brightness,
                    ),
                  ),
                );
              } else {
                content = SliverListReverse.separated(
                  reverse: reverse,
                  itemCount: res.body!.children.length,
                  itemBuilder: (context, index) {
                    return htmlRender(
                      context: context,
                      element: res.body!.children[index],
                      maxWidth: maxWidth,
                      readingSettings: readingSettings,
                      readingBackground: readingSettings.backgroundFor(
                        Theme.of(this.context).brightness,
                      ),
                    );
                  },
                  separatorBuilder: (_, _) =>
                      SizedBox(height: readingSettings.paragraphSpacing),
                );
              }
            }
          } else {
            content = SliverToBoxAdapter(
              child: Text(tr('pages.article.view.text_fb329000')),
            );
          }

          final isOpus = controller.type != 'read';
          final headerPics = modules?.moduleTop?.display?.album?.pics;
          final cover = controller.summary.cover;

          return SliverMainAxisGroup(
            slivers: [
              if (headerPics != null && headerPics.isNotEmpty)
                SliverToBoxAdapter(child: _buildImageGallery(headerPics))
              else if (cover != null && cover.isNotEmpty)
                SliverToBoxAdapter(
                  child: _buildImageGallery([
                    Pic.fromJson({'url': cover}),
                  ]),
                ),
              if (controller.summary.title != null)
                SliverToBoxWithVisibilityAdapter(
                  onVisibilityChanged: controller.showTitle.set,
                  child: Text(
                    controller.summary.title!,
                    style: TextStyle(
                      fontSize: readingSettings.fontSize * 17 / 16,
                      height: readingSettings.lineHeight,
                      fontFamily: readingSettings.fontFamily,
                      fontWeight: .bold,
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: _buildAuthor()),
              if (isOpus) ...?modules?.moduleTribee?.items?.map(_buildTribee),
              if (isOpus && modules?.moduleCollection != null)
                SliverToBoxAdapter(
                  child: SelectionContainer.disabled(
                    child: opusCollection(
                      theme.colorScheme,
                      modules!.moduleCollection!,
                    ),
                  ),
                ),
              DefaultTextStyle.merge(
                style: readingSettings.textStyle,
                child: content,
              ),
            ],
          );
        }

        return const SliverToBoxAdapter();
      },
    ),
  );

  Widget _buildTribee(Tribee tribee) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const .only(bottom: 8),
        child: Material(
          borderRadius: Style.borderRadius6,
          color: colorScheme.onInverseSurface,
          child: InkWell(
            borderRadius: Style.borderRadius6,
            onTap: tribee.jumpUrl == null
                ? null
                : () => nav.links.routeUrl(tribee.jumpUrl!),
            child: Padding(
              padding: const .symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  NetworkImgLayer(
                    src: tribee.faceUrl,
                    width: 30,
                    height: 30,
                    borderRadius: Style.borderRadius6,
                  ),
                  const SizedBox(width: 10),
                  Text('${tribee.name}${tribee.suffix ?? ''}'),
                  SizedBox(
                    height: 20,
                    child: VerticalDivider(
                      width: 20,
                      color: colorScheme.outline.withValues(alpha: .4),
                    ),
                  ),
                  Text(
                    '${tribee.dynCountText ?? ''} · ${tribee.latestTimeText ?? ''}',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    title: SignalBuilder(
      builder: (_) {
        if (controller.isLoaded.value && controller.showTitle.value) {
          return Text(controller.summary.title!);
        }
        return const SizedBox.shrink();
      },
    ),
    actions: [
      IconButton(
        tooltip: tr('pages.article.view.tooltip_50e6c34a'),
        icon: const Icon(Icons.headphones_outlined),
        onPressed: () {
          if (!controller.isLoaded.value) return;
          final chunks = articleSpeechChunks(
            title: controller.summary.title,
            opus: controller.opus,
            ops: controller.articleData?.ops,
            content: controller.articleData?.content,
          );
          if (chunks.isEmpty) {
            SmartDialog.showToast(tr('pages.article.view.showtoast_7ce2af29'));
            return;
          }
          openPage<void>(
            context,
            (_) => ArticleListeningPage(
              chunks: chunks,
              collectionId: controller.opusData?.modules.moduleCollection?.id,
              articleId: controller.commentId,
              opusId: controller.type == 'opus' ? controller.id : null,
              title:
                  controller.summary.title ??
                  tr('pages.article.view.title_672b8fbd'),
              cover: controller.summary.cover,
              author: controller.summary.author?.name,
            ),
          );
        },
      ),
      IconButton(
        tooltip: tr('pages.article.view.tooltip_863c2a16'),
        onPressed: _showReadingSettings,
        icon: const Icon(Icons.text_fields),
      ),
      const SizedBox(width: 4),
      if (!isPortrait) ratioWidget(maxWidth),
      IconButton(
        tooltip: tr('pages.article.view.tooltip_b2315878'),
        onPressed: () => nav.links.web(controller.url),
        icon: const Icon(Icons.open_in_browser_outlined, size: 19),
      ),
      StaticPopupMenuButton(
        icon: const Icon(Icons.more_vert, size: 19),
        itemBuilder: (BuildContext context) => <PopupMenuEntry>[
          if (controller.commentType == 12)
            PopupMenuItem(
              onTap: () => controller.actionCoin(context),
              child: SignalBuilder(
                builder: (_) {
                  final color = controller.hasCoin
                      ? theme.colorScheme.primary
                      : null;
                  return Row(
                    spacing: 10,
                    mainAxisSize: .min,
                    children: [
                      Icon(FontAwesomeIcons.b, size: 19, color: color),
                      Text(
                        tr('pages.article.view.text_9e7e005e'),
                        style: TextStyle(color: color),
                      ),
                    ],
                  );
                },
              ),
            ),
          PopupMenuItem(
            onTap: () => ShareUtils.shareText(controller.url),
            child: Row(
              spacing: 10,
              mainAxisSize: .min,
              children: [
                const Icon(Icons.share_outlined, size: 19),
                Text(tr('pages.article.view.text_7e564575')),
              ],
            ),
          ),
          PopupMenuItem(
            onTap: () => Utils.copyText(controller.url),
            child: Row(
              spacing: 10,
              mainAxisSize: .min,
              children: [
                const Icon(Icons.copy_rounded, size: 19),
                Text(tr('pages.article.view.text_8e86f9b1')),
              ],
            ),
          ),
          if (controller.commentType == 12 &&
              controller.stats.value != null &&
              controller.opusData?.modules.moduleBlocked == null)
            PopupMenuItem(
              onTap: () async {
                final summary = controller.summary;
                try {
                  if (summary.cover == null) {
                    if (!await controller.getArticleInfo(true)) {
                      return;
                    }
                  }
                  if (mounted) {
                    showPrivateShare(
                      this.context,
                      content: {
                        "id": controller.commentId,
                        "title": "- 哔哩哔哩专栏",
                        "headline": summary.title!, // throw
                        "source": 6,
                        "thumb": summary.cover!,
                        "author": summary.author!.name,
                        "author_id": summary.author!.mid.toString(),
                      },
                    );
                  }
                } catch (e) {
                  SmartDialog.showToast(e.toString());
                }
              },
              child: Row(
                spacing: 10,
                mainAxisSize: .min,
                children: [
                  const Icon(Icons.forward_to_inbox, size: 19),
                  Text(tr('pages.article.view.text_49a4223a')),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(width: 6),
    ],
  );

  Widget _buildBottom() {
    if (!controller.showDynActionBar) {
      return fabButton;
    }

    late final primary = theme.colorScheme.primary;
    late final outline = theme.colorScheme.outline;
    late final btnStyle = TextButton.styleFrom(
      tapTargetSize: .padded,
      padding: const .symmetric(horizontal: 15),
      foregroundColor: outline,
    );

    return Padding(
      padding: .only(left: padding.left, right: padding.right),
      child: SignalBuilder(
        builder: (_) {
          final stats = controller.stats.value;

          final fab = Padding(
            padding: .only(
              right: kFloatingActionButtonMargin,
              bottom:
                  kFloatingActionButtonMargin +
                  (stats != null ? 0 : padding.bottom),
            ),
            child: replyButton,
          );

          if (stats == null) {
            return Align(alignment: .bottomRight, child: fab);
          }

          Widget textIconButton({
            required IconData icon,
            required String text,
            required DynamicStat? stat,
            required VoidCallback onPressed,
            IconData? activatedIcon,
          }) {
            final bool status;
            final String count;
            if (stat != null) {
              status = stat.status ?? false;
              count = stat.count != null
                  ? NumUtils.numFormat(stat.count)
                  : text;
            } else {
              status = false;
              count = text;
            }
            final color = status ? primary : outline;
            return TextButton.icon(
              style: btnStyle,
              onPressed: onPressed,
              label: Text(count, style: TextStyle(color: color)),
              icon: Icon(status ? activatedIcon : icon, size: 16, color: color),
            );
          }

          return Column(
            mainAxisSize: .min,
            crossAxisAlignment: .end,
            children: [
              fab,
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                padding: .only(bottom: padding.bottom),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (btnContext) {
                          final forward = stats.forward;
                          return textIconButton(
                            text: tr('pages.article.view.text_02107ba3'),
                            icon: FontAwesomeIcons.shareFromSquare,
                            stat: forward,
                            onPressed: () {
                              if (controller.opusData == null &&
                                  controller.articleData?.dynIdStr == null) {
                                SmartDialog.showToast(
                                  tr('pages.article.view.showtoast_baeb3388', [
                                    controller.id,
                                  ]),
                                );
                                return;
                              }
                              final summary = controller.summary;
                              showAppSheet(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                enableDrag: false,
                                builder: (context) => RepostPanel(
                                  item: controller.opusData,
                                  dynIdStr: controller.articleData?.dynIdStr,
                                  pic: summary.cover,
                                  title: summary.title,
                                  uname: summary.author?.name,
                                  replyInfo: (
                                    oid: controller.oid,
                                    replyType: controller.replyType,
                                  ),
                                  mentionItem: summary.author?.mentionItem,
                                  onSuccess: () {
                                    if (forward != null) {
                                      int count = forward.count ?? 0;
                                      forward.count = count + 1;
                                      if (btnContext.mounted) {
                                        (btnContext as Element?)
                                            ?.markNeedsBuild();
                                      }
                                    }
                                  },
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    // Expanded(
                    //   child: textIconButton(
                    //     text: '分享',
                    //     icon: CustomIcons.share_node,
                    //     stat: null,
                    //     onPressed: () => ShareUtils.shareText(controller.url),
                    //   ),
                    // ),
                    Expanded(
                      child: textIconButton(
                        icon: FontAwesomeIcons.star,
                        activatedIcon: FontAwesomeIcons.solidStar,
                        text: tr('pages.article.view.text_60a53514'),
                        stat: stats.favorite,
                        onPressed: controller.onFav,
                      ),
                    ),
                    Expanded(
                      child: textIconButton(
                        icon: FontAwesomeIcons.comment,
                        text: tr('pages.article.view.text_6849b825'),
                        stat: stats.comment,
                        onPressed: _jumpToComment,
                      ),
                    ),
                    Expanded(
                      child: textIconButton(
                        icon: FontAwesomeIcons.thumbsUp,
                        activatedIcon: FontAwesomeIcons.solidThumbsUp,
                        text: tr('pages.article.view.text_aced5d7f'),
                        stat: stats.like,
                        onPressed: controller.onLike,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget? _buildImageGallery(List<Pic> pics) {
    final length = pics.length;
    final first = pics.first;
    double height;
    if (first.height != null && first.width != null) {
      final ratio = first.height! / first.width!;
      height = min(maxWidth * ratio, maxHeight * 0.55);
    } else {
      height = maxHeight * 0.55;
    }
    return Stack(
      clipBehavior: .none,
      children: [
        Container(
          height: height,
          width: maxWidth,
          margin: const .only(bottom: 10),
          child: PageView.builder(
            physics: tabBarScrollPhysics,
            horizontalDragGestureRecognizer:
                CustomHorizontalDragGestureRecognizer.new,
            onPageChanged: controller.topIndex.set,
            itemCount: length,
            itemBuilder: (context, index) {
              final pic = pics[index];
              int? memCacheWidth, memCacheHeight;
              if (pic.isLongPic ?? false) {
                memCacheWidth = maxWidth.cacheSize(context);
              } else if (pic.width != null && pic.height != null) {
                if (pic.width! > pic.height!) {
                  memCacheWidth = maxWidth.cacheSize(context);
                } else {
                  memCacheHeight = height.cacheSize(context);
                }
              }
              return PressTarget(
                behavior: .opaque,
                onTap: () => showGallery(
                  quality: 60,
                  imgList: pics.map((e) => SourceModel(url: e.url!)).toList(),
                  initialPage: index,
                ),
                child: Hero(
                  tag: pic.url!,
                  child: Stack(
                    clipBehavior: .none,
                    alignment: Alignment.center,
                    children: [
                      CachedNetworkImage(
                        height: height,
                        width: maxWidth,
                        gaplessPlayback: true,
                        memCacheWidth: memCacheWidth,
                        memCacheHeight: memCacheHeight,
                        fit: pic.isLongPic == true ? BoxFit.cover : null,
                        imageUrl: thumbnailUrl(pic.url, 60),
                        fadeInDuration: const Duration(milliseconds: 120),
                        fadeOutDuration: const Duration(milliseconds: 120),
                        placeholder: (_, _) => const SizedBox.shrink(),
                      ),
                      if (pic.isLongPic == true)
                        PBadge(
                          right: 12,
                          bottom: 12,
                          text: tr('pages.article.view.text_d8ba70e2'),
                          type: .primary,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SignalBuilder(
          builder: (_) => PBadge(
            top: 12,
            right: 12,
            type: .gray,
            text: '${controller.topIndex.value + 1}/$length',
          ),
        ),
      ],
    );
  }

  Widget? _buildAuthor() {
    final pubTime =
        controller.opusData?.modules.moduleAuthor?.pubTs ??
        controller.articleData?.publishTime;
    return Padding(
      padding: const .symmetric(vertical: 10),
      child: PressTarget(
        onTap: () => nav.space(controller.summary.author?.mid),
        child: SelectionContainer.disabled(
          child: Row(
            spacing: 10,
            children: [
              PendantAvatar(
                controller.summary.author?.face,
                size: 40,
                mid: controller.summary.author?.mid,
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      controller.summary.author?.name ?? '',
                      style: TextStyle(
                        fontSize: theme.textTheme.titleSmall!.fontSize,
                      ),
                    ),
                    if (pubTime != null)
                      Text(
                        DateFormatUtils.format(pubTime),
                        style: TextStyle(
                          color: theme.colorScheme.outline,
                          fontSize: theme.textTheme.labelSmall!.fontSize,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _jumpToComment() {
    if (!isPortrait) return;
    if (_centerKey == null) {
      _centerKey = UniqueKey();
      setState(() {});
    } else {
      PrimaryScrollController.of(context).jumpToTop();
    }
  }

  @override
  Widget httpError({String? errMsg, VoidCallback? onReload}) {
    return ArticleSliverToBoxAdapter(
      child: HttpError(
        isSliver: false,
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    );
  }
}
