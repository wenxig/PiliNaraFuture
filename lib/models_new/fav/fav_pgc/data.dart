import 'package:pilinarafuture/models_new/fav/fav_pgc/list.dart';

class FavPgcData {
  List<FavPgcItemModel>? list;
  int? total;

  FavPgcData.fromJson(Map<String, dynamic> json)
    : list = (json['list'] as List<dynamic>?)
          ?.map((e) => FavPgcItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      total = json['total'] as int?;
}
