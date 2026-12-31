import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/pages/common/search/common_search_page.dart';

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

void main() {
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
