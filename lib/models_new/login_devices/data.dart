import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/login_devices/device.dart';

class LoginDevicesData {
  List<LoginDevice>? devices;

  LoginDevicesData.fromJson(Map<String, dynamic> json)
    : devices = json.objects('devices', LoginDevice.fromJson);
}
