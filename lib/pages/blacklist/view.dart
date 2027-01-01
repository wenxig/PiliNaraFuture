import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/dialog/export_import.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart';
import 'package:pilinarafuture/common/widgets/sliver_wrap.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/models_new/blacklist/list.dart';
import 'package:pilinarafuture/pages/blacklist/controller.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

enum _BlockType implements EnumWithLabel {
  local('blacklist.mode.local'),
  online('blacklist.mode.online');

  final String _localeKey;

  @override
  String get label => tr(_localeKey);

  _BlockType(this._localeKey);
}

class BlackListPage extends StatefulWidget {
  const BlackListPage({super.key});

  @override
  State<BlackListPage> createState() => _BlackListPageState();
}

class _BlackListPageState extends State<BlackListPage>
    with SingleTickerProviderStateMixin, ModelOwner {
  late final TabController _tabController;
  late final _blackListController = own(BlackListController());
  late EdgeInsets padding;

  @override
  void initState() {
    super.initState();
    _tabController = AppTabController(
      length: _BlockType.values.length,
      vsync: this,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.blacklist.view.text_abe022e5'))),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: _BlockType.values.map((e) => Tab(text: e.label)).toList(),
          ),
          Expanded(
            child: tabBarView(
              controller: _tabController,
              children: _BlockType.values
                  .map(
                    (e) => switch (e) {
                      _BlockType.local => _local,
                      _BlockType.online => _online,
                    },
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget get _online {
    return refreshIndicator(
      onRefresh: _blackListController.onRefresh,
      child: CustomScrollView(
        key: const PageStorageKey(_BlockType.online),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ViewSliverSafeArea(
            sliver: LoadView.sliver(
              source: _blackListController.loadingState,
              builder: (_, state) => _buildBody(state),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onAddMid(String mid) async {
    if (mid.isEmpty) return;
    int intMid;
    try {
      intMid = int.parse(mid);
    } catch (e) {
      SmartDialog.showToast(e.toString());
      return;
    }
    if (!await saveLocalChange(() => people.block(intMid))) return;
    if (!mounted) return;
    SmartDialog.showToast(tr('pages.blacklist.view.showtoast_e04041df'));
    setState(() {});
  }

  void _showAddMidDialog() {
    var text = '';
    showConfirmDialog(
      context: context,
      title: Text(tr('pages.blacklist.view.text_50808ea5')),
      content: Builder(
        builder: (dialog) => TextField(
          autofocus: true,
          textInputAction: .done,
          keyboardType: .number,
          onChanged: (value) => text = value,
          onSubmitted: (value) {
            text = value;
            finishRoute(dialog, true);
          },
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: tr('pages.blacklist.view.labeltext_f77523a8'),
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      onConfirm: () => _onAddMid(text),
    );
  }

  void _showImportExportDialog() {
    showImportExportDialog<List>(
      context,
      title: tr('pages.blacklist.view.title_174ec5a4'),
      localFileName: () => 'blackMids',
      onExport: () => Utils.jsonEncoder.convert(people.blocked.toList()),
      onImport: (json) {
        final mids = Set<int>.from(json);
        people.mergeBlocked(mids);
        setState(() {});
      },
    );
  }

  Widget get _local {
    final ids = people.blocked.toList(growable: false);
    return ScaffoldLayout(
      fab: Padding(
        padding: .only(
          right: kFloatingActionButtonMargin + padding.right,
          bottom: kFloatingActionButtonMargin + padding.bottom,
        ),
        child: Column(
          spacing: kFloatingActionButtonMargin,
          mainAxisSize: .min,
          children: [
            FloatingActionButton(
              tooltip: tr('pages.blacklist.view.tooltip_1e875ae1'),
              onPressed: _showImportExportDialog,
              child: const Icon(Icons.swap_vert, size: 26),
            ),
            FloatingActionButton(
              tooltip: tr('pages.blacklist.view.tooltip_7a8a11ea'),
              onPressed: _showAddMidDialog,
              child: const Icon(Icons.add),
            ),
          ],
        ),
      ),
      body: CustomScrollView(
        key: const PageStorageKey(_BlockType.local),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ViewSliverSafeArea(
            bottom: 180,
            sliver: SliverPadding(
              padding: const .fromLTRB(12, 12, 12, 0),
              sliver: SliverFixedWrap(
                spacing: 8,
                runSpacing: 8,
                mainAxisExtent: 30,
                delegate: SliverChildBuilderDelegate(
                  addAutomaticKeepAlives: false,
                  addRepaintBoundaries: false,
                  childCount: ids.length,
                  (context, index) {
                    final mid = ids[index];
                    return SearchText(
                      text: mid.toString(),
                      onTap: nav.space,
                      onLongPress: (_) => showConfirmDialog(
                        context: context,
                        title: Text(tr('pages.blacklist.view.text_571deb26')),
                        onConfirm: () {
                          people.unblock(mid);
                          setState(() {});
                        },
                      ),
                      height: 1,
                      maxLines: 1,
                      fontSize: 14,
                      overflow: .ellipsis,
                      padding: const .fromLTRB(11, 8, 11, 0),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(LoadingState<List<BlackListItem>?> loadingState) {
    late final style = TextStyle(color: Theme.of(context).colorScheme.outline);
    return switch (loadingState) {
      Loading() => const SliverPrototypeExtentList(
        prototypeItem: MsgFeedTopSkeleton(),
        delegate: SliverSingleChildDelegate(
          count: 12,
          child: MsgFeedTopSkeleton(),
        ),
      ),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverList.builder(
                itemCount: response.length,
                itemBuilder: (BuildContext context, int index) {
                  if (index == response.length - 1) {
                    _blackListController.onLoadMore();
                  }
                  final item = response[index];
                  return ListTile(
                    visualDensity: .standard,
                    onTap: () => nav.space(item.mid),
                    leading: PendantAvatar(
                      item.face,
                      size: 45,
                      mid: item.mid,
                    ),
                    title: Text(
                      item.uname!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      tr('pages.blacklist.view.text_9c1718eb', [
                        DateFormatUtils.format(
                          item.mtime,
                          format: DateFormatUtils.longFormatDs,
                        ),
                      ]),
                      maxLines: 1,
                      style: style,
                      overflow: TextOverflow.ellipsis,
                    ),
                    dense: true,
                    trailing: TextButton(
                      onPressed: () async {
                        final removed = await _blackListController.onRemove(
                          context,
                          item.uname,
                          item.mid,
                        );
                        if (mounted && removed) {
                          setState(() {});
                        }
                      },
                      child: Text(tr('pages.blacklist.view.text_6135d415')),
                    ),
                  );
                },
              )
            : HttpError(onReload: _blackListController.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _blackListController.onReload,
      ),
    };
  }
}
