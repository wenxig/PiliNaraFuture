import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<void> showLocalDanmakuSenders(
  BuildContext context, {
  DanmakuRules? store,
}) {
  final rules = store ?? danmakuRules;
  final updating = <String>{};
  return showAppDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, redraw) {
        final senders = rules.local;
        return AlertDialog(
          title: Text(tr('danmaku.block.localTitle')),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('danmaku.block.localNote')),
                const SizedBox(height: 12),
                if (senders.isEmpty)
                  Text(tr('danmaku.block.empty'))
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: senders.length,
                      itemBuilder: (_, index) {
                        final sender = senders[index];
                        return ListTile(
                          key: ValueKey(sender),
                          contentPadding: EdgeInsets.zero,
                          title: Text(sender),
                          trailing: TextButton(
                            onPressed: updating.contains(sender)
                                ? null
                                : () async {
                                    if (!updating.add(sender)) return;
                                    redraw(() {});
                                    await saveLocalChange(
                                      () => rules.unblockLocal(sender),
                                    );
                                    updating.remove(sender);
                                    if (context.mounted) redraw(() {});
                                  },
                            child: Text(tr('danmaku.block.undo')),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(context),
              child: Text(tr('order.done')),
            ),
          ],
        );
      },
    ),
  );
}
