import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/features/video/presentation/episode_scrolls.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/section.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    hide EpisodeItem;
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

const double _itemExtent = 140;

class SectionPanel extends StatefulWidget {
  const SectionPanel({
    super.key,
    required this.pgcController,
    required this.showEpisodes,
    required this.onChangeEpisode,
  });

  final ShowEpisodes showEpisodes;
  final PgcIntroController pgcController;
  final OnChangePgcEpisode onChangeEpisode;

  @override
  State<SectionPanel> createState() => _SectionPanelState();
}

class _SectionPanelState extends State<SectionPanel> {
  int? _seasonId;
  int get _index => _pgcController.pvIndex;
  bool get _isSection => _pgcController.episodeType == .section;
  late List<Section> _sections;
  late List<EpisodeItem> _episodes;

  late final _pgcController = widget.pgcController;
  late final _videoDetailCtr = _pgcController.videoDetailCtr;
  int get _sectionIndex => _pgcController.sectionIndex;
  late final EffectCleanup _listener;
  late final ScrollController _scrollController;
  late final ListController _sectionListController;
  late final ScrollController _sectionScrollController;

  late final bool _isVip;
  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = .of(context);
  }

  @override
  void didUpdateWidget(SectionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _initIfNeeded();
  }

  @override
  void dispose() {
    _listener();
    _scrollController.dispose();
    _sectionListController.dispose();
    _sectionScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _initIfNeeded();
    _isVip = activeAccounts.isVideoVip;

    _scrollController = ScrollController(keepScrollOffset: false);
    _listener = _videoDetailCtr.cid.listenChanges(_onCidChanged);
    _sectionScrollController = ScrollController(keepScrollOffset: false);
    _sectionListController = ListController();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _sectionListController.jumpToItem(
        alignment: 0.25,
        index: _sectionIndex,
        scrollController: _sectionScrollController,
      ),
    );
    if (_index > 0) {
      WidgetsBinding.instance.addPostFrameCallback(_jumpToCurrent);
    }
  }

  void _jumpToCurrent([_, bool anim = false]) {
    final position = _scrollController.position;
    final scrollOffset = calcPageItemOffset(
      index: _index,
      separator: 10,
      extent: _itemExtent,
      itemCount: _episodes.length,
      viewportDimension: position.viewportDimension,
    );
    scrollToEpisode(position, scrollOffset, animate: anim);
  }

  (bool seasonChanged, bool dispose) _initIfNeeded() {
    if (_seasonId == _pgcController.seasonId) return const (false, false);
    final item = _pgcController.pgcItem;
    if (!item.hasSections) return const (true, true);
    _seasonId = _pgcController.seasonId;
    _sections = item.sections!;
    _episodes = _sections[_sectionIndex].episodes!;
    return const (true, false);
  }

  void _onCidChanged(int cid) {
    final (bool seasonChanged, bool dispose) = _initIfNeeded();
    if (dispose || !mounted) return;
    setState(() {});
    if (seasonChanged) {
      _jumpToCurrent();
    } else if (_isSection) {
      _jumpToCurrent(null, true);
    }
  }

  void _updateSection(int sectionIndex) {
    if (_sectionIndex == sectionIndex) return;
    _pgcController.sectionIndex = sectionIndex;
    _episodes = _sections[sectionIndex].episodes!;
    setState(() {});
    final episode = _episodes.getOrNull(_index);
    if (episode?.cid == _pgcController.cid.peek()) {
      _jumpToCurrent();
    } else {
      _scrollController.jumpToTop();
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _sectionListController.jumpToItem(
        alignment: .25,
        index: _sectionIndex,
        scrollController: _sectionScrollController,
      );
      return;
    }
    _sectionListController.animateToItem(
      alignment: 0.25,
      index: () => _sectionIndex,
      scrollController: _sectionScrollController,
      duration: (distance) => episodeScrollDuration(
        distance,
        _sectionScrollController.position.viewportDimension,
      ),
      curve: (_) => AppMotion.move,
    );
  }

  Widget _buildSection(int index) {
    final section = _sections[index];
    return Padding(
      padding: const .only(right: 30),
      child: PressTarget(
        behavior: .translucent,
        onTap: () => _updateSection(index),
        child: Padding(
          padding: const .symmetric(vertical: 8),
          child: Text(
            section.title ?? (index + 1).toString(),
            style: TextStyle(
              height: 1,
              fontSize: 14,
              color: index == _sectionIndex
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.outline,
            ),
            strutStyle: const .new(leading: 0, height: 1, fontSize: 14),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 6),
        SizedBox(
          height: 30,
          child: CustomScrollView(
            scrollDirection: .horizontal,
            controller: _sectionScrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const .only(right: 50),
                sliver: SuperSliverList.builder(
                  itemCount: _sections.length,
                  listController: _sectionListController,
                  itemBuilder: (context, index) => _buildSection(index),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 125,
          child: ListView.separated(
            padding: .zero,
            scrollDirection: .horizontal,
            controller: _scrollController,
            itemCount: _episodes.length,
            physics: const AlwaysScrollableScrollPhysics(),
            itemBuilder: (context, index) =>
                SizedBox(width: _itemExtent, child: _buildItem(context, index)),
            separatorBuilder: (context, index) => const SizedBox(width: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildItem(BuildContext context, int index) {
    final item = _episodes[index];
    final flight = VideoCardFlight(context, item.cover);
    final color = item.cid == _pgcController.cid.peek()
        ? colorScheme.primary
        : colorScheme.onSurface;
    return PressTarget(
      behavior: .translucent,
      onTap: flight.tap(() {
        if (item.cid == null || item.cid == 0) {
          nav.links.video(item.aid, item.bvid);
          return;
        }
        if (item.badge == '会员' && !_isVip) {
          SmartDialog.showToast(
            tr(
              'pages.video.introduction.pgc.widgets.section.showtoast_68dad89d',
            ),
          );
        }
        widget.onChangeEpisode(item, episodeType: .section, manual: true);
      }),
      child: Column(
        spacing: 4,
        crossAxisAlignment: .stretch,
        children: [
          Stack(
            clipBehavior: .none,
            children: [
              flight.cover(
                NetworkImgLayer(
                  src: item.cover,
                  height: 82,
                  width: _itemExtent,
                  borderRadius: Style.borderRadius6,
                ),
              ),
              if (item.duration != null)
                PBadge(
                  text: DurationUtils.formatDuration(item.duration! ~/ 1000),
                  right: 4,
                  bottom: 4,
                  type: .gray,
                  size: .small,
                  padding: const .symmetric(horizontal: 2, vertical: 1),
                ),
              if (item.badge?.isNotEmpty ?? false)
                PBadge(
                  text: item.badge,
                  top: 4,
                  right: 4,
                  size: .small,
                  type: item.badgeType,
                  padding: const .symmetric(horizontal: 2, vertical: 1),
                ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: item.title,
              children: item.longTitle?.isNotEmpty == true
                  ? [TextSpan(text: ' ${item.longTitle}')]
                  : null,
            ),
            maxLines: 2,
            overflow: .ellipsis,
            style: TextStyle(fontSize: 12.5, color: color, height: 1.3),
          ),
        ],
      ),
    );
  }
}
