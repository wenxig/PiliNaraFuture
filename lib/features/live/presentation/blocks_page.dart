import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/features/live/presentation/blocks.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class LiveDmBlockPage extends StatefulWidget {
  const LiveDmBlockPage({super.key, required this.roomId, this.apply});

  final String roomId;
  final ApplyRoomBlocks? apply;

  @override
  State<LiveDmBlockPage> createState() => _LiveDmBlockPageState();
}

class _LiveDmBlockPageState extends State<LiveDmBlockPage>
    with SingleTickerProviderStateMixin, ModelOwner {
  late final RoomBlocks _rules;
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = AppTabController(length: 2, vsync: this);
    _rules = own(RoomBlocks(widget.roomId, apply: widget.apply));
    _feedback(_rules.ready);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _feedback(Future<Failure?> task) async {
    final error = await task;
    if (mounted) error?.toast();
  }

  late EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    padding = MediaQuery.viewPaddingOf(context);
    Widget tabBar = TabBar(
      controller: _tabs,
      tabs: [
        Tab(text: tr('pages.live_dm_block.view.text_1f7f0db9')),
        Tab(text: tr('pages.live_dm_block.view.text_0d0e1a86')),
      ],
    );

    Widget view = tabBarView(
      hitTestBehavior: .translucent,
      controller: _tabs,
      children: [
        KeepAliveWrapper(
          child: SignalBuilder(
            builder: (_) => _buildKeyword(_rules.terms),
          ),
        ),
        KeepAliveWrapper(
          child: SignalBuilder(
            builder: (_) => _buildKeyword(_rules.users),
          ),
        ),
      ],
    );

    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.live_dm_block.view.text_51e93b71'))),
      body: Padding(
        padding: .only(left: padding.left, right: padding.right),
        child: Column(
          children: [
            tabBar,
            Expanded(child: view),
          ],
        ),
      ),
      fab: Padding(
        padding: .only(
          right: kFloatingActionButtonMargin + padding.right,
          bottom: kFloatingActionButtonMargin + padding.bottom,
        ),
        child: FloatingActionButton(
          tooltip: tr('pages.live_dm_block.view.tooltip_7a8a11ea'),
          onPressed: _addShieldKeyword,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildKeyword(List<Object> list) {
    if (list.isEmpty) {
      return scrollableError;
    }
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 12,
        left: 12,
        right: 12,
        bottom: padding.bottom + 100,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: list.map((e) {
          return SearchText(
            text: e is ShieldUserList ? e.uname : e as String,
            onTap: (value) => showConfirmDialog(
              context: context,
              title: Text(tr('pages.live_dm_block.view.text_657597d8')),
              onConfirm: () => _feedback(
                e is ShieldUserList
                    ? _rules.user(e.uid, add: false)
                    : _rules.keyword(e as String, add: false),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _addShieldKeyword() {
    bool isKeyword = _tabs.index == 0;
    String value = '';
    showConfirmDialog(
      context: context,
      title: Text(
        tr('pages.live_dm_block.view.text_b2214692', [
          isKeyword
              ? tr('pages.live_dm_block.view.argument_1f7f0db9')
              : tr('pages.live_dm_block.view.argument_0d0e1a86'),
        ]),
      ),
      content: TextFormField(
        autofocus: true,
        initialValue: value,
        onChanged: (val) => value = val,
        decoration: isKeyword
            ? null
            : InputDecoration(
                hintText: tr('pages.live_dm_block.view.hinttext_f77523a8'),
              ),
        keyboardType: isKeyword ? null : TextInputType.number,
        inputFormatters: isKeyword
            ? null
            : [FilteringTextInputFormatter.digitsOnly],
      ),
      onConfirm: () {
        if (value.isNotEmpty) {
          _feedback(
            isKeyword
                ? _rules.keyword(value, add: true)
                : _rules.user(value, add: true),
          );
        }
      },
    );
  }
}
