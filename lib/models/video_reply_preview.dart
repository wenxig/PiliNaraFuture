import 'package:fixnum/fixnum.dart' show Int64;
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

class VideoReplyPreview {
  const VideoReplyPreview({required this.text, this.id, this.mid, this.author});

  final Int64? id;
  final Int64? mid;
  final String? author;
  final String text;

  // Web 动态有时只给出评论者的 UID 和截断的正文。UID 不能当作评论 ID。
  ReplyInfo? locate(Iterable<ReplyInfo> replies) {
    final body = text.trim();
    if (mid == null || body.isEmpty) return null;
    final prefix = body.replaceFirst(RegExp(r'(?:…+|\.{3})$'), '').trimRight();
    ReplyInfo? match;
    for (final reply in replies) {
      if (reply.mid != mid && reply.member.mid != mid) continue;
      final message = reply.content.message.trim();
      if (message != body &&
          !(prefix.isNotEmpty &&
              prefix != body &&
              message.startsWith(prefix))) {
        continue;
      }
      if (match != null && match.id != reply.id) return null;
      match = reply;
    }
    return match;
  }
}
