import 'package:pilinarafuture/models_new/user_real_name/reject_page.dart';

class UserRealNameData {
  String? name;
  RejectPage? rejectPage;

  UserRealNameData.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String?,
      rejectPage = json['reject_page'] == null
          ? null
          : RejectPage.fromJson(json['reject_page'] as Map<String, dynamic>);
}
