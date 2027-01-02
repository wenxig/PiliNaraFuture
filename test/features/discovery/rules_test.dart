import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/discovery/data/decoder.dart';
import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';

import 'fixtures.dart';

void main() {
  final rules = VideoRules(videoPolicy);
  final decode = FeedDecoder(rules);
  test('web applies global blocks before followed exemption and respects allow & hidden precedence', () {
    final cards = decode.web([
      webCard(10, mid: '1', followed: true),
      webCard(11, mid: '2', title: 'SPAM'),
      webCard(12, mid: 3),
      webCard(13, mid: 4),
      webCard(14, mid: 3, title: 'spam', followed: true),
      webCard(15, creator: 'BLOCKED name'),
      webCard(16, title: 'spam'),
      webCard(17)..['goto'] = 'live',
      webCard(18)..['id'] = '18',
    ]);
    expect(cards.map((e) => e.aid), [11, 14, 18]);
  });
  test('like thresholds include the boundary, absent stats and nonpositive durations keep original semantics', () {
    final row = video(9);
    expect(rules.acceptsVideo(row), isTrue);
    row.stat.like = 4;
    expect(rules.acceptsVideo(row), isFalse);
    row.stat.like = null;
    row.stat.view = 99;
    expect(rules.acceptsVideo(row), isFalse);
    row.stat.view = null;
    row.duration = 29;
    expect(rules.acceptsVideo(row), isFalse);
    row.duration = 0;
    expect(rules.acceptsVideo(row), isTrue);
  });
  test('app skips ads and non-navigable targets, accepts numeric strings and missing param with a valid aid', () {
    final clips = decode.app([
      null,
      appCard(11, mid: '1')..['rcmd_reason'] = '已关注',
      appCard(12, mid: '2')..['can_play'] = 0,
      appCard(13, mid: '9')..['can_play'] = 0,
      appCard(14)..['ad_info'] = <String, dynamic>{},
      appCard(15, target: 'ad_web_s'),
      appCard(16, target: 'bangumi')..remove('param'),
      appCard(17, target: 'picture'),
      appCard(18, mid: '23')
        ..remove('param')
        ..['can_play'] = '1',
      appCard(19)
        ..['args'] = {'tname': 'hide', 'up_id': 90}
        ..['rcmd_reason'] = '已关注',
      appCard(20)
        ..['param'] = '20'
        ..['title'] = 'SPAM'
        ..['rcmd_reason'] = '新关注',
    ]);
    expect(clips.map((e) => e.aid), [12, 18, 20]);
    expect(clips[1].owner.mid, 23);
    expect(clips[1].param, 18);
    expect(clips.last.isFollowed, isTrue);
  });
  test('zone-only, full rank, related and search have different scopes', () {
    final rows = [
      webCard(11, mid: 1),
      webCard(12, zone: 'hide'),
      webCard(13, mid: 2, zone: 'hide'),
      webCard(14, title: 'spam', followed: true),
    ];
    final popular = decode.popular({'list': rows}, full: false);
    expect(popular.list.map((e) => e.aid), [11, 13, 14]);
    expect(popular.rawCount, 4);
    expect(popular.noMore, isFalse);
    expect(
      (decode.ranking(rows, full: true).single as RankedVideo).item.aid,
      13,
    );
    expect(decode.related(rows, full: false)!.map((e) => e.aid), [12, 13, 14]);
    expect(decode.related(rows, full: true)!.map((e) => e.aid), [12, 13]);
    expect(decode.related(null, full: false), isNull);
    expect(rules.acceptsSearch(1, 'ok'), isTrue);
    expect(rules.acceptsSearch(2, 'spam'), isTrue);
    expect(rules.acceptsSearch(4, 'ok'), isFalse);
    expect(rules.acceptsSearch(null, 'spam'), isFalse);
  });
  test('a fully filtered page keeps the raw server continuation signal', () {
    final more = decode.popular({
      'list': [webCard(1)],
    }, full: true);
    expect(more.list, isEmpty);
    expect(more.noMore, isFalse);
    expect(more.rawCount, 1);
    expect(decode.popular({'list': <Object?>[]}, full: true).noMore, isTrue);
    expect(
      decode.popular({
        'list': [webCard(9)],
        'no_more': true,
      }, full: true).noMore,
      isTrue,
    );
  });
}
