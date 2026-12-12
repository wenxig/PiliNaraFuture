import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/pages/pgc_index/controller.dart';
import 'package:pilinarafuture/pages/pgc_index/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

SimpleScaffold cinemaIndex(RouteInput _) {
  List<String> titles = const [
    '全部',
    '电影',
    '电视剧',
    '纪录片',
    '综艺',
  ];
  List<int> types = const [102, 2, 5, 3, 7];
  return SimpleScaffold(
    appBar: AppBar(title: const Text('索引')),
    body: DefaultTabController(
      length: types.length,
      child: Builder(
        builder: (context) {
          return Column(
            children: [
              ViewSafeArea(
                child: TabBar(
                  tabs: titles.map((title) => Tab(text: title)).toList(),
                  onTap: (index) {
                    try {
                      if (!DefaultTabController.of(
                        context,
                      ).indexIsChanging) {
                        Get.find<PgcIndexController>(
                          tag: types[index].toString(),
                        ).animateToTop();
                      }
                    } catch (_) {}
                  },
                ),
              ),
              Expanded(
                child: tabBarView(
                  children: types
                      .map(
                        (type) => PgcIndexPage(indexType: type),
                      )
                      .toList(),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
