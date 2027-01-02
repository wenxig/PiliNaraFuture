import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';

class SpaceSeason {
  int? count;
  List<SpaceArchiveItem>? item;

  SpaceSeason.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = json.objects('item', SpaceArchiveItem.fromJson);
}
