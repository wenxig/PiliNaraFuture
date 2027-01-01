import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/presentation/groups.dart';
import 'package:pilinarafuture/http/follow.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/follow/child/child_controller.dart';
import 'package:pilinarafuture/pages/follow/child/child_view.dart';
import 'package:pilinarafuture/pages/follow/controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/order_page.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class FollowPage extends StatefulWidget {
  const FollowPage({super.key, this.userId, this.userName});

  final int? userId;
  final String? userName;

  @override
  State<FollowPage> createState() => _FollowPageState();

  static void toFollowPage({dynamic mid, String? name}) {
    if (mid == null) return;
    nav.open(RouteId.follow, arguments: {'mid': safeToInt(mid), 'name': name});
  }
}

class _FollowPageState extends State<FollowPage>
    with TickerProviderStateMixin, BaseFabMixin, LazyFabMixin, ModelOwner {
  final _children = TabChildren<int?, FollowChildController>();
  late final FollowController _followController;

  @override
  void initState() {
    super.initState();
    _followController = own(
      FollowController(this, widget.userId, widget.userName),
    );
  }

  @override
  bool onNotification(UserScrollNotification notification) {
    if (notification.metrics.axisDirection == .down) {
      return super.onNotification(notification);
    }
    return false;
  }

  Future<void> _sortGroups() async {
    final owner = _followController;
    final account = activeAccounts.main;
    if (!owner.current || !owner.followState.peek().isSuccess) return;
    final fixed = <MemberTagItemModel>[];
    final custom = <MemberTagItemModel>[];
    for (final item in owner.tabs) {
      (BiliUtils.isCustomFollowTag(item.tagid) ? custom : fixed).add(item);
    }
    final outline = ColorScheme.of(context).outline;
    Widget row(MemberTagItemModel item, {bool locked = false}) => ListTile(
      textColor: locked ? outline : null,
      leading: locked
          ? Icon(Icons.lock_outline, size: 23, color: outline)
          : const Icon(Icons.group_outlined),
      minLeadingWidth: 0,
      title: Text('${item.name} (${item.count})'),
      subtitle: item.tip?.isNotEmpty == true ? Text(item.tip!) : null,
    );
    final order = await editOrder<MemberTagItemModel>(
      context,
      title: tr('pages.follow_tag_sort.view.text_b3b21560'),
      items: custom,
      identity: (e) => e.tagid!,
      header: Column(
        children: [for (final item in fixed) row(item, locked: true)],
      ),
      row: (_, item, _) => row(item),
      active: () => mounted && identical(activeAccounts.main, account),
      save: (draft) => FollowHttp.sortFollowTag(
        tagids: draft.snapshot().map((e) => e.tagid).join(','),
      ),
    );
    if (!mounted || order == null) return;
    owner.reorder([...fixed, ...order]);
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: _buildAppBar,
      body: _followController.isOwner
          ? fabAnimWrapper(
              child: LoadView(
                source: _followController.followState,
                builder: (_, state) => _buildBody(state),
              ),
            )
          : _childPage(),
      fab: _followController.isOwner
          ? SlideTransition(
              position: fabAnimation,
              child: Padding(
                padding: .only(
                  right: kFloatingActionButtonMargin + padding.right,
                  bottom: kFloatingActionButtonMargin + padding.bottom,
                ),
                child: FloatingActionButton.extended(
                  onPressed: _followController.toggleOrderType,
                  icon: const Icon(Icons.format_list_bulleted, size: 20),
                  label: SignalBuilder(
                    builder: (_) =>
                        Text(_followController.orderType.value.title),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  PreferredSizeWidget get _buildAppBar => AppBar(
    title: _followController.isOwner
        ? Text(tr('pages.follow.view.text_9dccba0e'))
        : SignalBuilder(
            builder: (_) {
              final name = _followController.name.value;
              if (name != null) {
                return Text(tr('pages.follow.view.text_0bd6548e', [name]));
              }
              return const SizedBox.shrink();
            },
          ),
    actions: _followController.isOwner
        ? [
            IconButton(
              onPressed: () => createFollowGroup(
                context,
                _followController.onCreateFavTag,
              ),
              icon: const Icon(Icons.add),
              tooltip: tr('pages.follow.view.tooltip_3d49d9fc'),
            ),
            IconButton(
              onPressed: _sortGroups,
              icon: const Icon(Icons.sort),
              tooltip: tr('pages.follow.view.tooltip_899c7b8b'),
            ),
            IconButton(
              onPressed: () => nav.open(
                RouteId.followSearch,
                arguments: _followController.mid,
              ),
              icon: const Icon(Icons.search_outlined),
              tooltip: tr('pages.follow.view.tooltip_44ce7ae9'),
            ),
            StaticPopupMenuButton(
              icon: const Icon(Icons.more_vert),
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => nav.open(RouteId.blackListPage),
                  child: Row(
                    spacing: 10,
                    mainAxisSize: .min,
                    children: [
                      const Icon(Icons.block, size: 19),
                      Text(tr('pages.follow.view.text_abe022e5')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
          ]
        : null,
  );

  Widget _childPage([MemberTagItemModel? item]) => FollowChildPage(
    key: ValueKey(item?.tagid),
    parent: _followController,
    children: _children,
    mid: _followController.mid,
    tagid: item?.tagid,
  );

  Widget _buildBody(LoadingState<List<MemberTagItemModel>> loadingState) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ViewSafeArea(
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              controller: _followController.tabController,
              tabs: response.map((item) {
                int? count = item.count;
                if (BiliUtils.isCustomFollowTag(item.tagid)) {
                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onLongPress: () {
                      Feedback.forLongPress(context);
                      _onHandleTag(item);
                    },
                    onSecondaryTap: PlatformUtils.isMobile
                        ? null
                        : () => _onHandleTag(item),
                    child: Tab(
                      child: Row(
                        children: [
                          Text(
                            '${item.name}${count != null ? '($count)' : ''} ',
                          ),
                          const Icon(Icons.menu, size: 18),
                        ],
                      ),
                    ),
                  );
                }
                return Tab(
                  text: '${item.name}${count != null ? '($count)' : ''}',
                );
              }).toList(),
              onTap: (value) {
                if (!_followController.tabController!.indexIsChanging) {
                  final item = response[value];
                  _children[item.tagid]?.animateToTop();
                }
              },
            ),
          ),
          Expanded(
            child: tabBarView(
              controller: _followController.tabController,
              children: response.map(_childPage).toList(),
            ),
          ),
        ],
      ),
      Failure() => _childPage(),
    };
  }

  void _onHandleTag(MemberTagItemModel item) {
    showAppDialog(
      context: context,
      builder: (dialog) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          DialogOption(
            onPressed: () {
              finishRoute(dialog);
              String tagName = item.name!;
              showConfirmDialog(
                context: context,
                title: Text(tr('pages.follow.view.text_9064f48f')),
                content: TextFormField(
                  autofocus: true,
                  initialValue: tagName,
                  onChanged: (value) => tagName = value,
                  inputFormatters: [LengthLimitingTextInputFormatter(16)],
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                ),
                onConfirm: () {
                  if (tagName.isNotEmpty) {
                    _followController.onUpdateTag(item, tagName);
                  }
                },
              );
            },
            child: Text(
              tr('pages.follow.view.text_88f4625e'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          DialogOption(
            onPressed: () {
              finishRoute(dialog);
              showConfirmDialog(
                context: context,
                title: Text(tr('pages.follow.view.text_7605c1d8')),
                content: Text(tr('pages.follow.view.text_cff3d2ca')),
                onConfirm: () => _followController.onDelTag(item),
              );
            },
            child: Text(
              tr('pages.follow.view.text_7605c1d8'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
