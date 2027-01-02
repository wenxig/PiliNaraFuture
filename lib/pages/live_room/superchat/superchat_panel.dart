import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/design/debounced_input.dart';
import 'package:pilinarafuture/features/live/presentation/superchat_card.dart';
import 'package:pilinarafuture/models/common/super_chat_time_type.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';

class SuperChatPanel extends StatefulWidget {
  const SuperChatPanel({
    super.key,
    required this.controller,
  });

  final LiveRoomController controller;

  @override
  State<SuperChatPanel> createState() => _SuperChatPanelState();
}

class _SuperChatPanelState extends DebouncedInputState<SuperChatPanel, bool>
    with AutomaticKeepAliveClientMixin {
  @override
  Duration get duration => const Duration(milliseconds: 300);

  late final persistentSC =
      widget.controller.superChatType == SuperChatType.persist;
  late final SuperChatTimeType superChatTimeType =
      widget.controller.superChatTimeType;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SignalBuilder(
      builder: (_) => ListView.separated(
        key: const PageStorageKey(_SuperChatPanelState),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        physics: platformClampingPhysics,
        itemCount: widget.controller.superChatMsg.length,
        findItemIndexCallback: (key) {
          final index = widget.controller.superChatMsg.indexWhere(
            (i) => i.id == (key as ValueKey<int>).value,
          );
          // Return item index directly - no need to multiply by 2.
          return index == -1 ? null : index;
        },
        itemBuilder: (context, index) {
          final item = widget.controller.superChatMsg[index];
          return SuperChatCard(
            key: ValueKey(item.id),
            item: item,
            onRemove: () => schedule(true),
            persistentSC: persistentSC,
            superChatTimeType: superChatTimeType,
            onReport: () => widget.controller.reportSC(context, item),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(height: 8),
      ),
    );
  }

  @override
  void onValueChanged(value) => widget.controller.clearSC();

  @override
  bool get wantKeepAlive => true;
}
