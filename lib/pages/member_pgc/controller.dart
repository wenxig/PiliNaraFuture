import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models_new/space/space/season.dart';
import 'package:pilinarafuture/models_new/space/space_archive/data.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class MemberBangumiCtr
    extends ListPageModel<SpaceArchiveData, SpaceArchiveItem> {
  MemberBangumiCtr({required this.mid, this.seed});
  final int mid;
  final SpaceSeason? seed;
  int? count;

  @override
  void initialize() {
    super.initialize();
    final rows = seed?.item;
    count = seed?.count;
    if (rows != null && (rows.isNotEmpty || count == 0)) {
      page = 2;
      loadingState.value = Success(rows.toList());
      checkIsEnd(rows.length);
    } else {
      queryData();
    }
  }

  @override
  List<SpaceArchiveItem>? getDataList(SpaceArchiveData response) {
    return response.item;
  }

  @override
  void checkIsEnd(int length) {
    if (count != null && length >= count!) {
      isEnd = true;
    }
  }

  @override
  Future<LoadingState<SpaceArchiveData>> customGetData() =>
      MemberHttp.spaceArchive(
        type: ContributeType.bangumi,
        mid: mid,
        pn: page,
      );
}
