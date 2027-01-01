import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

class FavFolderData {
  int? count;
  List<FavFolderInfo>? list;
  bool? hasMore;

  FavFolderData({this.count, this.list, this.hasMore});

  factory FavFolderData.fromJson(Map<String, dynamic> json) => FavFolderData(
    count: json['count'] as int?,
    list: json.objects('list', FavFolderInfo.fromJson),
    hasMore: json['has_more'] as bool?,
  );
}
