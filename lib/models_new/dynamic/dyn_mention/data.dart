import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';

class DynMentionData {
  List<MentionGroup>? groups;

  DynMentionData.fromJson(Map<String, dynamic> json)
    : groups = (json['groups'] as List<dynamic>?)
          ?.map((e) => MentionGroup.fromJson(e as Map<String, dynamic>))
          .toList();
}
