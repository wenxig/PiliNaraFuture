import 'package:collection/collection.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';
import 'package:pilinarafuture/pages/live_dm_block/controller.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LiveDmBlockPage extends StatefulWidget {
  const LiveDmBlockPage({super.key});

  @override
  State<LiveDmBlockPage> createState() => _LiveDmBlockPageState();
}

class _LiveDmBlockPageState extends State<LiveDmBlockPage> {
  final _controller = Get.put(
    LiveDmBlockController(),
    tag: Utils.generateRandomString(8),
  );
  late EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    padding = MediaQuery.viewPaddingOf(context);
    Widget tabBar = TabBar(
      controller: _controller.tabController,
      tabs: [
        Tab(text: tr('pages.live_dm_block.view.text_1f7f0db9')),
        Tab(text: tr('pages.live_dm_block.view.text_0d0e1a86')),
      ],
    );

    Widget view = tabBarView(
      hitTestBehavior: .translucent,
      controller: _controller.tabController,
      children: [
        KeepAliveWrapper(
          child: SignalBuilder(
            builder: (_) => _buildKeyword(_controller.keywordList),
          ),
        ),
        KeepAliveWrapper(
          child: SignalBuilder(
            builder: (_) => _buildKeyword(_controller.shieldUserList),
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

  Widget _buildKeyword(List list) {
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
        children: list.mapIndexed((i, e) {
          return SearchText(
            text: e is ShieldUserList ? e.uname : e as String,
            onTap: (value) => showConfirmDialog(
              context: context,
              title: Text(tr('pages.live_dm_block.view.text_657597d8')),
              onConfirm: () => _controller.onRemove(i, e),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _addShieldKeyword() {
    bool isKeyword = _controller.tabController.index == 0;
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
          _controller.addShieldKeyword(isKeyword, value);
        }
      },
    );
  }
}
