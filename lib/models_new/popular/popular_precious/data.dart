import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';

class PopularPreciousData {
  int? mediaId;
  List<HotVideoItemModel>? list;

  PopularPreciousData.fromJson(Map<String, dynamic> json)
    : mediaId = json['media_id'] as int?,
      list = json.objects('list', HotVideoItemModel.fromJson);
}
