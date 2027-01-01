import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/danmaku_badge.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/presentation/actions.dart';

/// List and canvas menus share state, but keep their own hit geometry.
final class DanmakuLikeControl extends StatelessWidget {
  const DanmakuLikeControl({
    super.key,
    required this.item,
    required this.button,
    required this.offset,
    this.color,
  });
  final VideoDanmaku item;
  final Widget Function(IconData, Future<void> Function()) button;
  final Offset offset;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final extra = item;
    if (extra is! DanmakuBadge) return _build();
    return ValueListenableBuilder(
      valueListenable: extra.details,
      builder: (_, _, _) => _build(),
    );
  }

  Widget _build() => Stack(
    clipBehavior: Clip.none,
    children: [
      button(
        item.isLike
            ? CustomIcons.player_dm_tip_like_solid
            : CustomIcons.player_dm_tip_like,
        () => DanmakuActions.toggle(item),
      ),
      if (item.like > 0)
        Positioned(
          left: offset.dx,
          top: offset.dy,
          child: Text(
            item.like.toString(),
            style: TextStyle(fontSize: 10.5, letterSpacing: 0, color: color),
          ),
        ),
    ],
  );
}
