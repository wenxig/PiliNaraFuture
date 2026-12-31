import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/sharing/presentation/poster.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';

SharePoster replyPoster({
  required ReplyInfo item,
  required ReplyShare share,
  required Widget Function(ReplyInfo reply, bool divider) row,
  Iterable<ReplyInfo>? chain,
}) {
  final replies = chain?.toList(growable: false);
  final first = replies?.firstOrNull ?? item;
  final Widget child;
  if (replies == null || replies.isEmpty) {
    child = row(item, false);
  } else {
    final hasRoot = first.parent.isZero;
    child = Column(
      children: [
        if (hasRoot) ...[
          row(first, false),
          Builder(
            builder: (context) => Divider(
              height: 20,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              thickness: 3.5,
            ),
          ),
        ],
        for (final reply in replies.skip(hasRoot ? 1 : 0)) row(reply, true),
      ],
    );
  }
  return SharePoster(
    label: tr('share.comment'),
    uri: share.link(
      type: first.type.toInt(),
      oid: first.oid.toString(),
      id: first.id.toString(),
      root: first.hasRoot() ? first.root.toString() : null,
    ),
    cover: share.cover,
    square: share.square,
    title: share.title,
    author: share.author,
    publishedAt: share.publishedAt,
    child: child,
  );
}
