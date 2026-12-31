import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class _Results extends ListPageModel<List<String>, String> {
  final first = Completer<LoadingState<List<String>>>();
  int calls = 0;
  @override
  Future<LoadingState<List<String>>> customGetData() async {
    if (++calls == 1) return first.future;
    return Success(['new-$page']);
  }
}

void main() {
  test(
    'a late response cannot overwrite a replacement or advance its page',
    () async {
      final results = _Results()..start();
      addTearDown(results.dispose);
      final pending = results.replaceQuery();
      await results.replaceQuery();
      results.first.complete(const Success(['old']));
      await pending;
      await results.onLoadMore();
      expect(results.loadingState.value.data, ['new-1', 'new-2']);
      expect(results.page, 3);
    },
  );
  test('a parsing failure permits retry', () async {
    final results = _Results()..start();
    addTearDown(results.dispose);
    final pending = results.onReload();
    results.first.completeError(const FormatException('bad response'));
    await pending;
    expect(results.isLoading, isFalse);
    expect(results.loadingState.value, isA<Failure>());
    await results.onReload();
    expect(results.loadingState.value.data, ['new-1']);
  });
}
