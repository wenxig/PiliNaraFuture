import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';

class Audios {
  int? count;
  List<SpaceAudioItem>? item;

  Audios.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = json.objects('item', SpaceAudioItem.fromJson);
}
