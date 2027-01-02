import 'package:pilinarafuture/presentation/page_model.dart';

abstract class LogController<R, T> extends ListPageModel<R, T> {
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  String get title;

  T get header;

  List<(int, String)> getFlexAndText(T item);
}
