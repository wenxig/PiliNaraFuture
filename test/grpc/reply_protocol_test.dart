import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';

void main() {
  test('父评论用户与热评信息使用字段 18、19，并保留超过 JS 安全范围的编号', () {
    // 独立的 wire 数据，避免读写双方同时使用错误的字段号仍然通过。
    const bytes = [
      0x92,
      0x01,
      12,
      8,
      0x81,
      0x80,
      0x80,
      0x80,
      0x80,
      0x80,
      0x80,
      0x10,
      18,
      1,
      65,
      0x9a,
      0x01,
      8,
      10,
      1,
      66,
      16,
      2,
      26,
      1,
      67,
    ];
    final reply = ReplyInfo.fromBuffer(bytes);
    expect(reply.parentReplyMember.mid.toString(), '9007199254740993');
    expect(reply.parentReplyMember.name, 'A');
    expect(reply.hotInfo.arcTitle, 'B');
    expect(reply.hotInfo.opinionIdx, 2);
    expect(reply.hotInfo.fromText, 'C');
    expect(reply.writeToBuffer(), bytes);
  });

  test('热点卡片与问答、折叠卡片互斥，保留三个独立的 64 位编号', () {
    final id = Int64.parseInt('9007199254740993');
    final card = MixedCard(
      type: MixedCard_Type.Hotspot,
      hotspot: HotspotCard(rpid: id, oid: id + 1, hotspotId: id + 2),
    );
    final bytes = card.writeToBuffer();
    expect(bytes.take(3), [8, 3, 0x32]);
    final decoded = MixedCard.fromBuffer(bytes);
    expect(decoded.whichItem(), MixedCard_Item.hotspot);
    expect(decoded.hotspot.rpid, id);
    expect(decoded.hotspot.oid, id + 1);
    expect(decoded.hotspot.hotspotId, id + 2);
    decoded.fold = FoldCard();
    expect(decoded.hasHotspot(), isFalse);
    expect(decoded.writeToBuffer(), [8, 3, 0x2a, 0]);
    decoded.question = QuestionCard();
    expect(decoded.hasFold(), isFalse);
    expect(decoded.writeToBuffer(), [8, 3, 0x22, 0]);
  });
}
