import 'package:pilinarafuture/domain/json_fields.dart';

class Interaction {
  HistoryNode? historyNode;
  int? graphVersion;

  Interaction({
    this.historyNode,
    this.graphVersion,
  });

  factory Interaction.fromJson(Map<String, dynamic> json) => Interaction(
    historyNode: json.object('history_node', HistoryNode.fromJson),
    graphVersion: json["graph_version"] as int?,
  );
}

class HistoryNode {
  int? nodeId;
  String? title;
  int? cid;

  HistoryNode({
    this.nodeId,
    this.title,
    this.cid,
  });

  factory HistoryNode.fromJson(Map<String, dynamic> json) => HistoryNode(
    nodeId: json["node_id"] as int?,
    title: json["title"] as String?,
    cid: json["cid"] as int?,
  );
}
