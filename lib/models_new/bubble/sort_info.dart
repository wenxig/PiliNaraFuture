import 'package:pilinarafuture/models_new/bubble/sort_item.dart';

class SortInfo {
  bool? showSort;
  List<SortItem>? sortItems;
  int? curSortType;

  SortInfo.fromJson(Map<String, dynamic> json)
    : showSort = json['show_sort'] as bool?,
      sortItems = (json['sort_items'] as List<dynamic>?)
          ?.map((e) => SortItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      curSortType = json['cur_sort_type'] as int?;
}
