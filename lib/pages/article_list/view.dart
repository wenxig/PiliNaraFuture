import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_reverse.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/article/article_list/article.dart';
import 'package:pilinarafuture/models_new/article/article_list/list.dart';
import 'package:pilinarafuture/pages/article_list/controller.dart';
import 'package:pilinarafuture/pages/article_list/widgets/item.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';

class ArticleListPage extends StatefulWidget {
  const ArticleListPage({super.key, required this.id});
  final String id;

  @override
  State<ArticleListPage> createState() => _ArticleListPageState();
}

class _ArticleListPageState extends State<ArticleListPage>
    with GridMixin, ModelOwner {
  late final _controller = own(ArticleListController(widget.id));

  bool _reverse = false;
  late EdgeInsets padding;
  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colorScheme.surface,
      child: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SignalBuilder(builder: (_) => _buildHeader(_controller.list.value)),
            SliverPadding(
              padding: EdgeInsets.only(
                left: padding.left,
                right: padding.right,
                bottom: padding.bottom + 100,
              ),
              sliver: SignalBuilder(
                builder: (_) => _buildBody(_controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget get gridSkeleton => SliverPadding(
    padding: EdgeInsets.only(top: padding.top + kToolbarHeight + 120),
    sliver: super.gridSkeleton,
  );

  Widget _buildBody(LoadingState<List<ArticleListItemModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGridReverse.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) =>
                    ArticleListItem(item: response[index]),
                itemCount: response.length,
                reverse: _reverse,
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _buildHeader(ArticleListInfo? item) {
    if (item == null) {
      return const SliverToBoxAdapter();
    }
    late final style = TextStyle(color: colorScheme.onSurfaceVariant);
    late final divider = TextSpan(
      text: '  |  ',
      style: TextStyle(color: colorScheme.outline.withValues(alpha: 0.7)),
    );
    return SliverAppBar.medium(
      title: Text(item.name!),
      pinned: true,
      expandedHeight: kToolbarHeight + 127,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          height: 120,
          margin: EdgeInsets.only(
            left: 12 + padding.left,
            right: 12,
            top: padding.top + kToolbarHeight,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.imageUrl?.isNotEmpty == true) ...[
                NetworkImgLayer(
                  width: 91,
                  height: 120,
                  src: item.imageUrl,
                  borderRadius: const BorderRadius.all(Radius.circular(6)),
                ),
                const SizedBox(width: 10),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_controller.author != null) ...[
                    const SizedBox(height: 10),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => nav.space(_controller.author!.mid),
                      child: Row(
                        spacing: 10,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PendantAvatar(
                            _controller.author!.face,
                            size: 30,
                            mid: _controller.author!.mid,
                          ),
                          Flexible(child: Text(_controller.author!.name!)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: tr('pages.article_list.view.text_17e06a4b', [
                            NumUtils.numFormat(item.articlesCount),
                          ]),
                        ),
                        divider,
                        TextSpan(
                          text: tr('pages.article_list.view.text_3ec7950a', [
                            NumUtils.numFormat(item.words),
                          ]),
                        ),
                        divider,
                        TextSpan(
                          text: tr('pages.article_list.view.text_8fddc0bd', [
                            NumUtils.numFormat(item.read),
                          ]),
                        ),
                      ],
                      style: style,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: tr('pages.article_list.view.text_7f0dbaec', [
                            DateFormatUtils.dateFormat(item.updateTime),
                          ]),
                        ),
                        divider,
                        TextSpan(
                          text: tr('pages.article_list.view.text_c8123d5d', [
                            item.id,
                          ]),
                        ),
                      ],
                      style: style,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        StaticPopupMenuButton<bool>(
          icon: _reverse
              ? const Icon(MdiIcons.sortNumericDescending)
              : const Icon(MdiIcons.sortNumericAscending),
          initialValue: _reverse,
          tooltip: tr('pages.article_list.view.tooltip_1ce6b1d7'),
          onSelected: (value) => setState(() => _reverse = value),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: false,
              child: Text(tr('pages.article_list.view.text_6d916243')),
            ),
            PopupMenuItem(
              value: true,
              child: Text(tr('pages.article_list.view.text_7fd0cf65')),
            ),
          ],
        ),
        IconButton(
          tooltip: tr('pages.article_list.view.tooltip_b2315878'),
          onPressed: () => PageUtils.inAppWebview(
            '${HttpString.baseUrl}/read/mobile-readlist/rl${_controller.id}',
          ),
          icon: const Icon(Icons.open_in_browser_outlined, size: 19),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}
