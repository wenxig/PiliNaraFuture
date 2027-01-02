import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/models_new/login_devices/data.dart';
import 'package:pilinarafuture/models_new/login_devices/device.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class LoginDevicesController
    extends ListPageModel<LoginDevicesData, LoginDevice> {
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<LoginDevice>? getDataList(LoginDevicesData response) {
    return response.devices;
  }

  @override
  Future<LoadingState<LoginDevicesData>> customGetData() =>
      LoginHttp.loginDevices();
}
