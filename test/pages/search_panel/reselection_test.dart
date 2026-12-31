import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/pages/search_result/controller.dart';

void main() {
  test('every tab reselection is delivered only to mounted panels', () async {
    final results = SearchResultController('test')..reselect(2);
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
      ..onClose()
      ..reselect(3);
    expect(await latePanel, [3]);
  });
}
