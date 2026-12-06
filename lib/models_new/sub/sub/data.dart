import 'package:pilinarafuture/models_new/sub/sub/list.dart';

class SubData {
  int? count;
  List<SubItemModel>? list;
  bool? hasMore;

  SubData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      list = (json['list'] as List<dynamic>?)
          ?.map((e) => SubItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasMore = json['has_more'] as bool?;
}
