import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/grpc/bilibili/app/interfaces/v1.pb.dart'
    show Arc, SearchArchiveReply;
import 'package:pilinarafuture/grpc/space.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

sealed class MemberSearchSection<R, T> extends SearchResults<R, T> {
  MemberSearchSection(this.mid);
  final String mid;
}

final class MemberArchiveResults
    extends MemberSearchSection<SearchArchiveReply, Arc> {
  MemberArchiveResults(super.mid);

  static final _pageSize = Int64(20);
  late final _member = Int64(int.parse(mid));

  @override
  List<Arc> getDataList(SearchArchiveReply response) {
    total.value = response.total.toInt();
    return response.archives;
  }

  @override
  Future<LoadingState<SearchArchiveReply>> customGetData() =>
      SpaceGrpc.searchArchive(
        mid: _member,
        pn: page,
        ps: _pageSize,
        keyword: keyword,
      );
}

final class MemberDynamicResults
    extends MemberSearchSection<DynamicsDataModel, DynamicItemModel> {
  MemberDynamicResults(super.mid);
  String? _offset;

  @override
  List<DynamicItemModel>? getDataList(DynamicsDataModel response) {
    _offset = response.offset;
    if (response.hasMore == false) isEnd = true;
    total.value = response.total ?? 0;
    return response.items;
  }

  @override
  Future<void> onRefresh() {
    _offset = null;
    return super.onRefresh();
  }

  @override
  Future<LoadingState<DynamicsDataModel>> customGetData() =>
      DynamicsHttp.dynSearch(
        mid: mid,
        pn: page,
        offset: _offset ?? '',
        keyword: keyword,
      );
}
