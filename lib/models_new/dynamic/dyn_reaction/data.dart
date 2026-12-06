import 'package:pilinarafuture/models_new/dynamic/dyn_reaction/item.dart';

class DynReactionData {
  bool? hasMore;
  List<DynReactionItem>? items;
  String? offset;
  int total;

  DynReactionData.fromJson(Map<String, dynamic> json)
    : hasMore = json['has_more'] as bool?,
      items = (json['items'] as List<dynamic>?)
          ?.map((e) => DynReactionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      offset = json['offset'] as String?,
      total = json['total'] as int? ?? 0;
}
