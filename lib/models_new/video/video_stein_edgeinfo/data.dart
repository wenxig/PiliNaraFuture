import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/edges.dart';

class EdgeInfoData {
  Edges? edges;

  EdgeInfoData.fromJson(Map<String, dynamic> json)
    : edges = json.object('edges', Edges.fromJson);
}
