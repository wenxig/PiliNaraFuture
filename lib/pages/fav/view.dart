import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/pages/fav/article/view.dart';
import 'package:pilinarafuture/pages/fav/cheese/view.dart';
import 'package:pilinarafuture/pages/fav/note/view.dart';
import 'package:pilinarafuture/pages/fav/pgc/view.dart';
import 'package:pilinarafuture/pages/fav/topic/view.dart';
import 'package:pilinarafuture/pages/fav/video/controller.dart';
import 'package:pilinarafuture/pages/fav/video/view.dart';
import 'package:pilinarafuture/pages/fav_folder_sort/view.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/routes/favorites/params.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class FavPage extends StatefulWidget {
  const FavPage({super.key, required this.initialIndex});
  final int initialIndex;

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage>
    with SingleTickerProviderStateMixin, ModelOwner {
  late final TabController _tabController;
  late final FavController _favController = own(FavController());
  late final Signal<bool> _showVideoFavMenu;
  final _tabs = TabChildren<FavTabType, ScrollController>();

  void listener() {
    _showVideoFavMenu.value = _tabController.index == 0;
    nav.updateAddress(
      ModalRoute.of(context)?.settings,
      locationOf(contract.bind(arguments: _tabController.index).input)!,
    );
  }

  @override
  void initState() {
    super.initState();
    final initialIndex = widget.initialIndex.clamp(
      0,
      FavTabType.values.length - 1,
    );
    _showVideoFavMenu = signal((initialIndex == 0));
    _tabController = TabController(
      length: FavTabType.values.length,
      vsync: this,
      initialIndex: initialIndex,
    );
    _tabController.addListener(listener);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(listener)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.fav.view.text_9385bfef')),
        actions: [
          SignalBuilder(
            builder: (_) => _showVideoFavMenu.value
                ? IconButton(
                    onPressed: () => nav.open(RouteId.createFav)?.then((data) {
                      if (mounted && data is FavFolderInfo) {
                        final list =
                            _favController.loadingState.value.dataOrNull;
                        if (list != null && list.isNotEmpty) {
                          list.insert(1, data);
                          _favController.loadingState.notifyMutation();
                        } else {
                          _favController.loadingState.value = Success([data]);
                        }
                      }
                    }),
                    icon: const Icon(Icons.add),
                    tooltip: tr('pages.fav.view.tooltip_fdf0b569'),
                  )
                : const SizedBox.shrink(),
          ),
          SignalBuilder(
            builder: (_) => _showVideoFavMenu.value
                ? IconButton(
                    onPressed: () {
                      if (_favController.loadingState.value.isSuccess) {
                        if (!_favController.isEnd) {
                          SmartDialog.showToast(
                            tr('pages.fav.view.showtoast_0ab6e663'),
                          );
                          return;
                        }
                        openPage<void>(
                          context,
                          (_) =>
                              FavFolderSortPage(favController: _favController),
                        );
                      }
                    },
                    icon: const Icon(Icons.sort),
                    tooltip: tr('pages.fav.view.tooltip_b1faafe3'),
                  )
                : const SizedBox.shrink(),
          ),
          SignalBuilder(
            builder: (_) => _showVideoFavMenu.value
                ? IconButton(
                    onPressed: () {
                      if (_favController.loadingState.value case Success(
                        :final response,
                      )) {
                        if (response?.firstOrNull case final item?) {
                          nav.push(
                            favSearchTarget((
                              type: 1,
                              mediaId: item.id,
                              title: item.title,
                              count: item.mediaCount,
                              isOwner: true,
                            )),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.search_outlined),
                    tooltip: tr('pages.fav.view.tooltip_44ce7ae9'),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ViewSafeArea(
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: FavTabType.values
                  .map((item) => Tab(text: item.title))
                  .toList(),
              onTap: (index) {
                if (_tabController.indexIsChanging) return;
                final type = FavTabType.values[index];
                if (type == FavTabType.video) {
                  _favController.animateToTop();
                } else {
                  _tabs[type]?.animToTop();
                }
              },
            ),
            Expanded(
              child: tabBarView(
                controller: _tabController,
                children: [
                  for (final tab in FavTabType.values)
                    switch (tab) {
                      .video => Builder(
                        builder: (_) =>
                            FavVideoPage(controller: _favController),
                      ),
                      .bangumi => const FavPgcPage(type: 1),
                      .cinema => const FavPgcPage(type: 2),
                      .article => FavArticlePage(
                        onAttach: (scroll) => _tabs.attach(tab, scroll),
                      ),
                      .note => const FavNotePage(),
                      .topic => FavTopicPage(
                        onAttach: (scroll) => _tabs.attach(tab, scroll),
                      ),
                      .cheese => FavCheesePage(
                        onAttach: (scroll) => _tabs.attach(tab, scroll),
                      ),
                    },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
