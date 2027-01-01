import 'package:pilinarafuture/models_new/reply/picture.dart';

class ReplyContent {
  String? message;
  final bool hasEmotes;
  List<dynamic>? members;
  Map<String, dynamic>? jumpUrl;
  int? maxLine;
  List<ReplyPicture>? pictures;
  double? pictureScale;

  ReplyContent.fromJson(Map<String, dynamic> json)
    : hasEmotes = json['emote'] is Map && (json['emote'] as Map).isNotEmpty,
      message = json['message'] as String?,
      members = json['members'] as List<dynamic>?,
      jumpUrl = json['jump_url'],
      maxLine = json['max_line'] as int?,
      pictures = (json['pictures'] as List<dynamic>?)
          ?.map((e) => ReplyPicture.fromJson(e as Map<String, dynamic>))
          .toList(),
      pictureScale = (json['picture_scale'] as num?)?.toDouble();
}
