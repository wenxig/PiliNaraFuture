import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/people/presentation/space_navigation.dart';
import 'package:pilinarafuture/models_new/space/space/season.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/pages/member_pgc/controller.dart';

void main() {
  const author = [
    SpaceTab2(param: 'home'),
    SpaceTab2(
      param: 'contribute',
      items: [
        SpaceTab2Item(param: 'video'),
        SpaceTab2Item(param: 'series', seriesId: 3),
        SpaceTab2Item(param: 'opus'),
      ],
    ),
    SpaceTab2(param: 'shop'),
    SpaceTab2(param: 'favorite'),
    SpaceTab2(),
  ];

  testWidgets(
    'a home card can target an unmounted post tab without mutating the response',
    (tester) async {
      final page = SpaceNavigation(const TestVSync());
      addTearDown(page.dispose);
      page.setSections(
        author,
        collectionsTitle: 'Collections',
        showShop: false,
      );
      expect(page.sections.map((e) => e.param), [
        'home',
        'contribute',
        'favorite',
      ]);
      expect(page.select('contribute', contribution: 'opus'), isTrue);
      await tester.pumpAndSettle();
      expect(page.primary!.index, 1);
      expect(page.currentPost!.param, 'opus');
      page.setSections(author.reversed, collectionsTitle: 'Collections');
      expect(page.sections[page.primary!.index].param, 'contribute');
      expect(page.posts.where((e) => e.param == 'ugcSeason'), hasLength(1));
      expect(page.currentPost!.param, 'opus');
      expect(author[1].items, hasLength(3));
      expect(page.select('coinArchive'), isFalse);
    },
  );
  testWidgets(
    'default video alias, local preference and errors remain scoped to each space',
    (tester) async {
      final a = SpaceNavigation(const TestVSync())
        ..setSections(author, defaultTab: 'video');
      final b = SpaceNavigation(const TestVSync())
        ..setSections(author, defaultTab: 'video', preference: .favorite);
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      expect(a.primary!.index, 1);
      expect(b.primary!.index, 3);
      b.setSections(const []);
      expect(b.primary, isNull);
      expect(b.currentPost, isNull);
      expect(a.currentPost?.param, 'video');
      expect(b.select('home'), isFalse);
      a.setSections(author, hasHome: false);
      expect(a.primary!.index, 0);
    },
  );

  test(
    'seeded bangumi starts on the next page without borrowing the profile list',
    () {
      final seed = SpaceSeason.fromJson({'count': 0, 'item': <Object?>[]});
      final list = MemberBangumiCtr(mid: 1, seed: seed)..start();
      addTearDown(list.dispose);
      expect(list.page, 2);
      expect(list.isEnd, isTrue);
      expect(list.loadingState.value.data, isNot(same(seed.item)));
    },
  );
}
