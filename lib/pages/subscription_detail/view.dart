import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/models_new/sub/sub_detail/data.dart';
import 'package:pilinarafuture/models_new/sub/sub_detail/media.dart';
import 'package:pilinarafuture/pages/common/page_order/page_order_btn_mixin.dart';
import 'package:pilinarafuture/pages/subscription_detail/controller.dart';
import 'package:pilinarafuture/pages/subscription_detail/widget/sub_video_card.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/input.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class SubDetailPage extends StatefulWidget {
  final SubscriptionDetail input;

  const SubDetailPage({required this.input, super.key});

  @override
  State<SubDetailPage> createState() => _SubDetailPageState();

  static Future<void>? toSubDetailPage(
    int id, {
    String? heroTag,
    SubItemModel? subInfo,
  }) {
    return nav.push(
      subDetailTarget((id: id, subInfo: subInfo, heroTag: heroTag)),
    );
  }
}

class _SubDetailPageState extends State<SubDetailPage>
    with
        GridMixin,
        PageOrderBtnMixin<SubDetailPage, SubDetailData, SubDetailItemModel> {
  @override
  late final SubDetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      SubDetailController(widget.input),
      tag: Utils.makeHeroTag(widget.input.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return Material(
      color: theme.colorScheme.surface,
      child: refreshIndicator(
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: controller.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _appBar(theme, padding),
            SliverPadding(
              padding: EdgeInsets.only(
                top: 7,
                left: padding.left,
                right: padding.right,
                bottom: padding.bottom + 100,
              ),
              sliver: SignalBuilder(
                builder: (_) => _buildBody(controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<SubDetailItemModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    controller.onLoadMore();
                  }
                  return SubVideoCardH(videoItem: response[index]);
                },
                itemCount: response.length,
              )
            : HttpError(onReload: controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  Widget _appBar(ThemeData theme, EdgeInsets padding) {
    final info = controller.subInfo;
    if (info != null) return _buildAppBar(theme, padding, info);
    return SignalBuilder(
      builder: (_) {
        return switch (controller.loadingState.value) {
          Loading() || Failure() => const SliverAppBar(),
          Success() => _buildAppBar(theme, padding, controller.subInfo!),
        };
      },
    );
  }

  Widget _buildAppBar(ThemeData theme, EdgeInsets padding, SubItemModel info) {
    final style = TextStyle(
      height: 1,
      fontSize: 12.5,
      color: theme.colorScheme.outline,
    );
    Widget cover = NetworkImgLayer(width: 176, height: 110, src: info.cover);
    if (controller.heroTag != null) {
      cover = Hero(tag: controller.heroTag!, child: cover);
    }
    return SliverAppBar.medium(
      expandedHeight: kToolbarHeight + 132,
      pinned: true,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            info.title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
          Text(
            tr('pages.subscription_detail.view.text_7747a9be', [
              info.mediaCount,
            ]),
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.2),
              ),
            ),
          ),
          padding: EdgeInsets.only(
            top: kToolbarHeight + padding.top + 10,
            left: 12 + padding.left,
            right: 12,
            bottom: 12,
          ),
          child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cover,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        info.title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => nav.space(info.upper!.mid),
                      child: Text(
                        info.upper!.name!,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('pages.subscription_detail.view.text_7747a9be', [
                        info.mediaCount,
                      ]),
                      style: style,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('pages.subscription_detail.view.text_30941a7d', [
                        NumUtils.numFormat(
                          info.viewCount ?? info.cntInfo?.play,
                        ),
                      ]),
                      style: style,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [pageOrderBtn, const SizedBox(width: 10)],
    );
  }
}
