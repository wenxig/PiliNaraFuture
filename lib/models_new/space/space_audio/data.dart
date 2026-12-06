import 'package:pilinarafuture/models_new/space/space_audio/item.dart';

class SpaceAudioData {
  int? totalSize;
  List<SpaceAudioItem>? items;

  SpaceAudioData.fromJson(Map<String, dynamic> json)
    : totalSize = json['totalSize'] as int?,
      items = (json['data'] as List<dynamic>?)
          ?.map((e) => SpaceAudioItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
