import 'dart:async';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/features/search/presentation/results_sliver.dart';
import 'package:pilinarafuture/grpc/bilibili/app/interfaces/v1.pb.dart'
    show Arc, SearchArchiveReply;
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/live/live_search/data.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/pages/member_search/child/controller.dart';

class _Results extends SearchResults<List<String>, String> {
  final reads = <(String, int)>[];
  final lateResult = Completer<LoadingState<List<String>>>();

  @override
  Future<LoadingState<List<String>>> customGetData() async {
    reads.add((keyword, page));
    if (keyword == '慢') return lateResult.future;
    return Success(['$keyword-$page']);
  }
}

class _Page extends StatefulWidget {
  const _Page(this.results);
  final _Results results;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends CommonSearchPageState<_Page, List<String>, String> {
  @override
  late final _Results controller = own(widget.results);

  @override
  Widget buildList(List<String> list) =>
      SliverToBoxAdapter(child: Text(list.join(',')));
}

class _Rows extends SearchResults<List<int>, int> {
  int loads = 0;
  @override
  Future<LoadingState<List<int>>> customGetData() async => const Success([]);
  @override
  Future<void> onLoadMore() async {
    loads++;
  }
}

void main() {
  test('each search tab owns its own row and total types', () {
    final live = LiveSearchData.fromJson({
      'room': {
        'total_room': 5,
        'list': [
          {'roomid': 90},
        ],
      },
      'user': {
        'total_user': 7,
        'list': [
          {'uid': '72'},
        ],
      },
    });
    final rooms = LiveRoomResults();
    final hosts = LiveUserResults();
    final videos = MemberArchiveResults('10');
    final posts = MemberDynamicResults('10');
    addTearDown(rooms.dispose);
    addTearDown(hosts.dispose);
    addTearDown(videos.dispose);
    addTearDown(posts.dispose);
    rooms.applyPage(true, Success(live));
    hosts.applyPage(true, Success(live));
    expect(rooms.loadingState.value.data!.single.roomid, 90);
    expect(hosts.loadingState.value.data!.single.uid, 72);
    expect(rooms.total.value, 5);
    expect(hosts.total.value, 7);
    final arc = Arc();
    videos.applyPage(
      true,
      Success(SearchArchiveReply(archives: [arc], total: Int64.ONE)),
    );
    posts.applyPage(
      true,
      Success(DynamicsDataModel.fromJson({'has_more': false, 'total': '8'})),
    );
    expect(videos.loadingState.value.data!.single, same(arc));
    expect(videos.total.value, 1);
    expect(videos.isEnd, isTrue);
    expect(posts.isEnd, isTrue);
    expect(posts.total.value, 8);
  });

  testWidgets(
    'a typed search list asks for the next page only when the final row appears',
    (tester) async {
      final results = _Rows();
      addTearDown(results.dispose);
      results.applyPage(true, Success(List.generate(80, (index) => index)));
      await tester.pumpWidget(
        MaterialApp(
          home: CustomScrollView(
            controller: results.scrollController,
            slivers: [
              searchResultsSliver(
                model: results,
                loading: () => const SliverToBoxAdapter(),
                rows: (count, row) => SliverFixedExtentList.builder(
                  itemExtent: 100,
                  itemCount: count,
                  itemBuilder: (_, index) => Text(row(index).toString()),
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('0'), findsOneWidget);
      expect(results.loads, 0);
      results.scrollController.jumpTo(
        results.scrollController.position.maxScrollExtent,
      );
      await tester.pump();
      expect(find.text('79'), findsOneWidget);
      expect(results.loads, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'typing a draft does not change paging or retry; clearing cancels pending requests',
    (tester) async {
      final results = _Results();
      await tester.pumpWidget(MaterialApp(home: _Page(results)));
      await tester.pump();
      expect(results.reads, isEmpty);
      await tester.enterText(find.byType(TextField), '已提交');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.enterText(find.byType(TextField), '新草稿');
      await results.onLoadMore();
      await tester.pump();
      expect(find.text('已提交-1,已提交-2'), findsOneWidget);
      await results.onReload();
      expect(results.reads, [('已提交', 1), ('已提交', 2), ('已提交', 1)]);
      await tester.enterText(find.byType(TextField), '慢');
      await tester.tap(find.byIcon(Icons.search_outlined));
      await tester.pump();
      expect(results.isLoading, isTrue);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      results.lateResult.complete(const Success(['旧结果']));
      await tester.pump();
      expect(results.loadingState.value, isA<Loading>());
      expect(results.isLoading, isFalse);
      await results.onLoadMore();
      expect(results.reads.length, 4);
      await tester.pumpWidget(const SizedBox());
      expect(results.disposed, isTrue);
    },
  );
  test(
    'an intentionally empty search can page and expires on replacement',
    () async {
      final results = _Results()..start();
      addTearDown(results.dispose);
      final first = results.search('慢');
      await results.search('');
      results.lateResult.complete(const Success(['late']));
      await first;
      await results.onLoadMore();
      expect(results.reads, [('慢', 1), ('', 1), ('', 2)]);
      expect(results.loadingState.value.data, ['-1', '-2']);
    },
  );
}
