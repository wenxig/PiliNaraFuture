import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/shell/presentation/home_panes.dart';
import 'package:pilinarafuture/features/shell/presentation/home_tabs.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _List implements RefreshTarget {
  int refreshes = 0;
  int scrolls = 0;
  @override
  Future<void> showRefresh() async {
    refreshes++;
  }

  @override
  Future<void> animateToTop() async {
    scrolls++;
  }

  @override
  void toTopAndRefresh() {
    refreshes++;
    scrolls++;
  }

  @override
  void toTopOrRefresh() {
    scrolls++;
  }
}

class _Pane extends StatefulWidget {
  const _Pane({required super.key, required this.tab, required this.actions});
  final HomeTabType tab;
  final RefreshTarget actions;
  @override
  State<_Pane> createState() => _PaneState();
}

class _PaneState extends State<_Pane> with HomePaneBinding {
  @override
  HomePane get homePane => (widget.tab, widget.actions);
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('home', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  testWidgets(
    'a retained pane follows the nearest host, key and target, and respects a newer occupant',
    (t) async {
      final key = GlobalKey<_PaneState>();
      final first = TabChildren<HomeTabType, RefreshTarget>();
      final second = TabChildren<HomeTabType, RefreshTarget>();
      final initial = _List(), next = _List();
      Widget pane([HomeTabType tab = HomeTabType.hot, RefreshTarget? target]) =>
          _Pane(key: key, tab: tab, actions: target ?? initial);
      Widget host(
        TabChildren<HomeTabType, RefreshTarget> slots, {
        bool preview = false,
        HomeTabType tab = HomeTabType.hot,
        RefreshTarget? target,
      }) => HomePanes(
        targets: slots,
        select: (type) => type == HomeTabType.rank,
        preview: preview,
        child: pane(tab, target),
      );
      await t.pumpWidget(pane());
      final state = key.currentState!;
      expect(state.selectHomeTab(.rank), isFalse);
      await t.pumpWidget(host(first));
      expect(key.currentState, same(state));
      expect(first[.hot], same(initial));
      expect(state.selectHomeTab(.rank), isTrue);
      expect(state.selectHomeTab(.live), isFalse);
      await t.pumpWidget(host(second, preview: true));
      expect(first.mounted, isEmpty);
      expect(second[.hot], same(initial));
      expect(state.homePreview, isTrue);
      await t.pumpWidget(host(second, tab: .cinema));
      expect(second[.hot], isNull);
      expect(second[.cinema], same(initial));
      expect(state.homePreview, isFalse);
      await t.pumpWidget(host(second, tab: .cinema, target: next));
      expect(second[.cinema], same(next));
      second.attach(.cinema, initial);
      await t.pumpWidget(
        host(second, tab: .cinema, target: next, preview: true),
      );
      expect(second[.cinema], same(initial));
      final replacement = _List();
      await t.pumpWidget(host(first, tab: .cinema, target: replacement));
      expect(second[.cinema], same(initial));
      expect(first[.cinema], same(replacement));
      await t.pumpWidget(pane());
      expect(key.currentState, same(state));
      expect(second[.cinema], same(initial));
      expect(state.selectHomeTab(.rank), isFalse);
      await t.pumpWidget(host(first));
      await t.pumpWidget(const SizedBox());
      expect(first.mounted, isEmpty);
    },
  );

  test(
    'nested refresh resolves only mounted local tabs, even during overlap',
    () async {
      final selected = <HomeTabType>[];
      final home = HomeController(
        const TestVSync(),
        initial: 'rank',
        selected: selected.add,
        load: () async => null,
      )..start();
      final first = RankController(const TestVSync())..start();
      final other = RankController(const TestVSync())..start();
      addTearDown(home.dispose);
      addTearDown(first.dispose);
      addTearDown(other.dispose);
      final a = _List(), b = _List(), c = _List();
      home.panes.attach(HomeTabType.rank, first);
      final unmount = first.panes.attach(RankType.all, a);
      other.panes.attach(RankType.all, b);
      await home.showRefresh();
      expect(a.refreshes, 1);
      first.panes.attach(RankType.all, c);
      unmount();
      home.toTopAndRefresh();
      expect(a.scrolls, 0);
      expect(b.refreshes, 0);
      expect(c.scrolls, 1);
      expect(c.refreshes, 1);
      await other.animateToTop();
      expect(b.scrolls, 1);
      home
        ..select(HomeTabType.hot, animate: false)
        ..select(HomeTabType.hot, animate: false);
      expect(selected, [HomeTabType.hot]);
      await home.showRefresh();
      expect(c.refreshes, 1);
    },
  );
  test('disabled or disposed suggestion reads cannot put text back', () async {
    final jobs = <Completer<String?>>[];
    var now = Duration.zero;
    final model = HomeController(
      const TestVSync(),
      initial: null,
      selected: (_) {},
      now: () => now,
      load: () {
        final job = Completer<String?>();
        jobs.add(job);
        return job.future;
      },
    )..start();
    await model.checkSuggestion();
    expect(jobs, hasLength(1));
    await prefs.write(K.enableSearchWord.to(false));
    await Future<void>.delayed(Duration.zero);
    await prefs.write(K.enableSearchWord.to(true));
    await Future<void>.delayed(Duration.zero);
    expect(jobs, hasLength(2));
    jobs.last.complete('new');
    jobs.first.complete('old');
    await Future<void>.delayed(Duration.zero);
    expect(model.defaultSearch.value, 'new');
    now = const Duration(minutes: 5);
    final last = model.checkSuggestion();
    model.dispose();
    jobs.last.complete('late');
    await last;
    expect(model.defaultSearch.value, 'new');
  });
}
