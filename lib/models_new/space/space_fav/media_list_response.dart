import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';

class MediaListResponse {
  int? count;
  List<SpaceFavItemModel>? list;

  MediaListResponse({this.count, this.list});

  factory MediaListResponse.fromJson(Map<String, dynamic> json) {
    return MediaListResponse(
      count: json['count'] as int?,
      list: json.objects('list', SpaceFavItemModel.fromJson),
    );
  }
}
