import 'package:pilinarafuture/models_new/space/space_audio/item.dart';

class Audios {
  int? count;
  List<SpaceAudioItem>? item;

  Audios.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = (json['item'] as List<dynamic>?)
          ?.map((e) => SpaceAudioItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
