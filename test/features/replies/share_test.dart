import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/dynamics/domain/share.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

void main() {
  test('video replies preserve part, root and exact secondary ID', () {
    const target = ReplyShare(video: true, part: 3);
    final link = Uri.parse(
      target.link(type: 1, oid: '14', id: '9223372036854775807', root: '123'),
    );
    expect(link.path, '/video/av14');
    expect(link.queryParameters, {
      'comment_on': '1',
      'comment_root_id': '123',
      'comment_secondary_id': '9223372036854775807',
      'p': '3',
    });
    final root = Uri.parse(
      const ReplyShare().link(type: 1, oid: '9', root: '10', id: '10'),
    );
    expect(root.queryParameters, {'comment_on': '1', 'comment_root_id': '10'});
  });
  test('nested entry addresses round trip exactly once', () {
    for (final address in [
      'https://music.bilibili.com/h5/music-detail?music_id=MA1&from=x%2By#details',
      'bilibili://pgc/season/ep/33',
      'bilibili://following/detail/22',
      'https://example.org/a?name=新年 / + &other=1',
    ]) {
      final uri = Uri.parse(
        ReplyShare(enterUri: address)
            .link(type: 14, oid: '9', id: '2', root: '1'),
      );
      expect(uri.path, '/detail/14/9/1/');
      expect(uri.queryParameters, {'anchor': '2', 'enterUri': address});
    }
    const empty = ReplyShare();
    expect(
      empty.link(type: 14, oid: '9', id: '2', root: '0'),
      'bilibili://comment/detail/14/9/2/',
    );
    expect(
      Uri.parse(empty.link(type: 17, oid: '9', id: '2'))
          .queryParameters['enterUri'],
      'bilibili://following/detail/9',
    );
  });
  test(
    'missing dynamic metadata links to its post instead of invalid media',
    () {
      for (final type in [
        'AV',
        'ARTICLE',
        'LIVE_RCMD',
        'PGC',
        'MEDIALIST',
        'UGC_SEASON',
        'DRAW',
      ]) {
        final item = DynamicItemModel.fromJson({
          'id_str': '111',
          'type': 'DYNAMIC_TYPE_$type',
        });
        expect(DynamicShare.from(item).url, 'bilibili://following/detail/111');
      }
      final video = DynamicItemModel.fromJson({
        'id_str': '111',
        'type': 'DYNAMIC_TYPE_AV',
        'basic': {'comment_id_str': '321'},
      });
      final target = DynamicShare.from(video);
      expect(target.url, 'bilibili://video/321');
      expect(target.playable, isTrue);
    },
  );
}
