import 'package:protobuf/protobuf.dart' show PbMap;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show GetImSettingsReply, IMSettingType, Setting;
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/pages/common/common_data_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class WhisperSettingsController
    extends CommonDataController<GetImSettingsReply, PbMap<int, Setting>> {
  WhisperSettingsController({
    required this.imSettingType,
  });

  final IMSettingType imSettingType;

  final Signal<String> title = signal('');

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<GetImSettingsReply> response,
  ) {
    title.value = response.response.pageTitle;
    loadingState.value = Success(response.response.settings);
    return true;
  }

  @override
  Future<LoadingState<GetImSettingsReply>> customGetData() =>
      ImGrpc.getImSettings(type: imSettingType);

  Future<bool> onSet(Map<int, Setting> settings) async {
    final res = await ImGrpc.setImSettings(settings: settings);
    if (!res.isSuccess) {
      res.toast();
      return false;
    }
    return true;
  }
}
