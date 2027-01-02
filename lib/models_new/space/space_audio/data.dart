import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';

class SpaceAudioData {
  int? totalSize;
  List<SpaceAudioItem>? items;

  SpaceAudioData.fromJson(Map<String, dynamic> json)
    : totalSize = json['totalSize'] as int?,
      items = json.objects('data', SpaceAudioItem.fromJson);
}
