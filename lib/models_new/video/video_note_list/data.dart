import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/list.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/page.dart';

class VideoNoteData {
  List<VideoNoteItemModel>? list;
  Page? page;

  VideoNoteData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', VideoNoteItemModel.fromJson),
      page = json.object('page', Page.fromJson);
}
