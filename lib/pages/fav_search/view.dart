import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/features/favorites/presentation/folder_media.dart';
import 'package:pilinarafuture/features/favorites/presentation/transfer_dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_order_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';
import 'package:pilinarafuture/pages/fav_detail/widget/fav_video_card.dart';
import 'package:pilinarafuture/pages/fav_search/controller.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/utils/grid.dart';

class FavSearchPage extends StatefulWidget {
  final FavoriteSearch input;

  const FavSearchPage({required this.input, super.key});

  @override
  State<FavSearchPage> createState() => _FavSearchPageState();
}

class _FavSearchPageState
    extends
        CommonSearchPageState<FavSearchPage, FavDetailData, FavDetailItemModel>
    with GridMixin {
  @override
  late final FavSearchController controller = own(
    FavSearchController(
      widget.input,
      confirmRemoval: () => confirmFolderRemoval(context),
    ),
  );

  @override
  List<Widget> get multiSelectActions => transferButtons(context, controller);

  @override
  List<Widget>? get extraActions => [
    SignalBuilder(
      builder: (_) {
        return StaticPopupMenuButton<FavOrderType>(
          icon: const Icon(Icons.sort),
          requestFocus: false,
          initialValue: controller.order.value,
          tooltip: tr('pages.fav_search.view.tooltip_1ce6b1d7'),
          onSelected: (value) => controller
            ..order.value = value
            ..onReload(),
          itemBuilder: (context) => FavOrderType.values
              .map((e) => PopupMenuItem(value: e, child: Text(e.label)))
              .toList(),
        );
      },
    ),
  ];

  @override
  Widget buildList(List<FavDetailItemModel> list) {
    return SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == list.length - 1) {
          controller.onLoadMore();
        }
        final item = list[index];
        return FavVideoCardH(item: item, index: index, ctr: controller);
      },
      itemCount: list.length,
    );
  }
}
