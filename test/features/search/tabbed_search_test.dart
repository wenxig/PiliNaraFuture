import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/features/search/presentation/tabbed_search.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Section extends SearchResults<List<String>, String> {
  _Section(this.name);
  final String name;
  final queries = <String>[];
  final old = Completer<LoadingState<List<String>>>();
  @override
  Future<LoadingState<List<String>>> customGetData() async {
    queries.add(keyword);
    if (keyword == 'old') return old.future;
    return Success([keyword]);
  }

  @override
  List<String> getDataList(List<String> response) {
    total.value = response.length;
    return response;
  }
}

void main() {
  late Directory temp;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('tabbed-search');
    Hive.init(temp.path);
    localBoxes.setting = await Hive.openBox('setting');
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'a search can reverse mid-exit without sharing controllers ($reduced)',
      (tester) async {
        final sections = [_Section('one'), _Section('two')];
        final reports = <(String, int)>[];
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: TabbedSearch<_Section>(
                create: () => sections,
                initialIndex: 1,
                initialKeyword: 'old',
                placeholder: const Text('empty'),
                onLocation: (_, query, tab) => reports.add((query, tab)),
                label: (model, count) => '${model.name} $count',
                body: (model) => ListView(
                  controller: model.scrollController,
                  children: [Text('body ${model.name}')],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('body two'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 35));
        if (reduced) expect(find.byType(TabBar), findsNothing);
        await tester.enterText(find.byType(TextField), 'new');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        for (final section in sections) {
          expect(section.queries, ['old', 'new']);
          section.old.complete(const Success(['old', 'late']));
        }
        await tester.pump();
        expect(find.text('one 1'), findsOneWidget);
        expect(find.text('two 1'), findsOneWidget);
        expect(find.byType(TabBar), findsOneWidget);
        await tester.tap(find.text('one 1'));
        await tester.pumpAndSettle();
        expect(reports, [('', 1), ('new', 1), ('new', 0)]);
        await tester.pumpWidget(const SizedBox());
        expect(sections.every((m) => m.disposed), isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
