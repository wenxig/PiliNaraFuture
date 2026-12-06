import 'package:pilinarafuture/models_new/space/space_archive/item.dart';

class LikeArchive {
  int? count;
  List<SpaceArchiveItem>? item;

  LikeArchive.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = (json['item'] as List<dynamic>?)
          ?.map((e) => SpaceArchiveItem.fromJson(e))
          .toList();
}
