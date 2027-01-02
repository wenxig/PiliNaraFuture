import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models_new/popular/popular_precious/data.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class PopularPreciousController
    extends ListPageModel<PopularPreciousData, HotVideoItemModel> {
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  int? mediaId;

  @override
  List<HotVideoItemModel>? getDataList(PopularPreciousData response) {
    mediaId = response.mediaId;
    return response.list;
  }

  @override
  Future<LoadingState<PopularPreciousData>> customGetData() =>
      VideoHttp.popularPrecious(page: page);
}
