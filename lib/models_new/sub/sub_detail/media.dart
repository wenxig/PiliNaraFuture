import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/cnt_info.dart';

class SubDetailItemModel {
  int? id;
  String? title;
  String? cover;
  int? duration;
  int? pubtime;
  String? bvid;
  CntInfo? cntInfo;

  SubDetailItemModel.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      title = json['title'] as String?,
      cover = json['cover'] as String?,
      duration = json['duration'] as int?,
      pubtime = json['pubtime'] as int?,
      bvid = json['bvid'] as String?,
      cntInfo = json.object('cnt_info', CntInfo.fromJson);
}
