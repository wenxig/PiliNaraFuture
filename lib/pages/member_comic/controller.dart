import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/space/space_archive/data.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class MemberComicController
    extends ListPageModel<SpaceArchiveData, SpaceArchiveItem> {
  MemberComicController(this.mid);

  final int mid;

  int? count;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  void checkIsEnd(int length) {
    if (count != null && length >= count!) {
      isEnd = true;
    }
  }

  @override
  List<SpaceArchiveItem>? getDataList(SpaceArchiveData response) {
    count = response.count;
    return response.item;
  }

  @override
  Future<LoadingState<SpaceArchiveData>> customGetData() =>
      MemberHttp.spaceArchive(
        type: .comic,
        mid: mid,
        pn: page,
      );
}
