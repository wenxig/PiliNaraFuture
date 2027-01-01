import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/dynamics/application/post_statistics.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

void main() {
  test('already reflected likes and identical copies do not count twice', () {
    final source = DynamicStat(count: 5),
        fresh = DynamicStat(count: 6, status: true);
    final posts = PostStatistics();
    final one = posts.likes.attach('1', source, () {});
    final two = posts.likes.attach('1', fresh, () {});
    final other = posts.reposts.attach('1', DynamicStat(), () {});
    one.confirm((stat) => PostStatistics.setLiked(stat, true));
    expect(source.count, 6);
    expect(fresh.count, 6);
    expect(source.status, true);
    expect(other.model.count, isNull);
    other.confirm(PostStatistics.reposted);
    expect(other.model.count, 1);
    two.confirm((stat) => PostStatistics.setLiked(stat, false));
    expect(source.count, 5);
    expect(fresh.count, 5);
    one.detach();
    two.detach();
    other.detach();
  });
  test('incomplete counters never become negative', () {
    final stat = DynamicStat(status: true);
    PostStatistics.setLiked(stat, false);
    expect(stat.count, 0);
  });
  test('invalid comment metadata cannot produce a reply subject', () {
    Basic from(String id, int type) =>
        Basic.fromJson({'comment_id_str': id, 'comment_type': type});
    expect(from('abc', 2).replyInfo, isNull);
    expect(from('0', 2).replyInfo, isNull);
    expect(from('1', 0).replyInfo, isNull);
    expect(from('123', 11).replyInfo, (oid: 123, replyType: 11));
  });
}
