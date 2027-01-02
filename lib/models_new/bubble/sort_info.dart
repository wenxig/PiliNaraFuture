import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/sort_item.dart';

class SortInfo {
  bool? showSort;
  List<SortItem>? sortItems;
  int? curSortType;

  SortInfo.fromJson(Map<String, dynamic> json)
    : showSort = json['show_sort'] as bool?,
      sortItems = json.objects('sort_items', SortItem.fromJson),
      curSortType = json['cur_sort_type'] as int?;
}
