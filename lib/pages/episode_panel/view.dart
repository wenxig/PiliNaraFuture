import 'package:collection/collection.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/features/video/presentation/episode_scrolls.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/episode_panel_type.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models/common/pgc_episode_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart'
    as pgc;
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/section.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/page.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/runtime/debounce.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class EpisodePanel extends CommonSlidePage {
  const EpisodePanel({
    super.key,
    super.enableSlide,
    this.onReverse,
    required this.type,
    this.episodeType,
    required this.isSidePanel,
    required this.introController,
  });

  final EpisodeType type;
  final PgcEpisodeType? episodeType;
  final bool isSidePanel;
  final VoidCallback? onReverse;
  final CommonIntroController introController;

  @override
  State<EpisodePanel> createState() => EpisodePanelState();
}

class EpisodePanelState extends State<EpisodePanel>
    with TickerProviderStateMixin, CommonSlideMixin {
  ColorScheme get colorScheme => theme.colorScheme;
  late final _type = widget.type;
  late final _isSidePanel = widget.isSidePanel;
  late final _introController = widget.introController;

  // ugc
  late final bool _isUgc;
  TabController? _tabController;
  bool get _hasSections => _tabController != null;
  late List<SectionItem> _sections;
  late VideoDetailData _videoDetail;
  PgcEpisodeType get _episodeType =>
      widget.episodeType ?? _pgcController.episodeType;
  List<ugc.BaseEpisodeItem> get _pgcEpisodes =>
      _isSidePanel || _episodeType == .episode
      ? _pgcItem.episodes!
      : _pgcItem.sections![_pgcController.sectionIndex].episodes!;
  late final _ugcController = _introController as UgcIntroController;

  // pgc
  late PgcInfoModel _pgcItem;
  late final _pgcController = _introController as PgcIntroController;

  // fav
  late final int _seasonId;
  Signal<bool?>? _favState;

  // reverse
  late final _rxTabIndex = Signal(_tabIndex());
  bool _reverse = false;
  final _reversedSections = <int>{};

  bool _isReversed(int tabIndex) {
    if (_hasSections) {
      return _reversedSections.contains(tabIndex);
    }
    return _reverse;
  }

  void _setReverse(int tabIndex, bool value) {
    if (_hasSections) {
      if (value) {
        _reversedSections.add(tabIndex);
      } else {
        _reversedSections.remove(tabIndex);
      }
      return;
    }
    _reverse = value;
  }

  late final _change = Debouncer<VoidCallback>((select) => select());

  void _tabListener() {
    final tab = _tabController!.index;
    _scrolls.select(tab);
    _rxTabIndex.value = tab;
  }

  late int _lastTabIndex;
  late int _lastItemIndex;
  late final int Function() _tabIndex;
  late final int Function() _itemIndex;
  late List<ugc.BaseEpisodeItem> _episodes;

  final _scrolls = EpisodeScrolls();
  int get _visibleSection => _tabController?.index ?? 0;
  ScrollController get activeScrollController =>
      _scrolls.controller(_visibleSection);

  void _setSections(int tab) {
    _sections = _videoDetail.ugcSeason?.sections ?? const [];
    final count = _sections.length;
    final selected = count > 0 ? tab.clamp(0, count - 1) : 0;
    _episodes = count > 0 ? _sections[selected].episodes ?? const [] : const [];
    if ((_tabController?.length ?? 0) == (count > 1 ? count : 0)) return;
    _scrolls.cancel();
    _tabController
      ?..removeListener(_tabListener)
      ..dispose();
    _reversedSections.removeWhere((index) => index >= count);
    _tabController = count > 1
        ? (AppTabController(vsync: this, length: count, initialIndex: selected)
            ..addListener(_tabListener))
        : null;
    _rxTabIndex.value = selected;
  }

  void _addUgcListener() {
    _ugcController.indexNotifier.addListener(_refresh);
  }

  void _removeUgcListener() {
    _ugcController.indexNotifier.removeListener(_refresh);
  }

  void _refresh([_]) {
    if (!mounted) return;

    final tabIndex = _tabIndex();
    final tabIndexChanged = _lastTabIndex != tabIndex;
    _lastTabIndex = tabIndex;

    final itemIndex = _itemIndex();
    final itemIndexChanged = _lastItemIndex != itemIndex;
    if (tabIndexChanged || itemIndexChanged) _change.cancel();
    _lastItemIndex = itemIndex;

    _syncEpisodes(tabIndex);

    setState(() {});

    if (tabIndexChanged || itemIndexChanged) {
      _jumpToCurrent();
    }
  }

  void _syncEpisodes(int tabIndex) {
    switch (_type) {
      case .part:
        _videoDetail = _ugcController.videoDetail.peek();
        _episodes = _videoDetail.pages ?? const [];
      case .season:
        _videoDetail = _ugcController.videoDetail.peek();
        _setSections(tabIndex);
      case .pgc:
        _pgcItem = _pgcController.pgcItem;
        _episodes = _pgcEpisodes;
    }
  }

  EffectCleanup? _pgcListener;

  void _addPgcListener() {
    _pgcListener = _pgcController.cid.listenChanges(_onCidChanged);
  }

  void _removePgcListener() {
    _pgcListener?.call();
    _pgcListener = null;
  }

  void _onCidChanged([_]) {
    WidgetsBinding.instance.addPostFrameCallback(_refresh);
  }

  late EdgeInsets padding;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  void initState() {
    super.initState();
    switch (_type) {
      case .part:
        _isUgc = true;
        _tabIndex = () => 0;
        _itemIndex = () => _ugcController.partIndex;
        _videoDetail = _ugcController.videoDetail.peek();
        _episodes = _videoDetail.pages ?? const [];
        _addUgcListener();

      case .season:
        _isUgc = true;
        _tabIndex = () => _ugcController.sectionIndex;
        _itemIndex = () => _ugcController.seasonIndex;
        _videoDetail = _ugcController.videoDetail.peek();
        _setSections(_tabIndex());
        _addUgcListener();

        if (activeAccounts.main.isLogin) {
          _seasonId = _videoDetail.seasonId!;
          final favState = _ugcController.seasonFavState[_seasonId];
          if (favState != null) {
            _favState = Signal<bool?>(favState);
          } else {
            _favState = Signal<bool?>(null);
            VideoHttp.videoRelation(bvid: _ugcController.bvid).then((result) {
              if (!mounted) return;
              if (result case Success(:final response)) {
                final seasonFav = response.seasonFav ?? false;
                _favState!.value = seasonFav;
                _ugcController.seasonFavState[_seasonId] = seasonFav;
              }
            });
          }
        }

      case .pgc:
        _isUgc = false;
        _tabIndex = () => _pgcController.seasonIndex;
        _itemIndex = _isSidePanel
            ? () => _pgcController.episodeIndex
            : () => _episodeType == .episode
                  ? _pgcController.episodeIndex
                  : _pgcController.pvIndex;
        _pgcItem = _pgcController.pgcItem;
        _episodes = _pgcEpisodes;
        _addPgcListener();
    }

    _lastTabIndex = _tabIndex();
    _lastItemIndex = _itemIndex();
    if (_lastItemIndex > 0) {
      _locate(index: _lastItemIndex, animate: false);
    }
  }

  void _jumpToTop() => _locate(top: true);

  void _jumpToBottom() => _locate(top: false);

  void _jumpToCurrent() {
    final item = _itemIndex();
    if (item < 0) return;
    final tabs = _tabController;
    if (tabs != null) {
      final tab = _tabIndex();
      if (tab < 0 || tab >= tabs.length) return;
      if (tab != tabs.index) tabs.animateTo(tab);
    }
    _locate(index: item);
  }

  void _locate({int? index, bool? top, bool animate = true}) {
    final tab = _visibleSection;
    _scrolls.reveal(
      tab,
      animate: animate,
      target: (position) {
        if (!mounted || tab != _visibleSection) return null;
        final reversed = _isReversed(tab);
        if (top != null) {
          return top != reversed
              ? position.minScrollExtent
              : position.maxScrollExtent;
        }
        final items = _hasSections
            ? _sections[tab].episodes ?? const []
            : _episodes;
        return EpisodeLayout.offset(
          items,
          index!,
          viewport: position.viewportDimension,
          reversed: reversed,
          safeBottom: padding.bottom,
        );
      },
    );
  }

  @override
  void dispose() {
    _change.dispose();
    _tabController
      ?..removeListener(_tabListener)
      ..dispose();
    _tabController = null;
    _removeListener();
    _scrolls.dispose();
    super.dispose();
  }

  void _removeListener() {
    if (_isUgc) {
      _removeUgcListener();
    } else {
      _removePgcListener();
    }
  }

  bool _popIfNeeded() {
    if (_isSidePanel) return false;
    _pop();
    return true;
  }

  void _pop() {
    if (finishRoute(context)) _removeListener();
  }

  @override
  Widget buildPage() {
    final child = Column(
      children: [
        _buildToolbar(),
        if (_hasSections)
          TabBar(
            dividerHeight: 1,
            isScrollable: true,
            controller: _tabController,
            padding: const .only(right: 60),
            tabs: _sections.map((e) => Tab(text: e.title)).toList(),
            dividerColor: colorScheme.outline.withValues(alpha: 0.1),
          ),
        Expanded(child: buildList()),
      ],
    );
    if (!_isSidePanel) {
      return ColoredBox(color: colorScheme.surface, child: child);
    }
    return child;
  }

  @override
  Widget buildList() {
    if (_hasSections) {
      return TabBarView(
        controller: _tabController,
        physics: tabBarScrollPhysics,
        horizontalDragGestureRecognizer: horizontalDragGestureRecognizer,
        children: _sections
            .mapIndexed(
              (i, e) => _buildBody(e.episodes ?? const [], tabIndex: i),
            )
            .toList(),
      );
    }
    return _buildBody(_episodes, tabIndex: _tabIndex());
  }

  Widget _buildBody(List<ugc.BaseEpisodeItem> episodes, {int tabIndex = 0}) {
    final isCurrTab = tabIndex == _tabIndex();

    Widget child;
    child = SliverVariedExtentList.builder(
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final episode = episodes[index];
        final isCurrItem = isCurrTab && index == _itemIndex();
        Widget episodeItem = _buildEpisodeItem(
          episode: episode,
          tabIndex: tabIndex,
          index: index,
          length: episodes.length,
          isCurrItem: isCurrItem,
        );
        if (episode is ugc.EpisodeItem && EpisodeLayout.hasParts(episode)) {
          return Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              episodeItem, // 110
              Padding(
                padding: const .symmetric(horizontal: 12, vertical: 5), // 10
                child: PagePanel(
                  // 45
                  onBack: _isSidePanel ? null : _pop,
                  parts: isCurrItem ? null : episode.pages,
                  cover: episode.arc?.pic,
                  bvid: episode.bvid ?? IdUtils.av2bv(episode.aid!),
                  ugcIntroController: _ugcController,
                ),
              ),
            ],
          );
        }
        return episodeItem;
      },
      itemExtentBuilder: (index, _) => EpisodeLayout.height(episodes[index]),
    );

    child = CustomScrollView(
      controller: _scrolls.controller(_hasSections ? tabIndex : 0),
      reverse: _isReversed(tabIndex),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            top: EpisodeLayout.top,
            bottom: padding.bottom + EpisodeLayout.bottom,
          ),
          sliver: child,
        ),
      ],
    );

    return _hasSections ? KeepAliveWrapper(child: child) : child;
  }

  late final _isVip = activeAccounts.isVideoVip;
  void _onChangeEpisode(
    int tabIndex,
    int index,
    ugc.BaseEpisodeItem episode,
    String title,
  ) {
    if (!_popIfNeeded()) {
      _lastTabIndex = tabIndex;
      _lastItemIndex = index;
    }

    if (episode.badge == "会员" && !_isVip) {
      SmartDialog.showToast(tr('pages.episode_panel.view.showtoast_68dad89d'));
      // return;
    }

    if (_isUgc) {
      _ugcController.onChangeEpisode(episode, manual: true);
    } else {
      _pgcController.onChangeEpisode(
        episode,
        episodeType: _isSidePanel ? .episode : _episodeType,
        manual: true,
      );
    }
  }

  Widget _buildEpisodeItem({
    required ugc.BaseEpisodeItem episode,
    required int tabIndex,
    required int index,
    required int length,
    required bool isCurrItem,
  }) {
    late String title;
    String? cover;
    String? bvid;
    num? duration;
    int? pubdate;
    int? view;
    int? danmaku;
    bool? isCharging;
    bool? cacheWidth;

    switch (episode) {
      case Part part:
        cover = part.firstFrame ?? _videoDetail.pic;
        title = part.part!;
        duration = part.duration;
        pubdate = part.ctime;
        cacheWidth = part.dimension?.cacheWidth;
        break;
      case ugc.EpisodeItem item:
        title = item.title!;
        bvid = item.bvid;
        if (item.arc case final arc?) {
          cover = arc.pic;
          duration = arc.duration;
          pubdate = arc.pubdate;
          if (arc.stat case final stat?) {
            view = stat.view;
            danmaku = stat.danmaku;
          }
          cacheWidth = arc.dimension?.cacheWidth;
        }
        if (item.attribute == 8) {
          isCharging = true;
        }
        break;
      case pgc.EpisodeItem item:
        bvid = item.bvid;
        title = item.showTitle ?? item.title!;
        cover = item.cover;
        if (item.from == 'pugv') {
          duration = item.duration;
          view = item.play;
        } else {
          duration = item.duration == null ? null : item.duration! ~/ 1000;
        }
        pubdate = item.pubTime;
        cacheWidth = item.dimension?.cacheWidth;
        break;
    }
    late final Color primary = colorScheme.primary;

    void onLongPress() {
      if (cover?.isNotEmpty == true) {
        imageSaveDialog(context, title: title, cover: cover, bvid: bvid);
      }
    }

    return Padding(
      padding: const .only(bottom: 2),
      child: SizedBox(
        height: 110,
        child: Material(
          type: .transparency,
          child: InkWell(
            onTap: () {
              if (isCurrItem) {
                _change.cancel();
                return;
              }
              _change.schedule(
                () => _onChangeEpisode(tabIndex, index, episode, title),
              );
            },
            onLongPress: onLongPress,
            onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
            child: Padding(
              padding: const .symmetric(
                horizontal: Style.safeSpace,
                vertical: 5,
              ),
              child: Row(
                spacing: 10,
                children: [
                  if (cover?.isNotEmpty == true)
                    Stack(
                      clipBehavior: .none,
                      children: [
                        NetworkImgLayer(
                          src: cover,
                          width: 160,
                          height: 100,
                          cacheWidth: cacheWidth,
                        ),
                        if (duration != null && duration > 0)
                          PBadge(
                            text: DurationUtils.formatDuration(duration),
                            right: 6.0,
                            bottom: 6.0,
                            type: .gray,
                          ),
                        if (_type == .part)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              padding: const .symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: const .only(
                                  bottomLeft: .circular(4),
                                  topRight: Style.imgRadius,
                                ),
                              ),
                              child: Text(
                                (index + 1).toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          )
                        else if (isCharging == true)
                          PBadge(
                            text: tr('pages.episode_panel.view.text_4997cd92'),
                            top: 6,
                            right: 6,
                            type: .error,
                          )
                        else if (episode.badge != null)
                          PBadge(
                            text: episode.badge,
                            top: 6,
                            right: 6,
                            type: episode.badgeType,
                          ),
                      ],
                    )
                  else if (isCurrItem)
                    Image.asset(
                      Assets.livingStatic,
                      color: primary,
                      height: 12,
                      cacheHeight: 12.cacheSize(context),
                    ),
                  Expanded(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            textAlign: .start,
                            style: TextStyle(
                              height: 1.42,
                              letterSpacing: 0.3,
                              fontWeight: isCurrItem ? .bold : null,
                              color: isCurrItem ? primary : null,
                            ),
                            maxLines: 2,
                            overflow: .ellipsis,
                          ),
                        ),
                        if (pubdate != null)
                          Text(
                            DateFormatUtils.format(pubdate),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1,
                              color: colorScheme.outline,
                              overflow: .clip,
                            ),
                          ),
                        if (view != null) ...[
                          const SizedBox(height: 2),
                          Row(
                            spacing: 8,
                            children: [
                              StatWidget(value: view, type: .play),
                              if (danmaku != null)
                                StatWidget(value: danmaku, type: .danmaku),
                            ],
                          ),
                        ],
                      ],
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

  Future<void> _onFavSeason(bool isFav) async {
    final res = await FavHttp.seasonFav(isFav: isFav, seasonId: _seasonId);
    if (res.isSuccess) {
      _favState?.value = !isFav;
      _ugcController.seasonFavState[_seasonId] = !isFav;
      SmartDialog.showToast(
        tr('pages.episode_panel.view.showtoast_d338803c', [
          isFav ? tr('pages.episode_panel.view.argument_2cd0f3be') : '',
        ]),
      );
    } else {
      res.toast();
    }
  }

  Widget _buildFavBtn(bool? isFav) {
    if (isFav == null) return const SizedBox.shrink();
    return iconButton(
      iconSize: 22,
      tooltip: isFav
          ? tr('pages.episode_panel.view.tooltip_6af7023b')
          : tr('pages.episode_panel.view.tooltip_cf8efc45'),
      icon: isFav
          ? const Icon(Icons.notifications_off_outlined)
          : const Icon(Icons.notifications_active_outlined),
      onPressed: () => _onFavSeason(isFav),
    );
  }

  Widget get _buildDataReverseBtn => SignalBuilder(
    builder: (_) {
      final tabIndex = _rxTabIndex.value;
      if (tabIndex != _tabIndex() ||
          (_type == .season && tabIndex >= _sections.length)) {
        return const SizedBox.shrink();
      }
      final order = switch (_type) {
        .part => _videoDetail.listOrder,
        .season => _sections[tabIndex].listOrder,
        .pgc => throw UnimplementedError(),
      };
      return iconButton(
        iconSize: 22,
        tooltip: order.label,
        icon: switch (order) {
          ListOrder.desc => const Icon(MdiIcons.sortDescending),
          ListOrder.shuffle => const Icon(Icons.shuffle),
          _ => const Icon(MdiIcons.sortAscending),
        },
        onPressed: () => {_popIfNeeded(), widget.onReverse!()},
      );
    },
  );

  Widget get _buildUiReverseBtn => SignalBuilder(
    builder: (_) {
      final tabIndex = _rxTabIndex.value;
      final reversed = _isReversed(tabIndex);
      return iconButton(
        iconSize: 22,
        tooltip: reversed
            ? tr('pages.episode_panel.view.tooltip_9249ca6c')
            : tr('pages.episode_panel.view.tooltip_7fd0cf65'),
        icon: reversed
            ? const Icon(MdiIcons.sortNumericDescending)
            : const Icon(MdiIcons.sortNumericAscending),
        onPressed: () => setState(() => _setReverse(tabIndex, !reversed)),
      );
    },
  );

  Widget _buildToolbar() => Container(
    height: 45,
    padding: .symmetric(horizontal: !_isSidePanel ? 14 : 6),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
      ),
    ),
    child: Row(
      children: [
        if (!_isSidePanel)
          Text(_type.title, style: const TextStyle(fontSize: 16)),
        if (_favState != null)
          SignalBuilder(builder: (_) => _buildFavBtn(_favState!.value)),
        iconButton(
          iconSize: 22,
          tooltip: tr('pages.episode_panel.view.tooltip_f483f0b9'),
          icon: const Icon(Icons.vertical_align_top),
          onPressed: _jumpToTop,
        ),
        iconButton(
          iconSize: 22,
          tooltip: tr('pages.episode_panel.view.tooltip_97a5e0f2'),
          icon: const Icon(Icons.vertical_align_bottom),
          onPressed: _jumpToBottom,
        ),
        iconButton(
          iconSize: 22,
          tooltip: tr('pages.episode_panel.view.tooltip_7209b59f'),
          icon: const Icon(Icons.my_location),
          onPressed: _jumpToCurrent,
        ),
        if (_isUgc) _buildDataReverseBtn,
        const Spacer(),
        _buildUiReverseBtn,
        if (!_isSidePanel)
          iconButton(
            iconSize: 22,
            tooltip: tr('pages.episode_panel.view.tooltip_3fd47edc'),
            icon: const Icon(Icons.close),
            onPressed: () => finishRoute(context),
          ),
      ],
    ),
  );
}
