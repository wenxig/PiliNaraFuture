import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/messages/application/preferences.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class WhisperSettingsController
    extends DetailPageModel<GetImSettingsReply, List<MessagePreference>> {
  WhisperSettingsController({required this.imSettingType});
  final IMSettingType imSettingType;
  final _owner = activeAccounts.captureMain();
  final title = signal('');
  int _revision = 0;
  bool get current => !disposed && _owner.current;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<GetImSettingsReply> response,
  ) {
    title.value = response.response.pageTitle;
    final settings = response.response.settings;
    final revision = ++_revision;
    loadingState.value = Success([
      for (final id in settings.keys.toList()..sort())
        MessagePreference(
          id,
          settings[id]!,
          _write,
          () => current && revision == _revision,
        ),
    ]);
    return true;
  }

  @override
  Future<LoadingState<GetImSettingsReply>> customGetData() async {
    const cancelled = Failure(null, kind: FailureKind.cancelled);
    if (!current) return cancelled;
    final result = await ImGrpc.getImSettings(type: imSettingType);
    return current ? result : cancelled;
  }

  Future<LoadingState<void>> _write(Map<int, Setting> settings) async {
    final result = await ImGrpc.setImSettings(settings: settings);
    return result.mapSuccess((_) {});
  }
}
