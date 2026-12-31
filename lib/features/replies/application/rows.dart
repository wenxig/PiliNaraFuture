import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

/// Protobuf equality walks the whole message. Match the precise subject and
/// reply ID, preserving identity-only semantics for local rows without an ID.
int replyIndex(List<ReplyInfo> rows, ReplyInfo target) => rows.indexWhere(
  (row) =>
      identical(row, target) ||
      (!target.id.isZero &&
          row.id == target.id &&
          row.oid == target.oid &&
          row.type == target.type),
);

/// Menus outlive individual list rows. Use the original subject and walk
/// parent IDs in linear time even if a refresh reordered the replies.
List<ReplyInfo> replyChain(
  Iterable<ReplyInfo> rows,
  ReplyInfo item,
  ReplyInfo? root,
) {
  final lookup = {
    for (final row in rows)
      if (!row.id.isZero && row.oid == item.oid && row.type == item.type)
        row.id: row,
  }..remove(item.id);
  final chain = [item];
  while (!chain.last.parent.isZero) {
    final parent = lookup.remove(chain.last.parent);
    if (parent == null) break;
    chain.add(parent);
  }
  if (root != null &&
      root.oid == item.oid &&
      root.type == item.type &&
      root.id == item.root &&
      !root.id.isZero &&
      chain.last.id != root.id) {
    chain.add(root);
  }
  return chain.reversed.toList(growable: false);
}
