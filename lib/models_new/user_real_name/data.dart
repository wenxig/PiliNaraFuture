import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/user_real_name/reject_page.dart';

class UserRealNameData {
  String? name;
  RejectPage? rejectPage;

  UserRealNameData.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String?,
      rejectPage = json.object('reject_page', RejectPage.fromJson);
}
