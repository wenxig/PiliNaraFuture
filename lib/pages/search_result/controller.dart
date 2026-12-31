import 'dart:async';

import 'package:get/get.dart';

import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/state/signals.dart';

class SearchResultController extends GetxController {
  SearchResultController(this.keyword);
  String keyword;

  final count = ListSignal(List.filled(SearchType.actives.length, -1));

  final _reselect = StreamController<int>.broadcast(sync: true);
  Stream<int> get reselected => _reselect.stream;

  void reselect(int index) {
    if (!_reselect.isClosed) _reselect.add(index);
  }

  @override
  void onClose() {
    _reselect.close();
    super.onClose();
  }
}
