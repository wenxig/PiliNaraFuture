import 'dart:math';

import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/reorder_wrap.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/area_tags.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_type.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_list.dart';
import 'package:pilinarafuture/pages/live_area/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

void _openArea(AreaItem item) {
  if (item.id == null || item.parentId == null) return;
  nav.open<void>(
    RouteId.liveAreaDetail,
    parameters: {
      'areaId': item.id.toString(),
      'parentAreaId': item.parentId.toString(),
      'parentName': ?item.parentName,
    },
  );
}

class LiveAreaPage extends StatelessWidget {
  const LiveAreaPage({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: activeAccounts.mainRevision,
    builder: (_, revision, _) => _Areas(key: ValueKey(revision)),
  );
}

class _Areas extends StatefulWidget {
  const _Areas({super.key});
  @override
  State<_Areas> createState() => _AreasState();
}

class _AreasState extends State<_Areas> with ModelOwner {
  late final _controller = own(LiveAreaController());
  AreaTags get tags => _controller.tags;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.live_area.view.text_b709cb12')),
        actions: _controller.isLogin
            ? [
                SignalBuilder(
                  builder: (_) => TextButton(
                    onPressed: tags.canChange ? _controller.onEdit : null,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      tr(
                        tags.saving
                            ? 'pagination.loading'
                            : tags.editing
                            ? 'pages.live_area.view.text_c0b3fbff'
                            : 'pages.live_area.view.text_05183656',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ]
            : null,
      ),
      body: Padding(
        padding: EdgeInsets.only(left: padding.left, right: padding.right),
        child: LayoutBuilder(
          builder: (context, bounds) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_controller.isLogin)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: bounds.maxHeight * .45,
                  ),
                  child: SingleChildScrollView(
                    primary: false,
                    child: LoadView(
                      source: tags.order,
                      builder: (_, state) => _buildFavWidget(theme, state),
                    ),
                  ),
                ),
              Expanded(
                child: LoadView(
                  source: _controller.loadingState,
                  builder: (_, state) =>
                      _buildBody(theme, padding.bottom, state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    double bottom,
    LoadingState<List<AreaList>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? AppTabs(
                length: response.length,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: response.map((e) => Tab(text: e.name)).toList(),
                    ),
                    Expanded(
                      child: tabBarView(
                        children: response
                            .map(
                              (e) => KeepAliveWrapper(
                                child: e.areaList.isNullOrEmpty
                                    ? const SizedBox.shrink()
                                    : GridView.builder(
                                        padding: EdgeInsets.only(
                                          top: 12,
                                          bottom: bottom + 100,
                                        ),
                                        gridDelegate:
                                            SliverGridDelegateWithMaxCrossAxisExtent(
                                              maxCrossAxisExtent: 100,
                                              mainAxisSpacing: 10,
                                              crossAxisSpacing: 10,
                                              mainAxisExtent: max(
                                                80,
                                                57 +
                                                    MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(17),
                                              ),
                                            ),
                                        itemCount: e.areaList!.length,
                                        itemBuilder: (context, index) {
                                          final item = e.areaList![index];
                                          return _tagItem(
                                            theme: theme,
                                            item: item,
                                          );
                                        },
                                      ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              )
            : scrollErrorWidget(onReload: _controller.onReload),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _buildFavWidget(ThemeData theme, LoadingState<AreaOrder> state) {
    if (state is Failure) {
      return TextButton.icon(
        onPressed: tags.refresh,
        icon: const Icon(Icons.refresh),
        label: Text(tr('collection.retry')),
      );
    }
    final order = state.dataOrNull;
    if (order == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: tr('pages.live_area.view.text_629f503f')),
                TextSpan(
                  text: tr(
                    tags.editing
                        ? 'live.area.reorder'
                        : 'pages.live_area.view.text_86fd91c2',
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (order.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: ReorderWrap<AreaItem>(
                enabled: tags.canChange,
                items: order.items,
                itemKey: (item) => areaTagId(item)!,
                onStart: tags.edit,
                move: tags.move,
                buildItem: (item) => _favTagItem(theme, item),
                buildFeedback: (item) => _label(theme, item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tagItem({
    required ThemeData theme,
    required AreaItem item,
  }) {
    return PressTarget(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (tags.editing) {
          tags.toggle(item);
          return;
        }

        _openArea(item);
      },
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NetworkImgLayer(
                width: 45,
                height: 45,
                src: item.pic,
                type: ImageType.emote,
              ),
              const SizedBox(height: 4),
              Text(
                item.name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          if (areaTagId(item) != null && areaTagId(item) != '0')
            Positioned(
              top: 0,
              right: 16,
              child: SignalBuilder(
                builder: (_) {
                  if (tags.editing) {
                    final chosen =
                        tags.order.value.dataOrNull?.contains(item) ?? false;
                    return AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.feedback),
                      child: KeyedSubtree(
                        key: ValueKey(chosen),
                        child: iconButton(
                          size: 17,
                          iconSize: 13,
                          icon: Icon(chosen ? MdiIcons.check : MdiIcons.plus),
                          bgColor: chosen
                              ? theme.colorScheme.onInverseSurface
                              : theme.colorScheme.secondaryContainer,
                          iconColor: chosen
                              ? theme.colorScheme.outline
                              : theme.colorScheme.onSecondaryContainer,
                          onPressed: () => tags.toggle(item),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _favTagItem(ThemeData theme, AreaItem item) {
    final isDark = theme.brightness == Brightness.dark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _label(
          theme,
          item,
          onTap: () => tags.editing ? tags.toggle(item) : _openArea(item),
        ),
        if (tags.editing)
          Positioned(
            right: -4,
            top: -4,
            child: iconButton(
              size: 16,
              iconSize: 12,
              icon: const Icon(Icons.horizontal_rule),
              bgColor: isDark
                  ? theme.colorScheme.error
                  : theme.colorScheme.errorContainer,
              iconColor: isDark
                  ? theme.colorScheme.onError
                  : theme.colorScheme.onErrorContainer,
              onPressed: () => tags.toggle(item),
            ),
          ),
      ],
    );
  }

  Widget _label(ThemeData theme, AreaItem item, {VoidCallback? onTap}) {
    const border = BorderRadius.all(Radius.circular(4));
    return Material(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outline),
        borderRadius: border,
      ),
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: border,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            item.name ?? '',
            style: const TextStyle(fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
