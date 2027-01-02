import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/pages/pgc_review/child/controller.dart';
import 'package:pilinarafuture/pages/pgc_review/child/view.dart';
import 'package:pilinarafuture/pages/pgc_review/post/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class PgcReviewPage extends StatefulWidget {
  const PgcReviewPage({super.key, required this.name, required this.mediaId});

  final String name;
  final int mediaId;

  @override
  State<PgcReviewPage> createState() => _PgcReviewPageState();
}

class _PgcReviewPageState extends State<PgcReviewPage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final _tabs = TabChildren<PgcReviewType, PgcReviewController>();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = AppTabController(
      length: PgcReviewType.values.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return SimpleScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerHeight: 0,
            indicatorWeight: 0,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            splashFactory: NoSplash.splashFactory,
            padding: const EdgeInsets.only(left: 6),
            indicatorPadding: const EdgeInsets.symmetric(
              horizontal: 3,
              vertical: 8,
            ),
            indicator: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: const BorderRadius.all(Radius.circular(20)),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: theme.colorScheme.onSecondaryContainer,
            unselectedLabelColor: theme.colorScheme.outline,
            labelStyle:
                TabBarTheme.of(context).labelStyle?.copyWith(fontSize: 13) ??
                const TextStyle(fontSize: 13),
            dividerColor: Colors.transparent,
            tabs: PgcReviewType.values.map((e) => Tab(text: e.label)).toList(),
            onTap: (index) {
              if (!_tabController.indexIsChanging) {
                _tabs[PgcReviewType.values[index]]?.scrollController
                    .animToTop();
              }
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: PgcReviewType.values
                  .map(
                    (e) => PgcReviewChildPage(
                      type: e,
                      links: _tabs,
                      name: widget.name,
                      mediaId: widget.mediaId,
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      fab: Padding(
        padding: .only(
          right: kFloatingActionButtonMargin,
          bottom:
              MediaQuery.viewPaddingOf(context).bottom +
              kFloatingActionButtonMargin,
        ),
        child: FloatingActionButton(
          onPressed: () => showAppDialog<void>(
            context: context,
            builder: (dialog) => SimpleDialog(
              clipBehavior: Clip.hardEdge,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                DialogOption(
                  child: Text(
                    tr('pages.pgc_review.view.text_61575424'),
                    style: const TextStyle(fontSize: 14),
                  ),
                  onPressed: () async {
                    if (!dismissRoute(dialog)) return;
                    final saved = await editReview(
                      context,
                      name: widget.name,
                      mediaId: widget.mediaId,
                    );
                    if (mounted && saved) {
                      _tabs[PgcReviewType.short]?.onRefresh();
                    }
                  },
                ),
                DialogOption(
                  child: Text(
                    tr('pages.pgc_review.view.text_6a01f79c'),
                    style: const TextStyle(fontSize: 14),
                  ),
                  onPressed: () {
                    if (!dismissRoute(dialog)) return;
                    nav.open<void>(
                      RouteId.webview,
                      parameters: {
                        'url':
                            'https://member.bilibili.com/article-text/mobile?theme=${theme.isDark ? 1 : 0}&media_id=${widget.mediaId}',
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          child: const Icon(Icons.edit),
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
