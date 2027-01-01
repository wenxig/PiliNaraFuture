import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/choice.dart';

class Question {
  List<Choice>? choices;

  Question.fromJson(Map<String, dynamic> json)
    : choices = json.objects('choices', Choice.fromJson);
}
