import 'package:pilinarafuture/models_new/emote/package.dart';

class EmoteModelData {
  List<Package>? packages;

  EmoteModelData.fromJson(Map<String, dynamic> json)
    : packages = (json['packages'] as List<dynamic>?)
          ?.map((e) => Package.fromJson(e as Map<String, dynamic>))
          .toList();
}
