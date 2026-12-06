import 'package:pilinarafuture/models/model_hot_video_item.dart';

class PopularPreciousData {
  int? mediaId;
  List<HotVideoItemModel>? list;

  PopularPreciousData.fromJson(Map<String, dynamic> json)
    : mediaId = json['media_id'] as int?,
      list = (json['list'] as List<dynamic>?)
          ?.map((e) => HotVideoItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
}
