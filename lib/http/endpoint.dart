import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';

extension ContributeTypeEndpoint on ContributeType {
  String get api => switch (this) {
    .video => Api.spaceArchive,
    .charging => Api.spaceChargingArchive,
    .season => Api.spaceSeason,
    .series => Api.spaceSeries,
    .bangumi => Api.spaceBangumi,
    .comic => Api.spaceComic,
  };
}

extension WebSsTypeEndpoint on WebSsType {
  String get api => switch (this) {
    .season => Api.seasonArchives,
    .series => Api.seriesArchives,
  };
}

extension ReviewEndpoint on PgcReviewType {
  String get api => switch (this) {
    .long => Api.pgcReviewL,
    .short => Api.pgcReviewS,
  };
}

extension PlaybackEndpoint on VideoType {
  String get api => switch (this) {
    .ugc => Api.ugcUrl,
    .pgc || .pugv => Api.ogvUrl,
  };
  String get fallbackApi => switch (this) {
    .ugc => Api.ugcUrl,
    .pgc => Api.pgcUrl,
    .pugv => Api.pugvUrl,
  };
}

extension SearchEndpoint on SearchType {
  String get api => this == SearchType.all ? Api.searchAll : Api.searchByType;
}

extension ProfileEndpoint on ProfileType {
  String get updatePath => switch (this) {
    .uname => Api.updateUname,
    .sign => Api.updateSign,
    .sex => Api.updateSex,
    .birthday => Api.updateBirthday,
  };
}
