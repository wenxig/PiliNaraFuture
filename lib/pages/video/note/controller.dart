import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/data.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class NoteListPageCtr extends ListPageModel<VideoNoteData, VideoNoteItemModel> {
  NoteListPageCtr({required this.oid});
  final int oid;

  Signal<int> count = signal(-1);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<VideoNoteItemModel>? getDataList(VideoNoteData response) {
    count.value = response.page?.total ?? -1;
    return response.list;
  }

  @override
  void checkIsEnd(int length) {
    final count = this.count.value;
    if (count != -1 && length >= count) {
      isEnd = true;
    }
  }

  @override
  Future<LoadingState<VideoNoteData>> customGetData() =>
      VideoHttp.getVideoNoteList(
        oid: oid,
        page: page,
      );
}
