import 'package:pilinarafuture/models_new/login_devices/device.dart';

class LoginDevicesData {
  List<LoginDevice>? devices;

  LoginDevicesData.fromJson(Map<String, dynamic> json)
    : devices = (json['devices'] as List<dynamic>?)
          ?.map((e) => LoginDevice.fromJson(e as Map<String, dynamic>))
          .toList();
}
