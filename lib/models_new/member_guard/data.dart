import 'package:pilinarafuture/models_new/member_guard/guard_top_list.dart';

class MemberGuardData {
  List<GuardItem> guardTopList;
  int? hasMore;

  MemberGuardData.fromJson(Map<String, dynamic> json)
    : guardTopList = (json['guard_top_list'] as List<dynamic>)
          .map((e) => GuardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasMore = json['has_more'] as int?;
}
