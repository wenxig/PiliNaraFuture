import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_opus/cover.dart';
import 'package:pilinarafuture/models_new/space/space_opus/stat.dart';

class SpaceOpusItemModel {
  String? content;
  String? opusId;
  Stat? stat;
  Cover? cover;

  SpaceOpusItemModel.fromJson(Map<String, dynamic> json)
    : content = json['content'] as String?,
      opusId = json['opus_id'] as String?,
      stat = json.object('stat', Stat.fromJson),
      cover = json.object('cover', Cover.fromJson);
}
