import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/choice.dart';

class Question {
  List<Choice>? choices;

  Question.fromJson(Map<String, dynamic> json)
    : choices = (json['choices'] as List<dynamic>?)
          ?.map((e) => Choice.fromJson(e as Map<String, dynamic>))
          .toList();
}
