import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/whisper_item.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/whisper/controller.dart';
import 'package:pilinarafuture/pages/whisper/widgets/item.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/extension/three_dot_ext.dart';

class WhisperPage extends StatefulWidget {
  const WhisperPage({super.key});

  @override
  State<WhisperPage> createState() => _WhisperPageState();
}

class _WhisperPageState extends State<WhisperPage> {
  final _controller = Get.put(WhisperController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.whisper.view.text_4da199fa')),
        actions: [
          IconButton(
            tooltip: tr('pages.whisper.view.tooltip_4867c3ac'),
            onPressed: () => nav.open(
              RouteId.webview,
              parameters: {
                'url':
                    'https://www.bilibili.com/h5/follow/newFans?navhide=1&${webThemeQuery(theme.isDark)}',
              },
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          SignalBuilder(
            builder: (_) {
              final outsideItem = _controller.outsideItem.value;
              if (outsideItem != null && outsideItem.isNotEmpty) {
                return Row(
                  mainAxisSize: .min,
                  children: outsideItem.map((e) {
                    return IconButton(
                      tooltip: e.hasTitle() ? e.title : null,
                      onPressed: () => e.type.action(
                        context: context,
                        controller: _controller,
                        item: e,
                      ),
                      icon: e.type.icon,
                    );
                  }).toList(),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          SignalBuilder(
            builder: (_) {
              final threeDotItems = _controller.threeDotItems.value;
              if (threeDotItems != null && threeDotItems.isNotEmpty) {
                return StaticPopupMenuButton(
                  itemBuilder: (context) {
                    return threeDotItems
                        .map(
                          (e) => PopupMenuItem(
                            onTap: () => e.type.action(
                              context: context,
                              controller: _controller,
                              item: e,
                            ),
                            child: Row(
                              children: [e.type.icon, Text('  ${e.title}')],
                            ),
                          ),
                        )
                        .toList();
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildTopItems(theme, padding),
            SliverPadding(
              padding: EdgeInsets.only(bottom: padding.bottom + 100),
              sliver: SignalBuilder(
                builder: (_) => _buildBody(_controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<Session>?> loadingState) {
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: WhisperItemSkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 12,
            child: WhisperItemSkeleton(),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            indent: 72,
            endIndent: 20,
            height: 0,
            color: Colors.grey.withValues(alpha: 0.1),
          );
          return SliverList.separated(
            itemCount: response.length,
            itemBuilder: (context, index) {
              if (index == response.length - 1) {
                _controller.onLoadMore();
              }
              final item = response[index];
              return WhisperSessionItem(
                item: item,
                onSetTop: (isTop, id) =>
                    _controller.onSetTop(item, index, isTop, id),
                onSetMute: (isMuted, talkerUid) =>
                    _controller.onSetMute(item, isMuted, talkerUid),
                onRemove: (talkerId) => _controller.onRemove(index, talkerId),
              );
            },
            separatorBuilder: (context, index) => divider,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  Widget _buildTopItems(ThemeData theme, EdgeInsets padding) {
    return SliverPadding(
      padding: EdgeInsets.only(left: padding.left, right: padding.right),
      sliver: SliverToBoxAdapter(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(_controller.msgFeedTopItems.length, (index) {
            final item = _controller.msgFeedTopItems[index];
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SignalBuilder(
                      builder: (_) {
                        final count = _controller.unreadCounts[index];
                        return Badge(
                          isLabelVisible: count > 0,
                          label: Text(" $count "),
                          alignment: Alignment.topRight,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: .circle,
                              color: theme.colorScheme.onInverseSurface,
                            ),
                            child: Icon(
                              item.icon,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(item.name, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              onTap: () {
                if (!item.enabled) {
                  SmartDialog.showToast(
                    tr('pages.whisper.view.showtoast_bc5a87a7'),
                  );
                  return;
                }
                _controller.unreadCounts[index] = 0;
                nav.open(item.route);
              },
            );
          }),
        ),
      ),
    );
  }
}
