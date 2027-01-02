import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models_new/popular/popular_series_one/config.dart';

class PopularSeriesOneData {
  PopularSeriesConfig? config;
  String? reminder;
  List<HotVideoItemModel>? list;

  PopularSeriesOneData.fromJson(Map<String, dynamic> json)
    : config = json.object('config', PopularSeriesConfig.fromJson),
      reminder = json['reminder'] as String?,
      list = json.objects('list', HotVideoItemModel.fromJson);
}
