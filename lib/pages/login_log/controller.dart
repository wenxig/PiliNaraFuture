import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/login_log/data.dart';
import 'package:pilinarafuture/models_new/login_log/list.dart';
import 'package:pilinarafuture/pages/log_table/controller.dart';

class LoginLogController extends LogController<LoginLogData, LoginLogItem> {
  @override
  List<LoginLogItem>? getDataList(LoginLogData response) {
    return response.list;
  }

  @override
  Future<LoadingState<LoginLogData>> customGetData() => UserHttp.loginLog();

  @override
  List<(int, String)> getFlexAndText(LoginLogItem item) {
    return [(3, item.timeAt), (2, item.ip), (3, item.geo)];
  }

  @override
  final LoginLogItem header = const LoginLogItem(
    timeAt: '时间',
    ip: '变化',
    geo: '地理位置',
  );

  @override
  final String title = tr('pages.login_log.controller.title_fa21729e');
}
