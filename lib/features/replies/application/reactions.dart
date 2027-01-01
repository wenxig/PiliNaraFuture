import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

typedef ReplyTarget = ({Int64 type, Int64 oid, Int64 id});

enum ReplyReaction {
  neutral,
  like,
  dislike;

  ReplyReaction toggle(ReplyReaction pressed) =>
      this == pressed ? neutral : pressed;
}

extension ReactionTarget on ReplyInfo {
  ReplyTarget get target => (type: type, oid: oid, id: id);

  ReplyReaction get reaction {
    final action = replyControl.action;
    if (action == Int64.ONE) return .like;
    if (action == Int64.TWO) return .dislike;
    return .neutral;
  }

  /// A negative vote replaces a positive one, so only transitions into or
  /// out of the positive state change the counter. Never underflow a stale 0.
  void setReaction(ReplyReaction next) {
    final before = reaction;
    if (before == next) return;
    if (next == .like) {
      like += Int64.ONE;
    } else if (before == .like && like > Int64.ZERO) {
      like -= Int64.ONE;
    }
    ensureReplyControl().action = switch (next) {
      .neutral => Int64.ZERO,
      .like => Int64.ONE,
      .dislike => Int64.TWO,
    };
  }
}
