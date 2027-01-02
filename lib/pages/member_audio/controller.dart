import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/presentation/navigation.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/space/space_audio/data.dart';
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class MemberAudioController
    extends ListPageModel<SpaceAudioData, SpaceAudioItem> {
  MemberAudioController(this.mid);

  final int mid;
  int? totalSize;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  void checkIsEnd(int length) {
    if (totalSize != null && length >= totalSize!) {
      isEnd = true;
    }
  }

  @override
  List<SpaceAudioItem>? getDataList(SpaceAudioData response) {
    totalSize = response.totalSize;
    return response.items;
  }

  @override
  Future<LoadingState<SpaceAudioData>> customGetData() => MemberHttp.spaceAudio(
    page: page,
    mid: mid,
  );

  void toViewPlayAll() {
    final item = loadingState.value.data!.first;
    openAudio(
      itemType: 3,
      id: item.uid!,
      oid: item.id!,
      from: PlaylistSource.MEM_SPACE,
    );
  }
}
