import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/router/app_pages.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_input.dart';

void main() {
  test('every page is registered and every public address round trips', () {
    expect(pageFactories.keys, unorderedEquals(RouteId.values));
    for (final id in RouteId.values) {
      if (id.sessionOnly) {
        expect(locationOf(RouteInput(id)), isNull);
        expect(
          () => parseLocation(Uri.parse(id.pattern)),
          throwsFormatException,
        );
        continue;
      }
      final url =
          id.pattern
              .replaceAll('[bvid]', 'BV17x411w7KC')
              .replaceAll(RegExp(r'\[\w+\]'), '42') +
          (id == RouteId.searchResult ? '?q=a' : '');
      final input = parseLocation(Uri.parse(url));
      expect(input.id, id, reason: url);
      expect(locationOf(input).toString(), url);
    }
  });
  test('generated targets follow file names', () {
    expect(Targets.member(mid: 42).toString(), '/space/42');
    expect(Targets.memberSearch(mid: 42).toString(), '/space/42/search');
    expect(parseLocation(Uri.parse('/live/search')).id, RouteId.liveSearch);
  });
  test('search, aliases, untrusted IDs and duplicates', () {
    const word = '测试/ +&%#';
    final uri = locationOf(
      const RouteInput(
        RouteId.searchResult,
        params: {'keyword': word, 'tag': 'secret'},
        arguments: {'initIndex': 4},
      ),
    )!;
    expect(parseLocation(uri).params, {'keyword': word});
    expect(uri.queryParameters['tab'], 'bili_user');
    expect(
      locationOf(parseLocation(Uri.parse('/member?mid=42'))).toString(),
      '/space/42',
    );
    for (final bad in [
      '/space/-1',
      '/space/0',
      '/space/12%2F3',
      '/videoV',
      '/video/BV1000000000',
      '/search/results?q=x&q=y',
      '/live/0',
    ]) {
      expect(
        () => parseLocation(Uri.parse(bad)),
        throwsFormatException,
        reason: bad,
      );
    }
  });
  test('video timestamps, episodes and comments retain identity', () {
    for (final url in [
      '/video/BV17x411w7KC?p=2&t=90.125&comment_root_id=123',
      '/bangumi/play/ep123',
      '/cheese/play/ss42',
      '/opus/987654321098765432',
    ]) {
      expect(locationOf(parseLocation(Uri.parse(url))).toString(), url);
    }
  });
  testWidgets(
    'root delegate keeps page arguments, results and back/forward separate',
    (tester) async {
      final router = AppNavigation(
        builder: (input) => Scaffold(body: Text(input.id.name)),
      );
      router.observers = [
        GetObserver(null, Get.routing),
        RouteParametersObserver(),
      ];
      await tester.pumpWidget(
        GetMaterialApp.router(
          routerDelegate: router,
          routeInformationParser: const AddressParser(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('root'), findsOneWidget);
      final pending = router.open<bool>(
        RouteId.searchResult,
        parameters: {'keyword': 'A&B'},
        arguments: {'initIndex': 4},
      );
      await tester.pumpAndSettle();
      final search = router.currentConfiguration;
      expect(Get.arguments['initIndex'], 4);
      router.open<void>(RouteId.member, parameters: {'mid': '42'});
      await tester.pumpAndSettle();
      final space = router.currentConfiguration;
      expect(Get.parameters['mid'], '42');
      await router.setNewRoutePath(search);
      router.notifyListeners();
      await tester.pumpAndSettle();
      expect(Get.parameters['keyword'], 'A&B');
      await router.setNewRoutePath(space);
      router.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('member'), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();
      Get.back(result: true);
      await tester.pumpAndSettle();
      expect(await pending, true);
      expect(router.currentConfiguration.uri.path, '/');
    },
  );
}
