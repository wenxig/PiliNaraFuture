import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/list.dart';

class FavPgcData {
  List<FavPgcItemModel>? list;
  int? total;

  FavPgcData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', FavPgcItemModel.fromJson),
      total = json['total'] as int?;
}
