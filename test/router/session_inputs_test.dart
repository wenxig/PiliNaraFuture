import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/pages/webview/view.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/bar-setting/page.dart';
import 'package:pilinarafuture/routes/_session/dlna/page.dart';
import 'package:pilinarafuture/routes/_session/follow-search/page.dart';
import 'package:pilinarafuture/routes/_session/webview/page.dart';
import 'package:pilinarafuture/settings/bar_order.dart';
import 'package:pilinarafuture/settings/settings.dart';

void main() {
  test('browser sessions capture their own URL, UA and navigation choices', () {
    final params = {'url': 'https://example.org/a', 'uaType': 'pc'};
    final options = {'inApp': true, 'off': true};
    final first = webview(
      RouteInput(RouteId.webview, params: params, arguments: options),
    );
    params
      ..clear()
      ..['url'] = 'https://example.org/b';
    options.clear();
    final second = webview(RouteInput(RouteId.webview, params: params));
    expect(first.standalone, isTrue);
    expect(first.url, 'https://example.org/a');
    expect(first.uaType, 'pc');
    expect(first.inApp && first.off, isTrue);
    expect(second.url, 'https://example.org/b');
    expect(second.uaType, isNull);
    expect(second.inApp || second.off, isFalse);
    expect(
      const WebviewPage(url: 'https://example.org/note').standalone,
      isFalse,
    );
  });
  test('cast targets and follow searches retain the original input', () {
    final cast = dlna(
      const RouteInput(
        RouteId.dlna,
        params: {'url': 'https://example.org/video', 'title': 'Example'},
      ),
    );
    final search = followSearch(
      const RouteInput(RouteId.followSearch, arguments: 456),
    );
    expect(cast.url, 'https://example.org/video');
    expect(cast.title, 'Example');
    expect(search.mid, 456);
  });
  test(
    'each reorder editor pairs its options with the matching settings key',
    () {
      for (final (layout, key) in [
        (BarLayout.tabs, K.tabBarSort),
        (BarLayout.navigation, K.navBarSort),
      ]) {
        final editor = barSetting(
          RouteInput(RouteId.barSetting, arguments: layout),
        );
        expect(editor.layout.setting, same(key));
        final indices = editor.layout.options.map((option) => option.index);
        expect(indices, isNotEmpty);
        expect(indices.toSet(), hasLength(indices.length));
      }
    },
  );
}
