import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';

class DynMentionData {
  List<MentionGroup>? groups;

  DynMentionData.fromJson(Map<String, dynamic> json)
    : groups = json.objects('groups', MentionGroup.fromJson);
}
