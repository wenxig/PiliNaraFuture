import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_order_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';
import 'package:pilinarafuture/pages/fav_detail/widget/fav_video_card.dart';
import 'package:pilinarafuture/pages/fav_search/controller.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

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
  late final FavSearchController controller = Get.put(
    FavSearchController(widget.input),
    tag: Utils.generateRandomString(8),
  );

  @override
  List<Widget>? get multiSelectActions {
    final btnStyle = TextButton.styleFrom(visualDensity: .compact);
    final textStyle = TextStyle(
      color: ColorScheme.of(context).onSurfaceVariant,
    );
    return [
      TextButton(
        style: btnStyle,
        onPressed: () => RequestUtils.onCopyOrMove<FavDetailItemModel>(
          context: context,
          isCopy: true,
          ctr: controller,
          mediaId: controller.mediaId,
          mid: activeAccounts.main.mid,
        ),
        child: Text(
          tr('pages.fav_search.view.text_63d90d97'),
          style: textStyle,
        ),
      ),
      TextButton(
        style: btnStyle,
        onPressed: () => RequestUtils.onCopyOrMove<FavDetailItemModel>(
          context: context,
          isCopy: false,
          ctr: controller,
          mediaId: controller.mediaId,
          mid: activeAccounts.main.mid,
        ),
        child: Text(
          tr('pages.fav_search.view.text_fc6bb436'),
          style: textStyle,
        ),
      ),
    ];
  }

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
