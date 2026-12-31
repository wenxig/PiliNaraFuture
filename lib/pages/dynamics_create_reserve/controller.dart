import 'package:get/get.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/utils.dart';

class CreateReserveController extends GetxController {
  CreateReserveController(this.sid);
  final int? sid;
  final Signal<int> subType = signal(0);
  String key = Utils.generateRandomString(6);
  final Signal<String> title = signal('');
  final now = DateTime.now();
  late final Signal<DateTime> date;
  late final end = now.copyWith(day: now.day + 90);
  final Signal<bool> canCreate = signal(false);

  @override
  void onInit() {
    super.onInit();
    date = signal(DateTime(now.year, now.month, now.day + 1, 20, 0));
    if (sid != null) {
      queryData();
    }
  }

  void updateCanCreate() {
    canCreate.value = title.value.trim().isNotEmpty;
  }

  Future<void> queryData() async {
    final res = await DynamicsHttp.reserveInfo(sid: sid);
    if (res case Success(:final response)) {
      key = Utils.generateRandomString(6);
      title.value = response.title!;
      date.value = DateTime.fromMillisecondsSinceEpoch(
        response.livePlanStartTime! * 1000,
      );
      canCreate.value = true;
    } else {
      res.toast();
    }
  }

  Future<void> onCreate() async {
    final livePlanStartTime = date.value.millisecondsSinceEpoch ~/ 1000;
    final res = sid == null
        ? await DynamicsHttp.createReserve(
            title: title.value,
            subType: subType.value,
            livePlanStartTime: livePlanStartTime,
          )
        : await DynamicsHttp.updateReserve(
            sid: sid!,
            subType: subType.value,
            title: title.value,
            livePlanStartTime: livePlanStartTime,
          );
    if (res case Success(:final response)) {
      Get.back(
        result: ReserveInfoData(
          id: response,
          title: title.value,
          livePlanStartTime: livePlanStartTime,
        ),
      );
    } else {
      res.toast();
    }
  }
}
