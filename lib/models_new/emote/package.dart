import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/emote/emote.dart';

class Package {
  String? url;
  int? type;
  List<Emote>? emote;

  Package.fromJson(Map<String, dynamic> json)
    : url = json['url'] as String?,
      type = json['type'] as int?,
      emote = json.objects('emote', Emote.fromJson);
}
