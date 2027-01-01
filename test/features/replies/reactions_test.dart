import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/reactions.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

void main() {
  test(
    'toggle, swap, and duplicate receipt use a single counter transition',
    () {
      final row = ReplyInfo(like: Int64(29));
      expect(row.reaction, ReplyReaction.neutral);
      row.setReaction(row.reaction.toggle(.like));
      expect(row.like, Int64(30));
      row.setReaction(.like);
      expect(row.like, Int64(30));
      row.setReaction(row.reaction.toggle(.dislike));
      expect(row.replyControl.action, Int64.TWO);
      expect(row.like, Int64(29));
      row.setReaction(row.reaction.toggle(.dislike));
      expect(row.reaction, ReplyReaction.neutral);
      expect(row.like, Int64(29));
      row.setReaction(.dislike);
      row.setReaction(row.reaction.toggle(.like));
      expect(row.like, Int64(30));
      row.setReaction(row.reaction.toggle(.like));
      expect(row.reaction, ReplyReaction.neutral);
      expect(row.like, Int64(29));
    },
  );
  test('a broken count is bounded and the full thread is part of the key', () {
    final row = ReplyInfo(id: Int64(300), type: Int64.ONE, oid: Int64(92));
    row.ensureReplyControl().action = Int64.ONE;
    row.setReaction(.neutral);
    expect(row.like, Int64.ZERO);
    final target = row.target;
    row.oid = Int64(91);
    expect(row.target, isNot(target));
    row
      ..oid = target.oid
      ..type = Int64(11);
    expect(row.target, isNot(target));
  });
}
