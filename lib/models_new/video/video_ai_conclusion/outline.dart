import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/part_outline.dart';

class Outline {
  String? title;
  List<PartOutline>? partOutline;

  Outline.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String?,
      partOutline = json.objects('part_outline', PartOutline.fromJson);
}
