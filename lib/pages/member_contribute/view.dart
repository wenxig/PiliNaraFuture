import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/hit_test.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/features/people/presentation/space_navigation.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/pages/member_article/view.dart';
import 'package:pilinarafuture/pages/member_audio/view.dart';
import 'package:pilinarafuture/pages/member_comic/view.dart';
import 'package:pilinarafuture/pages/member_opus/view.dart';
import 'package:pilinarafuture/pages/member_season_series/view.dart';
import 'package:pilinarafuture/pages/member_video/view.dart';

class MemberContribute extends StatefulWidget {
  const MemberContribute({
    super.key,
    required this.navigation,
    this.fromViewAid,
    this.username,
    required this.mid,
  });

  final SpaceNavigation navigation;
  final String? username;
  final String? fromViewAid;
  final int mid;

  @override
  State<MemberContribute> createState() => _MemberContributeState();
}

class _MemberContributeState extends State<MemberContribute>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  SpaceNavigation get _links => widget.navigation;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return _links.secondary != null
        ? Column(
            crossAxisAlignment: .stretch,
            children: [
              HitTestWidget(
                child: TabBar(
                  overlayColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  splashFactory: NoSplash.splashFactory,
                  padding: const .symmetric(horizontal: 8),
                  isScrollable: true,
                  tabs: [
                    for (final item in _links.posts) Tab(text: item.title),
                  ],
                  tabAlignment: .start,
                  controller: _links.secondary,
                  dividerHeight: 0,
                  indicatorWeight: 0,
                  indicatorPadding: const .symmetric(
                    horizontal: 3,
                    vertical: 8,
                  ),
                  indicator: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: const BorderRadius.all(Radius.circular(20)),
                  ),
                  indicatorSize: .tab,
                  labelStyle:
                      TabBarTheme.of(
                        context,
                      ).labelStyle?.copyWith(fontSize: 14) ??
                      const TextStyle(fontSize: 14),
                  labelColor: theme.colorScheme.onSecondaryContainer,
                  unselectedLabelColor: theme.colorScheme.outline,
                ),
              ),
              Expanded(
                child: TabBarView(
                  physics: const NeverScrollableScrollPhysics(),
                  controller: _links.secondary,
                  children: _links.posts.map(_getPageFromType).toList(),
                ),
              ),
            ],
          )
        : _links.posts.isNotEmpty
        ? _getPageFromType(_links.posts.first)
        : scrollableError;
  }

  Widget _getPageFromType(SpaceTab2Item item) {
    final isSingle = _links.secondary == null;
    return switch (item.param) {
      'video' => MemberVideo(
        navigation: _links,
        username: widget.username,
        type: ContributeType.video,
        fromViewAid: widget.fromViewAid,
        mid: widget.mid,
        title: item.title,
        isSingle: isSingle,
      ),
      'charging_video' => MemberVideo(
        navigation: _links,
        username: widget.username,
        type: ContributeType.charging,
        mid: widget.mid,
        title: item.title,
      ),
      'article' => MemberArticle(
        mid: widget.mid,
      ),
      'opus' => MemberOpus(
        filter: item.filter,
        onCollapse: _links.settleOuter,
        mid: widget.mid,
        isSingle: isSingle,
      ),
      'audio' => MemberAudio(
        mid: widget.mid,
      ),
      'comic' => MemberComic(
        mid: widget.mid,
      ),
      'season_video' => MemberVideo(
        navigation: _links,
        username: widget.username,
        type: ContributeType.season,
        mid: widget.mid,
        seasonId: item.seasonId,
        title: item.title,
      ),
      'series' => MemberVideo(
        navigation: _links,
        username: widget.username,
        type: ContributeType.series,
        mid: widget.mid,
        seriesId: item.seriesId,
        title: item.title,
      ),
      'ugcSeason' => SeasonSeriesPage(
        username: widget.username,
        mid: widget.mid,
      ),
      _ => Center(child: Text(item.title ?? '')),
    };
  }
}
