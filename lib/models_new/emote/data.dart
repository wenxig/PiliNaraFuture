import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/emote/package.dart';

class EmoteModelData {
  List<Package>? packages;

  EmoteModelData.fromJson(Map<String, dynamic> json)
    : packages = json.objects('packages', Package.fromJson);
}
