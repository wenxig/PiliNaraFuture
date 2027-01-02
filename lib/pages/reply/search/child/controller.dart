import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show SearchItemReply, SearchItem, SearchItemType;
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/models/common/reply/reply_search_type.dart';

class ReplySearchChildController
    extends SearchResults<SearchItemReply, SearchItem> {
  ReplySearchChildController(this.type, this.oid, this.searchType);

  final int type;
  final int oid;
  final ReplySearchType searchType;

  @override
  List<SearchItem>? getDataList(SearchItemReply response) {
    if (!response.cursor.hasNext) {
      isEnd = true;
    }
    return response.items;
  }

  @override
  Future<LoadingState<SearchItemReply>> customGetData() {
    return ReplyGrpc.searchItem(
      page: page,
      itemType: searchType == ReplySearchType.video
          ? SearchItemType.VIDEO
          : SearchItemType.ARTICLE,
      oid: oid,
      type: type,
      keyword: keyword,
    );
  }
}
