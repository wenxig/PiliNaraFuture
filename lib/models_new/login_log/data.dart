import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/login_log/list.dart';

class LoginLogData {
  List<LoginLogItem>? list;

  LoginLogData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', LoginLogItem.fromJson);
}
