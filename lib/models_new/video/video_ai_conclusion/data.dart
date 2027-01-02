import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';

class AiConclusionData {
  AiConclusionResult? modelResult;

  AiConclusionData.fromJson(Map<String, dynamic> json)
    : modelResult = json.object('model_result', AiConclusionResult.fromJson);
}
