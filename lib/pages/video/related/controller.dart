import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';

class RelatedController
    extends CommonListController<List<HotVideoItemModel>?, HotVideoItemModel> {
  RelatedController({required this.bvid, this.autoQuery = true});
  String bvid;
  final bool autoQuery;

  @override
  void onInit() {
    super.onInit();
    if (autoQuery) {
      queryData();
    }
  }

  @override
  Future<LoadingState<List<HotVideoItemModel>?>> customGetData() =>
      VideoHttp.relatedVideoList(bvid: bvid);
}
