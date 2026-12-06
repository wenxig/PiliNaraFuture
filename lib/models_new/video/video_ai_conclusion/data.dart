import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';

class AiConclusionData {
  AiConclusionResult? modelResult;

  AiConclusionData.fromJson(Map<String, dynamic> json)
    : modelResult = json['model_result'] == null
          ? null
          : AiConclusionResult.fromJson(
              json['model_result'] as Map<String, dynamic>,
            );
}
