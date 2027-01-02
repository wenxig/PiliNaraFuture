import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/features/history/presentation/rows.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';
import 'package:pilinarafuture/pages/history/widgets/item.dart';
import 'package:pilinarafuture/pages/history_search/controller.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';

class HistorySearchPage extends StatefulWidget {
  const HistorySearchPage({super.key});

  @override
  State<HistorySearchPage> createState() => _HistorySearchPageState();
}

class _HistorySearchPageState
    extends
        CommonSearchPageState<HistorySearchPage, HistoryData, HistoryItemModel>
    with GridMixin {
  @override
  late final HistorySearchController controller = own(
    HistorySearchController(
      activeHistory,
      () => confirmHistoryDeletion(context),
    ),
  );

  @override
  Widget buildList(List<HistoryItemModel> list) {
    return SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == list.length - 1) {
          controller.onLoadMore();
        }
        final item = list[index];
        return HistoryItem(
          item: item,
          ctr: controller,
          onDelete: () => controller.deleteHistory([item], loading: false),
        );
      },
      itemCount: list.length,
    );
  }
}
