enum RoomBoard { hot, newcomers, popular, views }

class RoomEntry {
  final int roomId;
  final int uid;
  final String name;
  final String? face;
  final String? area;
  final int? score;
  final int? rank;
  final int? parentAreaId;

  RoomEntry.fromJson(Map<String, dynamic> json)
    : roomId = json['room_id'] as int? ?? 0,
      uid = (json['uinfo']?['uid'] ?? json['anchor_id']) as int? ?? 0,
      name =
          (json['uinfo']?['base']?['name'] ??
                  json['name'] ??
                  json['anchor_name'])
              as String? ??
          '',
      face =
          (json['uinfo']?['base']?['face'] ??
                  json['cover'] ??
                  json['anchor_face'])
              as String?,
      area = json['area_name'] as String?,
      parentAreaId = (json['area_parent_id'] ?? json['parent_area_id']) as int?,
      rank = json['rank'] as int?,
      score = json['score'] as int?;
}

class RoomBoardData {
  final List<RoomEntry> entries;
  final List<RoomEntry> previous;

  const RoomBoardData(this.entries, this.previous);

  factory RoomBoardData.fromJson(
    Map<String, dynamic> data,
    RoomBoard board,
    int roomId,
  ) {
    List<RoomEntry> parse(dynamic list) => [
      if (list is List)
        for (final item in list.whereType<Map<String, dynamic>>())
          RoomEntry.fromJson(item),
    ];
    if (board == RoomBoard.views) {
      final rooms = <int, RoomEntry>{};
      void add(dynamic list) {
        if (list is! List) return;
        for (final item in list.whereType<Map<String, dynamic>>()) {
          final id = item['room_id'];
          if (id is int &&
              id > 0 &&
              id != roomId &&
              item['live_status'] != 0 &&
              item['live_status'] != false) {
            rooms[id] = RoomEntry.fromJson(item);
          }
        }
      }

      add(data['anchor_infos']);
      add(data['relation_view']);
      final compose = data['compose_info'];
      add(compose?['whole_session']?['members']);
      if (compose?['split_sessions'] case final List<dynamic> sessions) {
        for (final session in sessions) {
          add(session['members']);
        }
      }
      return RoomBoardData(rooms.values.toList(), const []);
    }
    return RoomBoardData(
      parse(data[board == RoomBoard.popular ? 'list_new' : 'list']),
      parse(data['last_top']),
    );
  }
}
