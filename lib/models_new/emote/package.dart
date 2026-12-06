import 'package:pilinarafuture/models_new/emote/emote.dart';

class Package {
  String? url;
  int? type;
  List<Emote>? emote;

  Package.fromJson(Map<String, dynamic> json)
    : url = json['url'] as String?,
      type = json['type'] as int?,
      emote = (json['emote'] as List<dynamic>?)
          ?.map((e) => Emote.fromJson(e as Map<String, dynamic>))
          .toList();
}
