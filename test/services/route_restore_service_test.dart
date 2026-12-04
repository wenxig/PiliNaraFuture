import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';

void main() {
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
