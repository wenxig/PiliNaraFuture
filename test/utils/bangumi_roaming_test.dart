import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/bangumi_roaming.dart';

void main() {
  test('regional endpoints retain the configured host and path prefix', () {
    const origin = 'https://example.org/proxy';
    expect(
      BangumiRoaming.appEndpoint(origin, area: 'th').toString(),
      '$origin/intl/gateway/v2/ogv/playurl',
    );
    final tw = BangumiRoaming.appEndpoint(origin)!;
    expect(tw.toString(), '$origin/pgc/player/api/playurl');
    expect(
      BangumiRoaming.endpoint(tw.toString()).toString(),
      '$origin/pgc/player/web/playurl',
    );
    for (final invalid in [
      'http://example.org',
      'https://user@example.org',
      'https://example.org?extra=1',
      'https://example.org/#fragment',
    ]) {
      expect(BangumiRoaming.appEndpoint(invalid), isNull);
    }
  });

  test('only a blocking area panel triggers regional fallback', () {
    for (final blocked in [true, false]) {
      expect(
        BangumiRoaming.hasAreaLimitPanel([
          {
            'name': 'AreaLimitPanel',
            'config': {'is_block': blocked},
          },
        ]),
        blocked,
      );
    }
    expect(BangumiRoaming.isRegionRestricted(null, '該地區無法播放'), isTrue);
    expect(BangumiRoaming.isRegionRestricted(null, '需要登录'), isFalse);
  });
}
