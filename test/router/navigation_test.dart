import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/app/pages.dart';
import 'package:pilinarafuture/app/routing.dart' show configureNavigation;
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/pages/member/view.dart';
import 'package:pilinarafuture/pages/search_result/view.dart';
import 'package:pilinarafuture/pages/video/view.dart';
import 'package:pilinarafuture/router/history_scroll.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

Widget _noView(RouteInput _) => throw StateError('Headless navigation');

int visitNumber(AppNavigation router) {
  final state = router.currentConfiguration.state;
  return state is Map ? state['id'] as int : state as int;
}

void main() {
  testWidgets(
    'same routes on sibling navigators keep independent results and stacks',
    (tester) async {
      AppNavigation navigation(String name) => AppNavigation(
        builder: (input) => Text('$name-${input.id.name}'),
      )..observers = [];
      final left = navigation('left');
      final right = navigation('right');
      await tester.pumpWidget(
        MaterialApp(
          home: Row(
            children: [
              for (final navigation in [left, right])
                Expanded(
                  child: Router<RouteInformation>(routerDelegate: navigation),
                ),
            ],
          ),
        ),
      );
      final one = left.open<int>(RouteId.search);
      final two = right.open<int>(RouteId.search);
      await tester.pumpAndSettle();
      expect(find.text('left-search'), findsOneWidget);
      expect(find.text('right-search'), findsOneWidget);
      left.navigatorKey.currentState!.pop(1);
      await tester.pumpAndSettle();
      expect(await one, 1);
      expect(find.text('left-root'), findsOneWidget);
      expect(find.text('right-search'), findsOneWidget);
      right.navigatorKey.currentState!.pop(2);
      await tester.pumpAndSettle();
      expect(await two, 2);
      expect(find.text('right-root'), findsOneWidget);
    },
  );

  testWidgets('video back and home animate the destination with the player', (
    t,
  ) async {
    final router = AppNavigation(
      builder: (input) => Scaffold(body: Text(input.id.name)),
    );
    configureNavigation(router);
    await t.pumpWidget(
      MaterialApp.router(
        routerDelegate: router,
        routeInformationParser: const AddressParser(),
      ),
    );
    await t.pumpAndSettle();
    ModalRoute<dynamic> route(String name) =>
        ModalRoute.of(t.element(find.text(name)))!;
    final root = route('root');
    router.space(42);
    await t.pumpAndSettle();
    final member = route('member');
    expect(root.secondaryAnimation!.value, 1);
    router.navigatorKey.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(member.animation!.value, inExclusiveRange(0, 1));
    expect(
      root.secondaryAnimation!.value,
      closeTo(member.animation!.value, .001),
    );
    await t.pumpAndSettle();
    router.space(42);
    await t.pumpAndSettle();
    final restored = route('member');
    for (final home in [false, true]) {
      router.open<void>(
        RouteId.videoV,
        arguments: {'bvid': 'BV17x411w7KC', 'aid': 170001, 'cid': 1},
      );
      await t.pumpAndSettle();
      final player = route('videoV');
      expect(player.allowSnapshotting, isFalse);
      expect(restored.secondaryAnimation!.value, 1);
      if (home) {
        router.videoToHome();
      } else {
        router.navigatorKey.currentState!.pop();
      }
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final destination = home ? root : restored;
      expect(player.animation!.status, AnimationStatus.reverse);
      expect(
        destination.secondaryAnimation!.value,
        closeTo(player.animation!.value, 0.001),
        reason: home ? 'return home' : 'back',
      );
      expect(find.text('videoV'), findsOneWidget);
      await t.pumpAndSettle();
      expect(destination.isCurrent, isTrue);
      expect(find.text('videoV', skipOffstage: false), findsNothing);
    }
  });

  testWidgets('routes recheck reduced motion on push and pop', (t) async {
    final router = AppNavigation(
      builder: (input) => Scaffold(body: Text(input.id.name)),
    );
    configureNavigation(router);
    await t.pumpWidget(
      MaterialApp.router(
        routerDelegate: router,
        routeInformationParser: const AddressParser(),
      ),
    );
    await t.pumpAndSettle();
    final dispatcher = t.binding.platformDispatcher;
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    router.space(42);
    await t.pump();
    final route = ModalRoute.of(t.element(find.text('member')))!;
    expect(route.animation!.isCompleted, isTrue);
    dispatcher.clearAccessibilityFeaturesTestValue();
    expect(route.reverseTransitionDuration, greaterThan(Duration.zero));
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    router.navigatorKey.currentState!.pop();
    await t.pump();
    expect(find.text('member', skipOffstage: false), findsNothing);
    await t.pumpAndSettle();
  });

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
  test('search input ownership is per visit and never persists in the URL', () {
    final origin = SearchOrigin();
    for (final (index, type) in SearchType.actives.indexed) {
      origin.tab = index;
      final input = searchResults('A&B', origin: origin).input;
      final uri = locationOf(input)!;
      expect(uri.queryParameters, {
        'q': 'A&B',
        if (index > 0) 'tab': type.name,
      });
      final live = pageFactories[input.id]!(input) as SearchResultPage;
      expect(live.origin, same(origin));
      final cold =
          pageFactories[input.id]!(parseLocation(uri)) as SearchResultPage;
      expect(cold.origin, isNull);
      expect(cold.initialIndex, index);
    }
  });

  test(
    'cold search, space and playback use real factories without a source page',
    () {
      Widget page(String location) {
        final input = parseLocation(Uri.parse(location));
        return pageFactories[input.id]!(input);
      }

      final result =
          page('/search/results?q=A%26B&tab=bili_user') as SearchResultPage;
      expect(result.keyword, 'A&B');
      expect(result.initialIndex, 4);
      expect(result.origin, isNull);
      expect((page('/space/42') as MemberPage).mid, 42);
      final player = page('/video/BV17x411w7KC?cid=2&t=3') as VideoDetailPageV;
      expect(player.args['cid'], 2);
      expect(player.args['progress'], 3000);
    },
  );

  test(
    'late resource loads and disposed players cannot overwrite replay',
    () async {
      final pending = Completer<RouteInput>();
      final router = AppNavigation(
        builder: _noView,
        resolve: (input) => pending.future,
      );
      final root = router.currentConfiguration;
      final lateLoad = router.setNewRoutePath(
        RouteInformation(uri: Uri.parse('/opus/42')),
      );
      router.space(7);
      pending.complete(
        const RouteInput(RouteId.dynamicDetail, params: {'id': '42'}),
      );
      await lateLoad;
      expect(router.currentConfiguration.uri.path, '/space/7');
      await router.setNewRoutePath(root);
      final replay = AppNavigation(
        builder: _noView,
        resolve: (input) async => input,
      );
      final args = {'bvid': 'BV17x411w7KC', 'aid': 170001, 'cid': 1};
      replay.open<void>(RouteId.videoV, arguments: args);
      final saved = replay.currentConfiguration;
      final oldId = visitNumber(replay);
      await replay.setNewRoutePath(root);
      await replay.setNewRoutePath(saved);
      replay.videoChanged(oldId, args, aid: 170001, cid: 9);
      expect(replay.currentConfiguration.uri, saved.uri);
    },
  );

  test('51-bit video IDs survive web compilation and AV aliases', () {
    expect(IdUtils.av2bv(170001), 'BV17x411w7KC');
    expect(IdUtils.bv2av('BV17x411w7KC'), 170001);
    for (final aid in [
      1,
      170001,
      4294967297,
      123456789012345,
      IdUtils.MASK_CODE,
    ]) {
      expect(IdUtils.bv2av(IdUtils.av2bv(aid)), aid);
    }
    expect(
      locationOf(parseLocation(Uri.parse('/video/av170001?p=2'))).toString(),
      '/video/BV17x411w7KC?p=2',
    );
  });

  test('generated targets follow file names', () {
    final music = Targets.musicDetail(musicId: 'MA123456');
    expect(locationOf(parseLocation(music)), music);
    expect(parseLocation(music).params['musicId'], 'MA123456');
    expect(Targets.member(mid: 42).toString(), '/space/42');
    expect(Targets.memberSearch(mid: 42).toString(), '/space/42/search');
    expect(parseLocation(Uri.parse('/live/search')).id, RouteId.liveSearch);
  });
  test(
    'scoped pages retain IDs and search terms without private display data',
    () {
      for (final path in [
        '/fan?mid=42',
        '/follow?mid=42',
        '/space/42/search?q=A%26B&tab=dynamic',
        '/live/areas/3/8',
      ]) {
        expect(locationOf(parseLocation(Uri.parse(path))).toString(), path);
      }
      expect(
        locationOf(
          const RouteInput(
            RouteId.fan,
            arguments: {'mid': 42, 'name': 'private'},
          ),
        ).toString(),
        '/fan?mid=42',
      );
      expect(
        () => parseLocation(Uri.parse('/follow?mid=bad')),
        throwsFormatException,
      );
    },
  );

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
      '/video/av0',
      '/video/av2251799813685249',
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
  test('legacy defaults, progress precedence and large comment IDs', () {
    String canonical(String path) =>
        locationOf(parseLocation(Uri.parse(path))).toString();
    expect(
      canonical('/searchResult?keyword=A%26B&initIndex=4'),
      '/search/results?q=A%26B&tab=bili_user',
    );
    expect(canonical('/search/results?q=x&tab=unknown'), '/search/results?q=x');
    const video = '/video/BV17x411w7KC';
    expect(canonical('$video?dm_progress=1999&t=8'), '$video?t=0');
    expect(
      canonical('$video?start_progress=1234&dm_progress=1999&t=8'),
      '$video?t=1.234',
    );
    const longId = '$video?comment_root_id=987654321098765432';
    expect(canonical(longId), longId);
    final args =
        parseLocation(
              Uri.parse(
                '$longId&comment_secondary_id=987654321098765433',
              ),
            ).arguments
            as Map;
    expect(args['comment_root_id'].toString(), '987654321098765432');
    expect(args['comment_secondary_id'].toString(), '987654321098765433');
    expect(() => canonical('/bangumi%2Fplay/ep123'), throwsFormatException);
  });

  test('only the active visit can update playback and restored addresses', () {
    final router = AppNavigation(builder: _noView);
    final args = {'bvid': 'BV17x411w7KC', 'aid': 170001, 'cid': 1};
    router.open<void>(RouteId.videoV, arguments: args);
    final first = visitNumber(router);
    router.open<void>(
      RouteId.videoV,
      arguments: args,
      preventDuplicates: false,
    );
    final second = visitNumber(router);
    router.videoChanged(first, args, aid: 170001, cid: 2);
    expect(router.currentConfiguration.uri.queryParameters['cid'], '1');
    router.videoChanged(second, Map.of(args), aid: 170001, cid: 3);
    expect(router.currentConfiguration.uri.queryParameters['cid'], '3');
    router.videoChanged(second, args, aid: 170001, cid: 1);
    expect(router.currentConfiguration.uri.queryParameters['cid'], '1');
  });
  testWidgets(
    'forward rebuild restores only the saved tab after data arrives',
    (tester) async {
      final scroll = ScrollController();
      final ready = ValueNotifier(false);
      addTearDown(scroll.dispose);
      addTearDown(ready.dispose);
      late AppNavigation router;
      router = AppNavigation(
        builder: (input) {
          if (input.id != RouteId.searchResult) return const SizedBox();
          return ValueListenableBuilder<bool>(
            valueListenable: ready,
            builder: (context, loaded, _) => HistoryScroll(
              controller: scroll,
              ready: loaded,
              tab: 'bili_user',
              child: ListView.builder(
                controller: scroll,
                itemExtent: 50,
                itemCount: loaded ? 100 : 1,
                itemBuilder: (_, i) => Text('row $i'),
              ),
            ),
          );
        },
      )..observers = [];
      await tester.pumpWidget(
        MaterialApp.router(
          routerDelegate: router,
          routeInformationParser: const AddressParser(),
        ),
      );
      await tester.pumpAndSettle();
      final root = router.currentConfiguration;
      router.results('A&B', tab: 4);
      ready.value = true;
      await tester.pumpAndSettle();
      scroll.jumpTo(850);
      await tester.pumpAndSettle();
      final entry = router.currentConfiguration;
      expect((entry.state as Map)['offsets'], {'bili_user': 850.0});
      expect(entry.uri.queryParameters, {'q': 'A&B', 'tab': 'bili_user'});
      await router.setNewRoutePath(root);
      router.notifyListeners();
      await tester.pumpAndSettle();
      ready.value = false;
      await router.setNewRoutePath(entry);
      router.notifyListeners();
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      ready.value = true;
      await tester.pumpAndSettle();
      expect(scroll.offset, 850);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'root delegate keeps page arguments, results and back/forward separate',
    (tester) async {
      final router = AppNavigation(
        builder: (input) => Scaffold(
          body: Text(switch (input.id) {
            RouteId.searchResult =>
              'search ${input.params['keyword']} tab ${input.tab}',
            RouteId.member => 'member ${input.params['mid']}',
            _ => input.id.name,
          }),
        ),
      );
      configureNavigation(router);
      expect(router.onAddressChanged, isNotNull);
      await tester.pumpWidget(
        MaterialApp.router(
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
      expect(find.text('search A&B tab 4'), findsOneWidget);
      router.open<void>(RouteId.member, parameters: {'mid': '42'});
      await tester.pumpAndSettle();
      final space = router.currentConfiguration;
      expect(find.text('member 42'), findsOneWidget);
      expect(
        find.text('search A&B tab 4', skipOffstage: false),
        findsOneWidget,
      );
      await router.setNewRoutePath(search);
      router.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('search A&B tab 4'), findsOneWidget);
      await router.setNewRoutePath(space);
      router.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('member 42'), findsOneWidget);
      router.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      router.navigatorKey.currentState!.pop(true);
      await tester.pumpAndSettle();
      expect(await pending, true);
      expect(router.currentConfiguration.uri.path, '/');
    },
  );
}
