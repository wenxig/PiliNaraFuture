import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/picker.dart';

class _Results extends ComposerResults<List<String>, String> {
  final reads = <(String, int)>[];
  final old = Completer<LoadingState<List<String>>>();
  @override
  Future<LoadingState<List<String>>> customGetData() async {
    reads.add((keyword, page));
    if (keyword == 'old') return old.future;
    return Success(['$keyword/$page']);
  }
}

void main() {
  test(
    'a draft invalidates a late response and never mixes pagination terms',
    () async {
      final results = _Results()..start();
      await results.pageRead.pending;
      final old = results.search('old');
      results.edit('new');
      await results.onLoadMore();
      expect(results.reads, [('', 1), ('old', 1)]);
      await results.search('new');
      results.old.complete(const Success(['obsolete']));
      await old;
      expect(results.loadingState.value.data, ['new/1']);
      await results.onLoadMore();
      expect(results.reads.last, ('new', 2));
      results.dispose();
    },
  );

  testWidgets(
    'clear cancels a queued search, and a single typed result closes only the picker',
    (tester) async {
      final results = _Results()..start();
      addTearDown(results.dispose);
      List<int>? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showComposerPicker<List<int>>(
                    context,
                    offset: 0,
                    builder: (scroll) => ComposerPicker(
                      results: results,
                      hint: 'Find',
                      scrollController: scroll,
                      child: ListView(
                        controller: scroll,
                        children: [
                          Builder(
                            builder: (sheet) => TextButton(
                              onPressed: () => finishRoute(sheet, [42]),
                              child: const Text('choose'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'partial');
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byIcon(Icons.clear), findsOneWidget);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump(const Duration(milliseconds: 400));
      expect(results.reads, [('', 1), ('', 1)]);
      await tester.tap(find.text('choose'));
      await tester.pumpAndSettle();
      expect(selected, [42]);
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
