import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/models_new/emote/package.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class EmotePanelController extends ListPageModel<List<Package>?, Package> {
  EmotePanelController(this.vsync);
  final TickerProvider vsync;
  TabController? tabController;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<List<Package>?> response) {
    tabController?.dispose();
    tabController = null;
    if (response.response?.isNotEmpty == true) {
      tabController = AppTabController(
        length: response.response!.length,
        vsync: vsync,
      );
    }
    loadingState.value = response;
    return true;
  }

  @override
  Future<LoadingState<List<Package>?>> customGetData() =>
      ReplyHttp.getEmoteList(business: 'reply');

  @override
  void release() {
    tabController?.dispose();
    super.release();
  }
}
