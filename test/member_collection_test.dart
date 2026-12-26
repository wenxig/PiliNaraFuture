import 'dart:async';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/models_new/space/space/collection_top_simple.dart';
import 'package:pilinarafuture/common/widgets/dynamic_sliver_app_bar/dynamic_sliver_app_bar.dart';
import 'package:pilinarafuture/models_new/space/space/top.dart';
import 'package:pilinarafuture/pages/member/collection/header.dart';
import 'package:pilinarafuture/pages/member/collection/view.dart';

class _Images extends Fake implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => const Stream.empty();
}

const _url =
    'https://www.bilibili.com/h5/mall/digital-card/home?act_id=11&window_params=%7B%22card_type_id%22%3A1%7D';

Map<String, dynamic> _card(int i) => {
  'cover': 'https://i0.hdslb.com/$i.png',
  'title': {'title': '卡片$i', 'sub_title': 'CD.0000$i'},
  'extra': {'detail_jump_url': '$_url&index=$i', 'owned': 3, 'total': 9},
};

CollectionArgs _args({int count = 3, ValueChanged<int>? selected}) =>
    CollectionArgs(
      mid: 123,
      isOwner: false,
      initialPage: 1,
      onSelected: selected ?? (_) {},
      collection: CollectionTopSimple.fromJson({
        'top': {'result': List.generate(count, _card)},
        'preference': {'order_type': 1, 'collection_public': true},
      }),
    );

void main() {
  setUpAll(() => CachedNetworkImageProvider.defaultCacheManager = _Images());
  test('malformed or hidden entries do not discard adjacent covers or H5 parameters', () {
    final page = CollectionPage.fromJson({
      'result': [
        null,
        {},
        {'item': 1},
        _card(1),
        {
          ..._card(2),
          'extra': {'hidden': true},
        },
        {
          ..._card(3),
          'extra': {
            'detail_jump_url': 'https://www.bilibili.com.example.org/h5',
          },
          'item': {
            'animation': {
              'animation_video_urls': ['https://example.org/c.mp4'],
              'is_silence': false,
              'height': 1800,
              'location': '0-0-1200-1200',
            },
          },
        },
      ],
      'page': {'last_id': 9, 'last_type': 2, 'has_more': true},
      'total': 22,
    });
    expect(page.items.map((e) => e.title), ['卡片1', '卡片3']);
    expect(page.items.first.detailUrl, '$_url&index=1');
    expect(page.items.last.detailUrl, isNull);
    expect(page.items.last.hasSound, isTrue);
    expect(page.items.last.dy, closeTo(-1 / 3, .001));
    expect(page.next, (id: 9, type: 2));
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'horizontal paging, cancel and release only from the top, reduced=$reduced',
      (t) async {
        final pager = PageController();
        addTearDown(pager.dispose);
        var opens = 0;
        var top = true;
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: CollectionPull(
                  atTop: () => top,
                  onOpen: () => opens++,
                  height: 240,
                  child: CustomScrollView(
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      DynamicSliverAppBar.medium(
                        title: const Text('member'),
                        flexibleSpace: CollectionHeader(
                          images: _args().collection.images,
                          controller: pager,
                          onOpen: () => opens++,
                          height: 240,
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 1100)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        const start = Offset(560, 110);
        await t.dragFrom(start, const Offset(-490, 65));
        await t.pumpAndSettle();
        expect(pager.page, 1);
        expect(opens, 0);
        final drag = await t.startGesture(start);
        await drag.moveBy(const Offset(0, 110));
        await t.pump();
        expect(find.text('松手进入收藏馆'), findsOneWidget);
        expect(
          t.getSize(find.byType(PageView)).height,
          reduced ? 240 : greaterThan(328),
        );
        await drag.moveBy(const Offset(0, -80));
        await drag.up();
        await t.pumpAndSettle();
        expect(opens, 0);
        final cancel = await t.startGesture(start);
        await cancel.moveBy(const Offset(0, 115));
        await t.pump();
        await cancel.cancel();
        await t.pumpAndSettle();
        expect(opens, 0);
        expect(t.getSize(find.byType(PageView)).height, 240);
        top = false;
        await t.dragFrom(start, const Offset(0, 120));
        await t.pumpAndSettle();
        expect(opens, 0);
        top = true;
        await t.dragFrom(start, const Offset(0, 120));
        await t.pumpAndSettle();
        expect(opens, 1);
        await t.tap(find.text('收藏馆'));
        expect(opens, 2);
      },
    );
  }

  testWidgets(
    'gallery sync, late shop response, gifts empty and exact card H5 links',
    (t) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final delayed = Completer<CollectionPage>();
      final selections = <int>[];
      final links = <String>[];
      final calls = <bool>[];
      await t.pumpWidget(
        MaterialApp(
          home: CollectionHall(
            args: _args(selected: selections.add),
            openDetail: links.add,
            load:
                ({
                  required mid,
                  required orderType,
                  required gifts,
                  cursor,
                }) async {
                  calls.add(gifts);
                  return gifts
                      ? CollectionPage.fromJson({'total': 0})
                      : delayed.future;
                },
          ),
        ),
      );
      await t.pump();
      await t.tap(find.text('卡片1'));
      expect(links.single, '$_url&index=1');
      await t.drag(find.byType(PageView), const Offset(-180, 0));
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      expect(selections.last, 2);
      await t.tap(find.text('活动赠礼'));
      await t.pumpAndSettle();
      delayed.complete(
        CollectionPage.fromJson({
          'result': [_card(4)],
          'total': 1,
        }),
      );
      await t.pumpAndSettle();
      expect(find.text('暂未收录活动赠礼收藏'), findsOneWidget);
      expect(find.text('卡片4'), findsNothing);
      await t.tap(find.text('商城专属'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('卡片4'));
      await t.pumpAndSettle();
      final scroll = t
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!;
      final previous = scroll.offset;
      await t.tap(find.text('卡片4'));
      final navigator = Navigator.of(t.element(find.byType(CollectionHall)))
        ..push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('H5')),
          ),
        );
      await t.pumpAndSettle();
      navigator.pop();
      await t.pumpAndSettle();
      expect(scroll.offset, previous);
      expect(t.widget<PageView>(find.byType(PageView)).controller!.page, 2);
      expect(links.last, '$_url&index=4');
      expect(calls, [false, true]);
    },
  );

  testWidgets('a private gallery does not reveal stale items', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: CollectionHall(
          args: _args(count: 0),
          load:
              ({
                required mid,
                required orderType,
                required gifts,
                cursor,
              }) async => CollectionPage.fromJson({
                'collection_public': false,
                'result': [_card(5)],
              }),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('收藏馆未公开'), findsOneWidget);
    expect(find.text('卡片5'), findsNothing);
  });

  testWidgets('pagination retries the same cursor and stops at the last page', (
    t,
  ) async {
    final cursors = <CollectionCursor?>[];
    await t.pumpWidget(
      MaterialApp(
        home: CollectionHall(
          args: _args(count: 0),
          load:
              ({
                required mid,
                required orderType,
                required gifts,
                cursor,
              }) async {
                cursors.add(cursor);
                if (cursors.length == 2) throw Exception();
                return CollectionPage.fromJson({
                  'total': 2,
                  'result': [_card(cursor == null ? 1 : 2)],
                  'page': {
                    'has_more': cursor == null,
                    'last_id': 4,
                    'last_type': 1,
                  },
                });
              },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('加载失败，点击重试'));
    await t.pumpAndSettle();
    expect(cursors, [null, (id: 4, type: 1), (id: 4, type: 1)]);
    expect(find.text('卡片1'), findsOneWidget);
    expect(find.text('卡片2'), findsOneWidget);
  });

  testWidgets(
    'narrow, wide, theme and large text changes keep gallery selection',
    (t) async {
      addTearDown(() => t.binding.setSurfaceSize(null));
      final args = _args();
      for (final width in [320.0, 1000.0, 390.0]) {
        await t.binding.setSurfaceSize(Size(width, 900));
        await t.pumpWidget(
          MaterialApp(
            theme: width == 1000 ? ThemeData.dark() : ThemeData.light(),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: const TextScaler.linear(1.8),
              ),
              child: CollectionHall(
                args: args,
                load:
                    ({
                      required mid,
                      required orderType,
                      required gifts,
                      cursor,
                    }) async => CollectionPage.fromJson({
                      'result': [_card(7)],
                    }),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(
          t.widget<PageView>(find.byType(PageView)).controller!.page,
          closeTo(1, .01),
        );
      }
    },
  );
}
