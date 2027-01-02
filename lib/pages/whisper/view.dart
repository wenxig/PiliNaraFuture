import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/whisper_item.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/presentation/private_page.dart';
import 'package:pilinarafuture/features/messages/data/inbox.dart';
import 'package:pilinarafuture/features/messages/presentation/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/whisper/controller.dart';
import 'package:pilinarafuture/pages/whisper/widgets/item.dart';
import 'package:pilinarafuture/pages/whisper/widgets/menu.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class WhisperPage extends StatefulWidget {
  const WhisperPage({super.key}) : folder = null;
  const WhisperPage._folder(this.folder);
  final ({String name, SessionPageType type})? folder;

  @override
  State<WhisperPage> createState() => _WhisperPageState();
}

class _WhisperPageState extends State<WhisperPage> with ModelOwner {
  late final InboxController _controller = own(switch (widget.folder) {
    null => WhisperController(),
    final folder => InboxController(folder.type),
  });
  Future<void> _act(Session item, InboxAction action) async {
    final res = await _controller.change(item, action);
    if (!mounted || res == null) return;
    if (!res.isSuccess) {
      res.toast();
      return;
    }
    SmartDialog.showToast(switch (action) {
      .pin || .unpin => tr(
        'pages.common.common_whisper_controller.showtoast_3331c605',
        [
          action == InboxAction.unpin
              ? tr('pages.common.common_whisper_controller.argument_6135d415')
              : '',
        ],
      ),
      .mute || .unmute => tr(
        'pages.common.common_whisper_controller.showtoast_c48405ac',
      ),
      .remove => tr(
        'pages.common.common_whisper_controller.showtoast_5223f91b',
      ),
      .acknowledge => tr('pages.whisper.widgets.item.showtoast_3816daaa'),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(
          widget.folder?.name ?? tr('pages.whisper.view.text_4da199fa'),
        ),
        actions: [
          if (widget.folder == null) ...[
            IconButton(
              tooltip: tr('pages.whisper.view.tooltip_4867c3ac'),
              onPressed: () => nav.open<void>(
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
          ],
          SignalBuilder(
            builder: (_) {
              final threeDotItems = _controller.threeDotItems.value;
              if (threeDotItems != null && threeDotItems.isNotEmpty) {
                return StaticPopupMenuButton(
                  itemBuilder: (context) {
                    return threeDotItems
                        .map(
                          (e) => PopupMenuItem<void>(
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
          if (widget.folder == null) const SizedBox(width: 5),
        ],
      ),
      body: AppRefresh(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (_controller case final WhisperController home)
              _buildTopItems(theme, padding, home),
            SliverPadding(
              padding: EdgeInsets.only(bottom: padding.bottom + 100),
              sliver: LoadView.sliver(
                source: _controller.loadingState,
                builder: (_, state) => _buildBody(state),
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
                onAction: (action) => _act(item, action),
                onOpen: () => _controller.opened(item),
                openFolder: (type) => openPage<void>(
                  context,
                  (_) => PrivatePage(
                    child: WhisperPage._folder(
                      (name: item.sessionInfo.sessionName, type: type),
                    ),
                  ),
                ),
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

  Widget _buildTopItems(
    ThemeData theme,
    EdgeInsets padding,
    WhisperController home,
  ) {
    return SliverPadding(
      padding: EdgeInsets.only(left: padding.left, right: padding.right),
      sliver: SliverToBoxAdapter(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(home.msgFeedTopItems.length, (index) {
            final item = home.msgFeedTopItems[index];
            return PressTarget(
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
                        final count = home.unreadCounts[index];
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
                home.openFeed(index);
                nav.open<void>(item.route);
              },
            );
          }),
        ),
      ),
    );
  }
}
