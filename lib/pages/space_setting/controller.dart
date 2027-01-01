import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/application/privacy.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/space_setting/data.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class SpaceSettingController
    extends DetailPageModel<SpaceSettingData, SpacePrivacyDraft?> {
  SpaceSettingController({
    this.fetch = UserHttp.spaceSetting,
    this.save = UserHttp.spaceSettingMod,
    AccountSelection? accounts,
  }) : _owner = (accounts ?? activeAccounts).captureMain();

  final MainSession _owner;
  final Future<LoadingState<SpaceSettingData>> Function() fetch;
  final Future<LoadingState<void>> Function(Map<String, int?> values) save;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<SpaceSettingData> response,
  ) {
    final privacy = response.response.privacy;
    loadingState.value = Success(
      privacy == null ? null : SpacePrivacyDraft(privacy, _owner),
    );
    return true;
  }

  @override
  Future<LoadingState<SpaceSettingData>> customGetData() async {
    const cancelled = Failure(null, kind: FailureKind.cancelled);
    if (!_owner.current) return cancelled;
    final result = await fetch();
    return _owner.current ? result : cancelled;
  }

  @override
  void release() {
    final draft = loadingState.peek().dataOrNull;
    if (draft != null) {
      draft.finish(save).then((error) => error?.toast());
    }
    super.release();
  }
}
