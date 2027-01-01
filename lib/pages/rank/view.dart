import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/pages/rank/rank_tabs.dart';
import 'package:pilinarafuture/pages/rank/zone/view.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';

class RankPage extends StatefulWidget {
  const RankPage({super.key});

  @override
  State<RankPage> createState() => _RankPageState();
}

class _RankPageState extends State<RankPage>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin,
        ModelOwner {
  late final RankController _rankController = own(RankController(this));

  @override
  void initState() {
    super.initState();
    final home = context.maybeReadFeature<HomeController>();
    if (home != null) {
      onDispose(home.panes.attach(.rank, _rankController));
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Row(
      children: [
        _buildTab(),
        Expanded(
          child: TabBarView(
            physics: const NeverScrollableScrollPhysics(),
            controller: _rankController.tabController,
            children: RankType.values
                .map(
                  (item) => ZonePage(
                    rank: item,
                    parent: _rankController,
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildTab() {
    final main = context.shell;
    return RankTabs(
      controller: _rankController.tabController,
      centerOffset: () =>
          main.bottomAt(context) &&
              switch (main.barHideType) {
                .instant => main.showBottomBar?.value ?? true,
                .sync => (main.barOffset?.value ?? 0) == 0,
              }
          ? 80
          : 0,
      onTap: (index) {
        if (!_rankController.tabController.indexIsChanging) {
          if (prefs.read(K.enableCurrentPageRefresh)) {
            _rankController.toTopAndRefresh();
          } else {
            _rankController.animateToTop();
          }
        }
      },
    );
  }
}
