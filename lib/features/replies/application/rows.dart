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
