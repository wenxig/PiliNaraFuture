import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';

void main() {
  test('v2 keeps the saved orientation without changing public URLs', () {
    const uri = '/video/BV17x411w7KC?cid=2';
    expect(
      RouteRestoreService.decodeAddress(uri, isVertical: true),
      containsPair('isVertical', true),
    );
    expect(
      RouteRestoreService.decodeAddress(uri),
      containsPair('isVertical', false),
    );
  });

  test('v2 restores only whitelisted URIs', () {
    expect(RouteRestoreService.decodeAddress('/space/42'), {
      'route': '/member',
      'mid': '42',
    });
    expect(
      RouteRestoreService.decodeAddress(
        '/search/results?q=A%26B&tab=bili_user',
      ),
      {'route': '/searchResult', 'keyword': 'A&B', 'tab': 4},
    );
    expect(
      RouteRestoreService.decodeAddress('/video/BV17x411w7KC?cid=2'),
      containsPair('cid', 2),
    );
    expect(
      RouteRestoreService.decodeAddress('/bangumi/play/ep42'),
      containsPair('epId', 42),
    );
    expect(RouteRestoreService.decodeAddress('/favorites?tab=article'), {
      'route': '/fav',
      'tab': 3,
    });
    for (final value in [
      '/whisper',
      '/settings',
      '/space/-1',
      'https://example.org/history',
    ]) {
      expect(RouteRestoreService.decodeAddress(value), isNull);
    }
  });
  test('captures the identifiers used to reopen a video', () {
    final page = RouteRestoreService.snapshot(
      const RouteSettings(
        name: '/videoV',
        arguments: {'aid': 1, 'cid': 2, 'videoType': VideoType.pgc, 'epId': 3},
      ),
    );
    expect(page, containsPair('aid', 1));
    expect(page, containsPair('cid', 2));
    expect(page, containsPair('type', 'pgc'));
    expect(page, containsPair('epId', 3));
  });

  test('omits local files and account-specific routes', () {
    expect(
      RouteRestoreService.snapshot(
        const RouteSettings(
          name: '/videoV',
          arguments: {'aid': 1, 'cid': 2, 'sourceType': SourceType.file},
        ),
      ),
      isNull,
    );
    expect(
      RouteRestoreService.snapshot(const RouteSettings(name: '/whisperDetail')),
      isNull,
    );
  });

  test('handles both URL and GetX named-route parameters', () {
    expect(
      RouteRestoreService.snapshot(const RouteSettings(name: '/member?mid=41')),
      {'route': '/member', 'mid': '41'},
    );
    expect(
      RouteRestoreService.snapshot(
        const RouteSettings(name: '/searchResult'),
        parameters: {'keyword': '测试/搜索'},
      ),
      {'route': '/searchResult', 'keyword': '测试/搜索', 'tab': 0},
    );
  });
}
