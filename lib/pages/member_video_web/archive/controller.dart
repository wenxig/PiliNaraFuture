import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/archive_order_type_web.dart';
import 'package:pilinarafuture/models_new/member/search_archive/data.dart';
import 'package:pilinarafuture/models_new/member/search_archive/slist.dart';
import 'package:pilinarafuture/models_new/member/search_archive/vlist.dart';
import 'package:pilinarafuture/pages/member_video_web/base/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberVideoWebCtr
    extends
        BaseVideoWebCtr<
          SearchArchiveData,
          VListItemModel,
          ArchiveOrderTypeWeb
        > {
  MemberVideoWebCtr(super.mid);
  int? _totalCount;
  @override
  final Signal<ArchiveOrderTypeWeb> order = Signal(.pubdate);

  int tid = 0;
  String? specialType;
  List<ListTag>? tags;

  @override
  List<VListItemModel>? getDataList(SearchArchiveData response) {
    return response.list?.vlist;
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<SearchArchiveData> response,
  ) {
    if (isRefresh) {
      final data = response.response;
      if (data.page?.count case final count?) {
        if (tid == 0 && specialType == null) {
          _totalCount = count;
        }
        this.count = count;
        totalPage = (count / ps).ceil();
      }
      final tags = data.list?.tags;
      if (tags?.isNotEmpty ?? false) {
        this.tags = [
          ListTag(
            tid: 0,
            name: tr('pages.member_video_web.allTypes'),
            count: _totalCount,
          ),
          ...tags!,
        ];
      }
    }
    return false;
  }

  @override
  Future<LoadingState<SearchArchiveData>> customGetData() =>
      MemberHttp.searchArchive(
        mid: mid,
        ps: ps,
        pn: page,
        order: order.value,
        tid: tid,
        specialType: specialType,
      );
}
