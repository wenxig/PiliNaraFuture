import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';

void main() {
  test('two visits and each category keep independent counts', () {
    final a = SearchResultController('same')..start();
    final b = SearchResultController('same')..start();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    a
      ..publishCount(SearchType.all, 21)
      ..publishCount(SearchType.video, 200);
    b.publishCount(SearchType.all, 1);
    expect(a.countOf(SearchType.all), 21);
    expect(a.countOf(SearchType.video), 200);
    expect(b.countOf(SearchType.all), 1);
    expect(b.countOf(SearchType.video), -1);
    a
      ..dispose()
      ..publishCount(SearchType.all, 42);
    expect(a.countOf(SearchType.all), 21);
  });
  test('every tab reselection is delivered only to mounted panels', () async {
    final results = SearchResultController('test')
      ..start()
      ..reselect(2);
    final events = <int>[];
    final panel = results.reselected.listen(events.add);
    results
      ..reselect(2)
      ..reselect(2);
    expect(events, [2, 2]);
    await panel.cancel();
    results.reselect(1);
    expect(events, [2, 2]);
    final latePanel = results.reselected.toList();
    results
      ..reselect(3)
      ..dispose()
      ..reselect(3);
    expect(await latePanel, [3]);
  });
}
