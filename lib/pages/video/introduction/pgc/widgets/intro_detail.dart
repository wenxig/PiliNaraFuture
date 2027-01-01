import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/pgc_review/view.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/utils.dart';

class PgcIntroPanel extends CommonSlidePage {
  final PgcInfoModel item;
  final List<VideoTagItem>? videoTags;

  const PgcIntroPanel({
    super.key,
    required this.item,
    super.enableSlide,
    this.videoTags,
  });

  @override
  State<PgcIntroPanel> createState() => _IntroDetailState();
}

class _IntroDetailState extends State<PgcIntroPanel>
    with TickerProviderStateMixin, CommonSlideMixin {
  late final ScrollController _controller;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _tabController = AppTabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget buildPage() {
    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: _tabController,
                  dividerHeight: 0,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(
                      text: tr(
                        'pages.video.introduction.pgc.widgets.intro_detail.text_979a3329',
                      ),
                    ),
                    Tab(
                      text: tr(
                        'pages.video.introduction.pgc.widgets.intro_detail.text_d2469bc4',
                      ),
                    ),
                  ],
                  onTap: (index) {
                    if (!_tabController.indexIsChanging) {
                      if (index == 0) {
                        _controller.animToTop();
                      }
                    }
                  },
                ),
              ),
              IconButton(
                tooltip: tr(
                  'pages.video.introduction.pgc.widgets.intro_detail.tooltip_3fd47edc',
                ),
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => finishRoute(context),
              ),
              const SizedBox(width: 2),
            ],
          ),
          Expanded(child: buildList()),
        ],
      ),
    );
  }

  @override
  Widget buildList() {
    return TabBarView(
      controller: _tabController,
      physics: tabBarScrollPhysics,
      horizontalDragGestureRecognizer: horizontalDragGestureRecognizer,
      children: [
        KeepAliveWrapper(child: _buildInfo()),
        if (widget.item.mediaId case final id?)
          PgcReviewPage(name: widget.item.title ?? '', mediaId: id)
        else
          const HttpError(isSliver: false),
      ],
    );
  }

  Widget _buildInfo() {
    final TextStyle smallTitle = TextStyle(
      fontSize: 12,
      color: theme.colorScheme.onSurface,
    );
    final TextStyle textStyle = TextStyle(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListView(
      controller: _controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 14,
        bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
      ),
      children: [
        SelectionText(
          widget.item.title ?? '',
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 4),
        Row(
          spacing: 6,
          children: [
            StatWidget(type: StatType.play, value: widget.item.stat!.view),
            StatWidget(
              type: StatType.danmaku,
              value: widget.item.stat!.danmaku,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          spacing: 6,
          children: [
            if (widget.item.areas?.isNotEmpty ?? false)
              Text(widget.item.areas!.first.name!, style: smallTitle),
            Text(widget.item.publish!.pubTimeShow!, style: smallTitle),
            Text(widget.item.newEp!.desc!, style: smallTitle),
          ],
        ),
        if (widget.item.evaluate?.isNotEmpty == true) ...[
          const SizedBox(height: 20),
          Text(
            tr(
              'pages.video.introduction.pgc.widgets.intro_detail.text_734c53cf',
            ),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          SelectionText(widget.item.evaluate!, style: textStyle),
        ],
        if (widget.item.actors?.isNotEmpty == true) ...[
          const SizedBox(height: 20),
          Text(
            tr(
              'pages.video.introduction.pgc.widgets.intro_detail.text_b6dd369e',
            ),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(widget.item.actors!, style: textStyle),
        ],
        if (widget.videoTags?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.videoTags!
                .map(
                  (item) => SearchText(
                    fontSize: 13,
                    text: item.tagName!,
                    onTap: nav.results,
                    onLongPress: Utils.copyText,
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}
