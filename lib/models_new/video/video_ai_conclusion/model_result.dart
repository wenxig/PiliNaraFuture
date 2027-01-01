import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/outline.dart';

class AiConclusionResult {
  String? summary;
  List<Outline>? outline;

  AiConclusionResult({
    this.summary,
    this.outline,
  });

  factory AiConclusionResult.fromJson(Map<String, dynamic> json) =>
      AiConclusionResult(
        summary: json['summary'] as String?,
        outline: json.objects('outline', Outline.fromJson),
      );
}
