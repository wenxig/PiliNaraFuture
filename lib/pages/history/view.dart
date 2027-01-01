import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/features/history/presentation/rows.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/history/tab.dart';
import 'package:pilinarafuture/pages/history/controller.dart';
import 'package:pilinarafuture/pages/history/widgets/item.dart';
import 'package:pilinarafuture/presentation/page_tabs.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/grid.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with
        SingleTickerProviderStateMixin,
        ModelOwner,
        PageTabs<HistoryPage, HistoryController>,
        GridMixin {
  late final _source = activeHistory;
  List<HistoryTab> _tabs = const [];
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _source.session.synchronize().then((result) {
      if (mounted && result is Failure) result.toast();
    });
  }

  void _installTabs(List<HistoryTab> values) {
    if (!mounted || _tabs.isNotEmpty) return;
    final seen = {'all'};
    final unique = values
        .where((tab) {
          final type = tab.type;
          return type != null && type.isNotEmpty && seen.add(type);
        })
        .toList(growable: false);
    if (unique.isEmpty) return;
    configureTabs(vsync: this, length: unique.length + 1);
    setState(() => _tabs = unique);
  }

  @override
  HistoryController createPage(int index) => HistoryController(
    _source,
    index == 0 ? 'all' : _tabs[index - 1].type!,
    () => confirmHistoryDeletion(context),
    onTabs: index == 0 ? _installTabs : null,
  );

  @override
  void leavePage(HistoryController model) {
    if (model.enableMultiSelect.peek()) model.handleSelect();
  }

  Future<void> _confirmChange({bool clear = false}) async {
    if (_confirming) return;
    _confirming = true;
    final session = _source.session;
    final pause = !session.paused.peek();
    try {
      final confirmed = await showConfirmDialog(
        context: context,
        title: Text(tr('pages.history.base_controller.text_f56c6c82')),
        content: Text(
          clear
              ? tr('pages.history.base_controller.text_b794d2c1')
              : pause
              ? tr('pages.history.base_controller.text_2904c4b1')
              : tr('pages.history.base_controller.text_b1383248'),
        ),
        confirmLabel: clear
            ? tr('pages.history.base_controller.text_3c7a4fb3')
            : pause
            ? tr('pages.history.base_controller.text_18bdaa1f')
            : tr('pages.history.base_controller.text_51e44d56'),
      );
      if (!confirmed || !mounted) return;
      SmartDialog.showLoading(
        msg: tr('pages.history.base_controller.msg_7af78bc8'),
      );
      final result = await (clear ? session.clear() : session.setPaused(pause))
          .whenComplete(SmartDialog.dismiss);
      if (!mounted) return;
      if (result.isSuccess) {
        SmartDialog.showToast(
          clear
              ? tr('pages.history.base_controller.showtoast_2167d316')
              : pause
              ? tr('pages.history.base_controller.showtoast_a97d275c')
              : tr('pages.history.base_controller.showtoast_c49c11ce'),
        );
      } else {
        result.toast();
      }
    } finally {
      _confirming = false;
    }
  }

  Widget _list(HistoryController model, EdgeInsets padding) {
    return refreshIndicator(
      onRefresh: model.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: model.scrollController,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: 7, bottom: padding.bottom + 100),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(model, model.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    final child = _list(pageAt(0), padding);
    return SignalBuilder(
      builder: (_) {
        final enableMultiSelect = activePage.enableMultiSelect.value;
        return popScope(
          canPop: !enableMultiSelect,
          onPopInvokedWithResult: (didPop, result) {
            if (enableMultiSelect) {
              activePage.handleSelect();
            }
          },
          child: SimpleScaffold(
            appBar: MultiSelectAppBarWidget(
              visible: enableMultiSelect,
              ctr: activePage,
              child: _buildAppBar,
            ),
            body: Padding(
              padding: .only(left: padding.left, right: padding.right),
              child: SignalBuilder(
                builder: (_) {
                  final tabs = _tabs;
                  if (tabs.isEmpty) {
                    return child;
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ?_buildPauseTip,
                      TabBar(
                        controller: tabsController,
                        onTap: (index) {
                          if (!tabsController.indexIsChanging) {
                            activePage.scrollController.animToTop();
                          }
                        },
                        tabs: [
                          Tab(text: tr('pages.history.view.text_5c55a679')),
                          ...tabs.map((item) => Tab(text: item.name)),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          physics: enableMultiSelect
                              ? const NeverScrollableScrollPhysics()
                              : tabBarScrollPhysics,
                          controller: tabsController,
                          horizontalDragGestureRecognizer:
                              CustomHorizontalDragGestureRecognizer.new,
                          children: [
                            KeepAliveWrapper(child: child),
                            for (int i = 1; i <= tabs.length; i++)
                              KeepAliveWrapper(
                                child: Builder(
                                  builder: (_) => _list(pageAt(i), padding),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  AppBar get _buildAppBar => AppBar(
    title: Text(tr('pages.history.view.text_4f7668cd')),
    actions: [
      IconButton(
        tooltip: tr('pages.history.view.tooltip_44ce7ae9'),
        onPressed: () => nav.open(RouteId.historySearch),
        icon: const Icon(Icons.search_outlined),
      ),
      StaticPopupMenuButton(
        itemBuilder: (_) => [
          PopupMenuItem(
            onTap: _confirmChange,
            child: Text(
              !_source.session.paused.value
                  ? tr('pages.history.view.text_5a40fcba')
                  : tr('pages.history.view.text_3dab75cc'),
            ),
          ),
          PopupMenuItem(
            onTap: () => _confirmChange(clear: true),
            child: Text(tr('pages.history.view.text_25c47dee')),
          ),
          PopupMenuItem(
            onTap: activePage.onDelViewedHistory,
            child: Text(tr('pages.history.view.text_28edde7d')),
          ),
        ],
      ),
      const SizedBox(width: 6),
    ],
  );

  Widget _buildBody(
    HistoryController model,
    LoadingState<List<HistoryItemModel>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    model.onLoadMore();
                  }
                  final item = response[index];
                  return HistoryItem(
                    item: item,
                    ctr: model,
                    onDelete: () => model.deleteHistory([item]),
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: model.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: model.onReload,
      ),
    };
  }

  PreferredSizeWidget? get _buildPauseTip {
    if (_source.session.paused.value) {
      final theme = Theme.of(context).colorScheme;
      return PreferredSize(
        preferredSize: const Size.fromHeight(38),
        child: Container(
          height: 38,
          color: theme.secondaryContainer.withValues(alpha: 0.8),
          padding: const EdgeInsets.only(left: 16, right: 6),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  strutStyle: const StrutStyle(height: 1, leading: 0),
                  style: TextStyle(
                    height: 1,
                    color: theme.onSecondaryContainer,
                  ),
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.info_outline,
                          size: 18,
                          color: theme.onSecondaryContainer,
                        ),
                      ),
                      TextSpan(text: tr('pages.history.view.text_e6bf6ae0')),
                    ],
                  ),
                ),
              ),
              PressTarget(
                behavior: HitTestBehavior.opaque,
                onTap: _confirmChange,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 10,
                  ),
                  child: Text(
                    tr('pages.history.view.text_2ff2b332'),
                    strutStyle: const StrutStyle(height: 1, leading: 0),
                    style: TextStyle(height: 1, color: theme.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return null;
  }
}
