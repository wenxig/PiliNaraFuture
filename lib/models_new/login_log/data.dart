import 'package:pilinarafuture/models_new/login_log/list.dart';

class LoginLogData {
  List<LoginLogItem>? list;

  LoginLogData.fromJson(Map<String, dynamic> json)
    : list = (json['list'] as List<dynamic>?)
          ?.map((e) => LoginLogItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
