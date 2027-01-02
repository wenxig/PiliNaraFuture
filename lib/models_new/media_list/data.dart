import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';

class MediaListData {
  List<MediaListItemModel> mediaList;

  MediaListData.fromJson(Map<String, dynamic> json)
    : mediaList =
          json.objects('media_list', MediaListItemModel.fromJson) ??
          <MediaListItemModel>[];
}
