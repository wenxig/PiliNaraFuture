import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/author.dart';

class VideoNoteItemModel {
  int? cvid;
  String? summary;
  String? pubtime;
  Author? author;

  VideoNoteItemModel.fromJson(Map<String, dynamic> json)
    : cvid = json['cvid'] as int?,
      summary = json['summary'] as String?,
      pubtime = json['pubtime'] as String?,
      author = json.object('author', Author.fromJson);
}
