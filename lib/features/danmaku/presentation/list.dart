import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/danmaku_badge.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/presentation/actions.dart';
import 'package:pilinarafuture/features/danmaku/presentation/like_control.dart';
import 'package:pilinarafuture/utils/utils.dart';

Widget? danmakuList(List<DanmakuItem<DanmakuExtra>> items) {
  if (items.isEmpty) return null;
  return SliverList.builder(
    itemCount: items.length,
    itemBuilder: (_, index) => _DanmakuRow(items[index]),
  );
}

final class _DanmakuRow extends StatelessWidget {
  const _DanmakuRow(this.item);
  final DanmakuItem<DanmakuExtra> item;

  @override
  Widget build(BuildContext context) {
    final extra = item.content.extra;
    if (extra is! DanmakuBadge) return _row(context, extra);
    return ValueListenableBuilder(
      valueListenable: extra.details,
      builder: (context, _, _) => _row(context, extra),
    );
  }

  Widget _row(BuildContext context, DanmakuExtra? extra) {
    final content = item.content;
    if (extra is VideoDanmaku && extra.recalled) return const SizedBox.shrink();
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      onLongPress: () => Utils.copyText(content.text),
      title: Text(content.text, style: const TextStyle(fontSize: 14)),
      trailing: extra is! VideoDanmaku
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DanmakuLikeControl(
                  item: extra,
                  offset: const Offset(24.5, 1.5),
                  button: (icon, tap) =>
                      iconButton(onPressed: tap, icon: Icon(icon)),
                ),
                if (content.selfSend)
                  iconButton(
                    onPressed: () => DanmakuActions.recall(item, extra),
                    icon: const Icon(CustomIcons.player_dm_tip_recall),
                  )
                else
                  iconButton(
                    onPressed: () =>
                        DanmakuActions.report(context, extra: extra),
                    icon: const Icon(CustomIcons.player_dm_tip_back),
                  ),
              ],
            ),
    );
  }
}
