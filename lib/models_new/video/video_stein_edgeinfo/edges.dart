import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/question.dart';

class Edges {
  List<Question>? questions;

  Edges.fromJson(Map<String, dynamic> json)
    : questions = json.objects('questions', Question.fromJson);
}
