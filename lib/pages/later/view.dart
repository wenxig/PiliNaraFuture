import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/later/base_controller.dart';
import 'package:pilinarafuture/pages/later/child_view.dart';
import 'package:pilinarafuture/pages/later/controller.dart';
import 'package:pilinarafuture/presentation/page_tabs.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/later-search/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/request_utils.dart';

class LaterPage extends StatefulWidget {
  const LaterPage({super.key});

  @override
  State<LaterPage> createState() => _LaterPageState();
}

class _LaterPageState extends State<LaterPage>
    with
        SingleTickerProviderStateMixin,
        ModelOwner,
        PageTabs<LaterPage, LaterController> {
  final _baseCtr = LaterSession();
  double _dragStart = 0;
  bool _clearing = false;

  @override
  LaterController createPage(int index) =>
      LaterController(LaterViewType.values[index], _baseCtr);

  @override
  void leavePage(LaterController model) {
    if (model.enableMultiSelect.peek()) model.handleSelect();
  }

  @override
  void initState() {
    super.initState();
    configureTabs(length: LaterViewType.values.length, vsync: this);
  }

  Future<void> _clear([int? cleanType]) async {
    if (_clearing) return;
    _clearing = true;
    try {
      final content = switch (cleanType) {
        1 => tr('pages.later.controller.content_60f1fb48'),
        2 => tr('pages.later.controller.content_f80d3a4f'),
        _ => tr('pages.later.controller.content_4c6c5658'),
      };
      final confirmed = await showConfirmDialog(
        context: context,
        title: Text(tr('pages.later.controller.text_36f33ada')),
        content: Text(content),
      );
      if (!mounted || !confirmed) return;
      final result = await UserHttp.toViewClear(cleanType);
      if (!mounted) return;
      if (result.isSuccess) {
        for (final page in loadedPages) {
          page.onReload();
        }
        SmartDialog.showToast(tr('pages.later.controller.showtoast_9790c6e7'));
      } else {
        result.toast();
      }
    } finally {
      _clearing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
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
            appBar: _buildAppbar(enableMultiSelect),
            fab: Padding(
              padding: .only(
                right: kFloatingActionButtonMargin + padding.right,
                bottom: kFloatingActionButtonMargin + padding.bottom,
              ),
              child: SignalBuilder(
                builder: (_) => activePage.loadingState.value.isSuccess
                    ? AnimatedSlide(
                        curve: AppMotion.out,
                        offset: _baseCtr.isPlayAll.value
                            ? Offset.zero
                            : const Offset(0.75, 0),
                        duration: const Duration(milliseconds: 120),
                        child: GestureDetector(
                          onHorizontalDragDown: (details) =>
                              _dragStart = details.localPosition.dx,
                          onHorizontalDragStart: (details) =>
                              _baseCtr.setIsPlayAll(
                                details.localPosition.dx < _dragStart,
                              ),
                          child: FloatingActionButton.extended(
                            onPressed: () {
                              if (_baseCtr.isPlayAll.value) {
                                activePage.toViewPlayAll();
                              } else {
                                _baseCtr.setIsPlayAll(true);
                              }
                            },
                            label: Text(tr('pages.later.view.text_6e6523fc')),
                            icon: const Icon(Icons.playlist_play),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            body: ViewSafeArea(
              child: Column(
                children: [
                  TabBar(
                    // isScrollable: true,
                    // tabAlignment: TabAlignment.start,
                    controller: tabsController,
                    tabs: LaterViewType.values.map((item) {
                      final count = _baseCtr.counts[item.index];
                      return Tab(
                        text: '${item.title}${count != -1 ? '($count)' : ''}',
                      );
                    }).toList(),
                    onTap: (_) {
                      if (!tabsController.indexIsChanging) {
                        activePage.scrollController.animToTop();
                      }
                    },
                  ),
                  Expanded(
                    child: TabBarView(
                      physics: enableMultiSelect
                          ? const NeverScrollableScrollPhysics()
                          : tabBarScrollPhysics,
                      controller: tabsController,
                      horizontalDragGestureRecognizer:
                          CustomHorizontalDragGestureRecognizer.new,
                      children: LaterViewType.values
                          .map(
                            (item) => Builder(
                              builder: (_) => LaterViewChildPage(
                                controller: pageAt(item.index),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppbar(bool enableMultiSelect) {
    final theme = Theme.of(context);
    Color color = theme.colorScheme.secondary;
    final btnStyle = TextButton.styleFrom(visualDensity: .compact);
    final textStyle = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return MultiSelectAppBarWidget(
      visible: enableMultiSelect,
      ctr: activePage,
      actions: [
        TextButton(
          style: btnStyle,
          onPressed: () {
            final ctr = activePage;
            RequestUtils.onCopyOrMove<LaterItemModel>(
              context: context,
              isCopy: true,
              ctr: ctr,
              mediaId: null,
              mid: ctr.mid,
            );
          },
          child: Text(tr('pages.later.view.text_63d90d97'), style: textStyle),
        ),
        TextButton(
          style: btnStyle,
          onPressed: () {
            final ctr = activePage;
            RequestUtils.onCopyOrMove<LaterItemModel>(
              context: context,
              isCopy: false,
              ctr: ctr,
              mediaId: null,
              mid: ctr.mid,
            );
          },
          child: Text(tr('pages.later.view.text_fc6bb436'), style: textStyle),
        ),
      ],
      child: AppBar(
        title: Text(tr('pages.later.view.text_5d2cb017')),
        actions: [
          IconButton(
            tooltip: tr('pages.later.view.tooltip_44ce7ae9'),
            onPressed: () {
              final mid = activeAccounts.main.mid;
              nav.push(
                laterSearchTarget((
                  mid: mid,
                  count: _baseCtr.counts[LaterViewType.all.index],
                )),
              );
            },
            icon: const Icon(Icons.search),
          ),
          SignalBuilder(
            builder: (context) {
              final page = activePage;
              final value = page.asc.value;
              return StaticPopupMenuButton(
                initialValue: value,
                tooltip: tr('pages.later.view.tooltip_a96c9a85'),
                onSelected: (value) => page
                  ..asc.value = value
                  ..onReload(),
                borderRadius: const .all(.circular(20)),
                child: Padding(
                  padding: const .symmetric(horizontal: 12, vertical: 6),
                  child: Text.rich(
                    style: TextStyle(fontSize: 14, height: 1, color: color),
                    strutStyle: const StrutStyle(
                      leading: 0,
                      height: 1,
                      fontSize: 14,
                    ),
                    TextSpan(
                      children: [
                        TextSpan(
                          text: value
                              ? tr('pages.later.view.text_1e0023be')
                              : tr('pages.later.view.text_520f886a'),
                        ),
                        WidgetSpan(
                          alignment: .middle,
                          child: Icon(
                            size: 14,
                            MdiIcons.unfoldMoreHorizontal,
                            color: color,
                          ),
                        ),
                      ],
                      style: TextStyle(color: color),
                    ),
                  ),
                ),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: false,
                    child: Text(tr('pages.later.view.text_520f886a')),
                  ),
                  PopupMenuItem(
                    value: true,
                    child: Text(tr('pages.later.view.text_1e0023be')),
                  ),
                ],
              );
            },
          ),
          StaticPopupMenuButton(
            tooltip: tr('pages.later.view.tooltip_1ef3de06'),
            borderRadius: const .all(.circular(20)),
            child: Padding(
              padding: const .symmetric(horizontal: 12, vertical: 6),
              child: Text.rich(
                style: TextStyle(fontSize: 14, height: 1, color: color),
                strutStyle: const StrutStyle(
                  leading: 0,
                  height: 1,
                  fontSize: 14,
                ),
                TextSpan(
                  children: [
                    TextSpan(text: tr('pages.later.view.text_1ef3de06')),
                    WidgetSpan(
                      alignment: .middle,
                      child: Icon(
                        size: 14,
                        MdiIcons.unfoldMoreHorizontal,
                        color: color,
                      ),
                    ),
                  ],
                  style: TextStyle(color: color),
                ),
              ),
            ),
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: () => _clear(1),
                child: Text(tr('pages.later.view.text_56f6c43e')),
              ),
              PopupMenuItem(
                onTap: () => _clear(2),
                child: Text(tr('pages.later.view.text_5e87e8a4')),
              ),
              PopupMenuItem(
                onTap: _clear,
                child: Text(tr('pages.later.view.text_1b590914')),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
