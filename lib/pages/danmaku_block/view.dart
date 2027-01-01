import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/export_import.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/features/danmaku/presentation/local_senders.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/dm_block_type.dart';
import 'package:pilinarafuture/models/user/danmaku_block.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/pages/danmaku_block/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/utils.dart';

class DanmakuBlockPage extends StatefulWidget {
  const DanmakuBlockPage({super.key, this.player});

  final PlPlayerController? player;

  @override
  State<DanmakuBlockPage> createState() => _DanmakuBlockPageState();
}

class _DanmakuBlockPageState extends State<DanmakuBlockPage>
    with SingleTickerProviderStateMixin, ModelOwner {
  late final DanmakuBlockController _controller;
  late final TabController _tabs;
  late EdgeInsets padding;

  @override
  void initState() {
    super.initState();
    _controller = own(DanmakuBlockController());
    _tabs = AppTabController(length: DmBlockType.values.length, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  void dispose() {
    _tabs.dispose();
    DanmakuOptions.saveFilterEnabled();
    if (_controller.hasLoadedRules) {
      final ruleFilter = RuleFilter.fromRuleTypeEntries(
        _controller.rules,
        onInvalid: (rule, trace) {
          final text = rule.filter;
          final label = text.length <= 40
              ? text
              : '${text.substring(0, 40)}...';
          SmartDialog.showToast(
            tr('models.user.danmaku_rule.showtoast_8b5ed1c4', [label]),
          );
          Utils.reportError('Invalid danmaku regular expression', trace);
        },
      );
      saveLocalChange(() => danmakuRules.replaceSynced(ruleFilter));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filterEnabled = DanmakuOptions.danmakuFilterEnabled;
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.danmaku_block.view.text_51e93b71')),
        actions: [
          IconButton(
            tooltip: tr('danmaku.block.localTitle'),
            icon: const Icon(Icons.person_off_outlined),
            onPressed: () => showLocalDanmakuSenders(context),
          ),
          IconButton(
            tooltip: tr('pages.danmaku_block.view.tooltip_1e875ae1'),
            icon: const Icon(Icons.import_export),
            onPressed: () {
              if (!_controller.ensureRulesLoaded()) return;
              showImportExportDialog<List<dynamic>>(
                context,
                title: tr('pages.danmaku_block.view.title_7a23b5ec'),
                onExport: () =>
                    Utils.jsonEncoder.convert(_controller.exportRules()),
                onImport: _controller.importDanmakuFilter,
                localFileName: () => 'danmaku_block',
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 12),
            child: Tooltip(
              message: tr('pages.danmaku_block.view.message_7b109fc7'),
              excludeFromSemantics: true,
              child: Semantics(
                label: tr('pages.danmaku_block.view.label_a1f7f01a'),
                child: Switch(
                  value: filterEnabled,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: EdgeInsets.zero,
                  onChanged: (value) => setState(() {
                    DanmakuOptions.danmakuFilterEnabled = value;
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            tabs: DmBlockType.values
                .map(
                  (e) => SignalBuilder(
                    builder: (_) => Tab(
                      text: _controller.hasLoadedRules
                          ? '${e.label}(${_controller.rules[e.index].length})'
                          : e.label,
                    ),
                  ),
                )
                .toList(),
          ),
          MotionSize(
            alignment: Alignment.topCenter,
            child: filterEnabled
                ? const SizedBox(width: double.infinity)
                : Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: theme.colorScheme.surfaceContainerHigh,
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.pause_circle_outline,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('pages.danmaku_block.view.text_4d294d33'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: tabBarView(
              controller: _tabs,
              children: DmBlockType.values
                  .map(
                    (e) => KeepAliveWrapper(
                      child: SignalBuilder(
                        builder: (_) => switch (_controller.syncState.value) {
                          Loading() => m3eLoading,
                          Failure(:final errMsg) => scrollErrorWidget(
                            errMsg: errMsg,
                            onReload: _controller.queryDanmakuFilter,
                          ),
                          Success() => tabViewBuilder(
                            e.index,
                            _controller.rules[e.index],
                          ),
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      fab: Padding(
        padding: .only(
          right: kFloatingActionButtonMargin + padding.right,
          bottom: kFloatingActionButtonMargin + padding.bottom,
        ),
        child: FloatingActionButton(
          tooltip: tr('pages.danmaku_block.view.tooltip_7a8a11ea'),
          onPressed: () => _showAddDialog(
            DmBlockType.values[_tabs.index],
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget tabViewBuilder(int tabIndex, List<SimpleRule> list) {
    if (list.isEmpty) {
      return scrollableError;
    }
    return ListView.builder(
      itemCount: list.length,
      padding: .only(bottom: padding.bottom + 100),
      itemBuilder: (context, itemIndex) {
        final SimpleRule item = list[itemIndex];
        final child = iconButton(
          iconSize: 20,
          tooltip: tr('pages.danmaku_block.view.tooltip_2f9daa82'),
          icon: const Icon(Icons.delete_outlined),
          onPressed: () => showConfirmDialog(
            context: context,
            title: Text(tr('pages.danmaku_block.view.text_657597d8')),
            onConfirm: () =>
                _controller.danmakuFilterDel(tabIndex, itemIndex, item.id),
          ),
        );
        return ListTile(
          title: Text(
            item.filter,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          trailing: tabIndex == 2
              ? child
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    iconButton(
                      iconSize: 20,
                      tooltip: tr('pages.danmaku_block.view.tooltip_05183656'),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _showAddDialog(
                        DmBlockType.values[_tabs.index],
                        initFilter: item.filter,
                        itemIndex: itemIndex,
                        itemId: item.id,
                      ),
                    ),
                    child,
                  ],
                ),
        );
      },
    );
  }

  void _showAddDialog(
    DmBlockType type, {
    String initFilter = '',
    int? itemIndex,
    int? itemId,
  }) {
    if (!_controller.ensureRulesLoaded()) return;
    assert((itemIndex == null) == (itemId == null));
    String filter = initFilter;
    final hintText = switch (type) {
      DmBlockType.keyword => tr('pages.danmaku_block.view.hinttext_ad59f8ba'),
      DmBlockType.regex => tr('pages.danmaku_block.view.hinttext_ecd1f5db'),
      DmBlockType.uid => tr('pages.danmaku_block.view.hinttext_c4ff9c17'),
    };
    final isUid = type == DmBlockType.uid;
    showAppDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr('pages.danmaku_block.view.text_30697ad2', [
            itemId != null
                ? tr('pages.danmaku_block.view.argument_05183656')
                : tr('pages.danmaku_block.view.argument_b9fa2ae8'),
            type.label,
          ]),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hintText),
            TextFormField(
              autofocus: true,
              initialValue: filter,
              onChanged: (value) => filter = value,
              keyboardType: isUid ? TextInputType.number : null,
              inputFormatters: isUid
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              tr('pages.danmaku_block.view.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            child: Text(tr('pages.danmaku_block.view.text_fac2a67a')),
            onPressed: () async {
              if (filter != initFilter) {
                Navigator.pop(context);
                if (itemId != null) {
                  await _controller.danmakuFilterDel(
                    type.index,
                    itemIndex!,
                    itemId,
                  );
                }
                await _controller.danmakuFilterAdd(
                  filter: filter,
                  type: type.index,
                );
              } else {
                SmartDialog.showToast(
                  tr('pages.danmaku_block.view.showtoast_d1ab55b3', [
                    filter.isEmpty
                        ? tr('pages.danmaku_block.view.argument_8f1ac1c9')
                        : tr('pages.danmaku_block.view.argument_a5086221'),
                  ]),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
