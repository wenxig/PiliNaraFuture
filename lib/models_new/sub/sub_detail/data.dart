import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/models_new/sub/sub_detail/media.dart';

class SubDetailData {
  SubItemModel? info;
  List<SubDetailItemModel>? medias;

  SubDetailData.fromJson(
    Map<String, dynamic> json, {
    bool pageDesc = false,
  }) : info = json.object('info', SubItemModel.fromJson),
       medias =
           (pageDesc
                   ? (json['medias'] as List<dynamic>?)?.reversed
                   : (json['medias'] as List<dynamic>?))
               ?.map(
                 (e) => SubDetailItemModel.fromJson(e as Map<String, dynamic>),
               )
               .toList();
}
