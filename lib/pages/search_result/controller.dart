import 'dart:async';

import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class SearchResultController extends ViewModel {
  SearchResultController(this.keyword);
  final String keyword;
  final _counts = {for (final type in SearchType.values) type: signal(-1)};
  int countOf(SearchType type) => _counts[type]!.value;
  void publishCount(SearchType type, int count) {
    if (!disposed) _counts[type]!.value = count;
  }

  final _reselect = StreamController<int>.broadcast(sync: true);
  Stream<int> get reselected => _reselect.stream;

  void reselect(int index) {
    if (!_reselect.isClosed) _reselect.add(index);
  }

  @override
  void release() {
    _reselect.close();
    super.release();
  }
}
