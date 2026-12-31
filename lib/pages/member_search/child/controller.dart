import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/grpc/bilibili/app/interfaces/v1.pb.dart'
    show SearchArchiveReply;
import 'package:pilinarafuture/grpc/space.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models/common/member/search_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

class MemberSearchChildController extends SearchResults {
  MemberSearchChildController(this.mid, this.searchType);

  final String mid;
  final MemberSearchType searchType;

  // archive
  late final _ps = Int64(20);
  late final _midInt64 = Int64(int.parse(mid));

  // dynamic
  String? offset;

  @override
  List? getDataList(response) {
    switch (searchType) {
      case MemberSearchType.archive:
        SearchArchiveReply data = response;
        total.value = data.total.toInt();
        return data.archives;
      case MemberSearchType.dynamic:
        DynamicsDataModel data = response;
        offset = data.offset;
        if (data.hasMore == false) {
          isEnd = true;
        }
        total.value = data.total ?? 0;
        return data.items;
    }
  }

  @override
  Future<void> onRefresh() {
    offset = null;
    return super.onRefresh();
  }

  @override
  Future<LoadingState> customGetData() {
    return switch (searchType) {
      MemberSearchType.archive => SpaceGrpc.searchArchive(
        mid: _midInt64,
        pn: page,
        ps: _ps,
        keyword: keyword,
      ),
      MemberSearchType.dynamic => MemberHttp.dynSearch(
        mid: mid,
        pn: page,
        offset: offset ?? '',
        keyword: keyword,
      ),
    };
  }
}
