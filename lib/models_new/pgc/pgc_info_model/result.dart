import 'package:collection/collection.dart';

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/area.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/brief.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/cooperator.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/new_ep.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/publish.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/rating.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/season.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/section.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/stat.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/up_info.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/user_status.dart';

class PgcInfoModel {
  String? actors;
  List<Area>? areas;
  String? cover;
  List<EpisodeItem>? episodes;
  String? evaluate;
  int? mediaId;
  NewEp? newEp;
  Publish? publish;
  Rating? rating;
  int? seasonId;
  String? seasonTitle;
  List<Section>? sections;
  PgcStat? stat;
  String? subtitle;
  String? title;
  int? type;
  UpInfo? upInfo;
  UserStatus? userStatus;
  List<Cooperator>? cooperators;
  Brief? brief;
  List<Season>? seasons;

  bool get hasSeasons => seasons != null && seasons!.length > 1;

  bool get hasEpisodes => episodes?.isNotEmpty ?? false;

  bool get hasEpisodesOrSeasons => hasEpisodes || hasSeasons;

  bool get hasSections => sections?.isNotEmpty ?? false;

  (EpisodeItem? episode, int? sectionIndex) findEpisode([int? epId]) {
    epId ??= userStatus?.progress?.lastEpId;

    EpisodeItem? first = episodes?.firstOrNull;
    int? firstSection;
    if (epId != null) {
      final match = episodes?.firstWhereOrNull((item) => item.epId == epId);
      if (match != null) return (match, null);
    }
    for (final (index, section) in (sections ?? const <Section>[]).indexed) {
      final candidates = section.episodes;
      if (candidates == null || candidates.isEmpty) continue;
      if (first == null) {
        first = candidates.first;
        firstSection = index;
      }
      if (epId == null) break;
      final match = candidates.firstWhereOrNull((item) => item.epId == epId);
      if (match != null) return (match, index);
    }
    return (first, firstSection);
  }

  PgcInfoModel.fromJson(Map<String, dynamic> json)
    : actors = json['actors'] as String?,
      areas = json.objects('areas', Area.fromJson),
      cover = json['cover'] as String?,
      episodes = json.objects('episodes', EpisodeItem.fromJson),
      evaluate = json['evaluate'] as String?,
      mediaId = json['media_id'] as int?,
      newEp = json.object('new_ep', NewEp.fromJson),
      publish = json.object('publish', Publish.fromJson),
      rating = json.object('rating', Rating.fromJson),
      seasonId = json['season_id'] as int?,
      seasonTitle = json['season_title'] as String?,
      sections = json.objects('section', Section.fromJson),
      stat = json.object('stat', PgcStat.fromJson),
      subtitle = json['subtitle'] as String?,
      title = json['title'] as String?,
      type = json['type'] as int?,
      upInfo = json.object('up_info', UpInfo.fromJson),
      userStatus = json.object('user_status', UserStatus.fromJson),
      cooperators = json.objects('cooperators', Cooperator.fromJson),
      brief = json.object('brief', Brief.fromJson),
      seasons = json.objects('seasons', Season.fromJson);
}
