import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';

class MusicDetail {
  MusicDetail({
    required this.musicTitle,
    required this.originArtist,
    required this.originArtistList,
    required this.mvAid,
    required this.mvCid,
    required this.mvBvid,
    required this.mvCover,
    required this.wishListen,
    required this.wishCount,
    required this.musicSource,
    required this.album,
    required this.artistsList,
    required this.listenPv,
    required this.achievement,
    required this.hotSongHeat,
    required this.musicComment,
    required this.musicRelation,
    required this.musicPublish,
  });

  final String? musicTitle;
  final String? originArtist;
  final String? originArtistList;
  final int? mvAid;
  final int mvCid;
  final String? mvBvid;
  final String? mvCover;
  bool? wishListen;
  int? wishCount;
  final String? musicSource;
  final String? album;
  final List<Artist>? artistsList;
  final int? listenPv;
  final List<String> achievement;
  final HotSongHeat? hotSongHeat;
  final MusicComment? musicComment;
  final int? musicRelation;
  final String? musicPublish;

  factory MusicDetail.fromJson(Map<String, dynamic> json) {
    return MusicDetail(
      musicTitle: json["music_title"] as String?,
      originArtist: json["origin_artist"] as String?,
      originArtistList: json["origin_artist_list"] as String?,
      mvAid: json["mv_aid"] as int?,
      mvCid: json["mv_cid"] as int? ?? 0,
      mvBvid: json["mv_bvid"] as String?,
      mvCover: json["mv_cover"] as String?,
      wishListen: json["wish_listen"] as bool?,
      wishCount: json["wish_count"] as int?,
      musicSource: json["music_source"] as String?,
      album: json["album"] as String?,
      artistsList: json.objects('artists_list', Artist.fromJson),
      listenPv: json["listen_pv"] as int?,
      achievement: [
        ...?(json["achievement"] as List<Object?>?)?.cast<String>(),
        ?json["music_rank"] as String?,
        ?json["recreation_rank"] as String?,
      ],
      hotSongHeat: json.object('hot_song_heat', HotSongHeat.fromJson),
      musicComment: json.object('music_comment', MusicComment.fromJson),
      musicRelation: json["music_relation"] as int?,
      musicPublish: json["music_publish"] as String?,
    );
  }
}

class Artist extends Owner {
  String? identity;

  Artist.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    identity = json["identity"] as String?;
  }
}

class HotSongHeat {
  HotSongHeat({
    required this.lastHeat,
    required this.songHeat,
  });

  final int? lastHeat;
  final List<SongHeat>? songHeat;

  factory HotSongHeat.fromJson(Map<String, dynamic> json) {
    return HotSongHeat(
      lastHeat: json["last_heat"] as int?,
      songHeat: (json["song_heat"] as List?)?.reversed
          .map((x) => SongHeat.fromJson(x as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SongHeat {
  SongHeat({
    required this.date,
    required this.heat,
  });

  final int date;
  final int heat;

  factory SongHeat.fromJson(Map<String, dynamic> json) {
    return SongHeat(
      date: json["date"] as int,
      heat: json["heat"] as int,
    );
  }
}

class MusicComment {
  MusicComment({
    required this.nums,
    required this.oid,
    required this.pageType,
  });

  final int? nums;
  final int? oid;
  final int? pageType;

  factory MusicComment.fromJson(Map<String, dynamic> json) {
    return MusicComment(
      nums: json["nums"] as int?,
      oid: json["oid"] as int?,
      pageType: json["page_type"] as int?,
    );
  }
}
