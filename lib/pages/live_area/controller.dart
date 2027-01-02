import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/area_tags.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class LiveAreaController extends ListPageModel<List<AreaList>?, AreaList> {
  final _owner = activeAccounts.captureMain();
  bool get isLogin => _owner.account.isLogin;
  late final tags = AreaTags(
    current: () => _owner.current && !disposed && isLogin,
    read: (token) => LiveHttp.getLiveFavTag(cancelToken: token),
    write: (ids) => LiveHttp.setLiveFavTag(ids: ids),
  );

  @override
  void initialize() {
    super.initialize();
    if (isLogin) tags.refresh();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    if (isLogin) tags.refresh();
    return super.onRefresh();
  }

  @override
  Future<LoadingState<List<AreaList>?>> customGetData() =>
      LiveHttp.liveAreaList(cancelToken: pageRead.token);

  Future<void> onEdit() async {
    if (!tags.editing) {
      tags.edit();
      return;
    }
    final result = await tags.save();
    if (result == null || !_owner.current || disposed) return;
    if (result.isSuccess) {
      SmartDialog.showToast(
        tr('pages.live_area.controller.showtoast_c48405ac'),
      );
    } else {
      result.toast();
    }
  }

  @override
  void release() {
    if (isLogin) tags.close();
    super.release();
  }
}
