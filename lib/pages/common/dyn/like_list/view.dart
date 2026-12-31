import 'package:material_ui/material_ui.dart' hide ListTile;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformAlwaysClampingPhysics;
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show ModuleAuthor;
import 'package:pilinarafuture/pages/common/dyn/common_dyn_page.dart';
import 'package:pilinarafuture/pages/common/dyn/like_list/controller.dart';
import 'package:pilinarafuture/pages/common/dyn/like_list/widgets/item.dart';

class DynLikePage extends StatelessWidget {
  const DynLikePage({
    super.key,
    required this.id,
    this.isPortrait = true,
    required this.controller,
  });

  final Object id;
  final bool isPortrait;
  final DynLikeController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.loadingState.value == .loading()) {
      controller.queryData();
    }
    Widget buildBody(LoadingState<List<ModuleAuthor>?> state) {
      return switch (state) {
        Loading() => const SliverFillRemaining(child: m3eLoading),
        Success(:final response) =>
          response != null && response.isNotEmpty
              ? SliverList.builder(
                  itemCount: response.length,
                  itemBuilder: (context, index) {
                    if (index == response.length - 1) {
                      controller.onLoadMore();
                    }

                    return DynLikeItem(item: response[index]);
                  },
                )
              : HttpError(onReload: controller.onReload),
        Failure(:final errMsg) => HttpError(
          errMsg: errMsg,
          onReload: controller.onReload,
        ),
      };
    }

    final child = CustomScrollView(
      primary: true,
      key: const PageStorageKey(DynType.like),
      physics: isPortrait
          ? platformAlwaysClampingPhysics
          : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: .only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          sliver: SignalBuilder(
            builder: (_) => buildBody(controller.loadingState.value),
          ),
        ),
      ],
    );
    if (isPortrait) return child;
    return refreshIndicator(onRefresh: controller.onRefresh, child: child);
  }
}
