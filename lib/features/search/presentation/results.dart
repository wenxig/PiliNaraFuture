import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

/// A null query is inactive. An explicitly submitted empty query is valid
/// for pickers that offer initial recommendations.
abstract class SearchResults<R, T> extends ListPageModel<R, T> {
  String? _submitted;
  String get keyword => _submitted!;
  final total = signal<int?>(null);

  Future<void> search(String text) {
    if (disposed) return Future.value();
    _submitted = text;
    total.value = null;
    scrollController.jumpToTop();
    return replaceQuery();
  }

  void clearQuery() {
    if (disposed || _submitted == null) return;
    pageRead.invalidate();
    _submitted = null;
    total.value = null;
    loadingState.value = LoadingState.loading();
  }

  @override
  Future<void> queryData([bool isRefresh = true]) =>
      _submitted == null ? Future.value() : super.queryData(isRefresh);

  @override
  void checkIsEnd(int length) {
    if (total.peek() case final count? when count > 0 && length >= count) {
      isEnd = true;
    }
  }
}
