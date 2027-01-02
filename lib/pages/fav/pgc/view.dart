import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';
import 'package:pilinarafuture/pages/fav/pgc/child_view.dart';
import 'package:pilinarafuture/pages/fav/pgc/controller.dart';
import 'package:pilinarafuture/presentation/page_tabs.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class FavPgcPage extends StatefulWidget {
  const FavPgcPage({super.key, required this.target});

  final FollowTarget target;

  @override
  State<FavPgcPage> createState() => _FavPgcPageState();
}

class _FavPgcPageState extends State<FavPgcPage>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin,
        ModelOwner,
        PageTabs<FavPgcPage, FavPgcController> {
  late final _shelf = WatchList(widget.target, pages: () => loadedPages);

  @override
  FavPgcController createPage(int index) =>
      FavPgcController(_shelf, WatchStatus.values[index]);

  @override
  void initState() {
    super.initState();
    configureTabs(
      vsync: this,
      length: WatchStatus.values.length,
      initialIndex: WatchStatus.watching.index,
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TabBar(
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                splashFactory: NoSplash.splashFactory,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                controller: tabsController,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                dividerHeight: 0,
                indicatorWeight: 0,
                indicatorPadding: const EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 8,
                ),
                indicator: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: const BorderRadius.all(Radius.circular(20)),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelStyle:
                    TabBarTheme.of(context).labelStyle
                        ?.copyWith(fontSize: 14) ??
                    const TextStyle(fontSize: 14),
                labelColor: theme.colorScheme.onSecondaryContainer,
                unselectedLabelColor: theme.colorScheme.outline,
                tabs: [
                  for (final status in WatchStatus.values)
                    Tab(text: status.title),
                ],
                onTap: (index) {
                  if (!tabsController.indexIsChanging) {
                    pageAt(index).scrollController.animToTop();
                  }
                },
              ),
            ),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: tabsController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final status in WatchStatus.values)
                Builder(
                  builder: (_) =>
                      FavPgcChildPage(controller: pageAt(status.index)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
