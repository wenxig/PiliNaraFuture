import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/member/search_archive/slist.dart';
import 'package:pilinarafuture/models_new/member/search_archive/vlist.dart';

class SearchArchiveList {
  List<ListTag>? tags;
  List<VListItemModel>? vlist;

  SearchArchiveList.fromJson(Map<String, dynamic> json) {
    vlist = json.objects('vlist', VListItemModel.fromJson);
    tags = json.objects('slist', ListTag.fromJson);
    (json['tlist'] as Map<String, dynamic>?)?.forEach((k, v) {
      if (k == '196') {
        if (tags == null) {
          tags = [ListTag.fromJson(v as Map<String, dynamic>)];
        } else {
          tags!.add(ListTag.fromJson(v as Map<String, dynamic>));
        }
        return;
      }
    });
  }
}
