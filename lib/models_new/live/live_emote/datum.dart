import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_emote/emoticon.dart';

class LiveEmoteDatum {
  List<Emoticon>? emoticons;
  int? pkgType;
  String? currentCover;

  LiveEmoteDatum.fromJson(Map<String, dynamic> json)
    : emoticons = json.objects('emoticons', Emoticon.fromJson),
      pkgType = json['pkg_type'] as int?,
      currentCover = json['current_cover'] as String?;
}
