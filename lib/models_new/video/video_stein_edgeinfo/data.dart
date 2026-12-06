import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/edges.dart';

class EdgeInfoData {
  Edges? edges;

  EdgeInfoData.fromJson(Map<String, dynamic> json)
    : edges = json['edges'] == null
          ? null
          : Edges.fromJson(json['edges'] as Map<String, dynamic>);
}
