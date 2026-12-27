import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

/// 预览中先显示被回复的评论，返回原列表下标供删除操作使用。
List<int> previewReplyOrder(List<ReplyInfo> replies) {
  final byId = {
    for (final (i, reply) in replies.indexed)
      if (!reply.id.isZero) reply.id: i,
  };
  final visited = <int>{};
  final order = <int>[];
  void visit(int i) {
    if (!visited.add(i)) return;
    final parent = byId[replies[i].parent];
    if (parent != null) visit(parent);
    order.add(i);
  }

  for (var i = 0; i < replies.length; i++) {
    visit(i);
  }
  return order;
}
