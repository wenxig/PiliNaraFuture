import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/archive.dart';
import 'package:pilinarafuture/models_new/space/space/article.dart';
import 'package:pilinarafuture/models_new/space/space/audios.dart';
import 'package:pilinarafuture/models_new/space/space/card.dart';
import 'package:pilinarafuture/models_new/space/space/cheese.dart';
import 'package:pilinarafuture/models_new/space/space/coin_archive.dart';
import 'package:pilinarafuture/models_new/space/space/comic.dart';
import 'package:pilinarafuture/models_new/space/space/elec.dart';
import 'package:pilinarafuture/models_new/space/space/favourite2.dart';
import 'package:pilinarafuture/models_new/space/space/guard.dart';
import 'package:pilinarafuture/models_new/space/space/images.dart';
import 'package:pilinarafuture/models_new/space/space/like_archive.dart';
import 'package:pilinarafuture/models_new/space/space/live.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';
import 'package:pilinarafuture/models_new/space/space/season.dart';
import 'package:pilinarafuture/models_new/space/space/series.dart';
import 'package:pilinarafuture/models_new/space/space/setting.dart';
import 'package:pilinarafuture/models_new/space/space/tab.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/models_new/space/space/ugc_season.dart';

class SpaceData {
  int? relation;
  int? guestRelation;
  int? medal;
  String? defaultTab;
  SpaceSetting? setting;
  SpaceTab? tab;
  SpaceCard? card;
  SpaceImages? images;
  Live? live;
  Elec? elec;
  Archive? archive;
  SpaceSeries? series;
  Article? article;
  SpaceSeason? season;
  CoinArchive? coinArchive;
  LikeArchive? likeArchive;
  Audios? audios;
  Favourite2? favourite2;
  Comic? comic;
  UgcSeason? ugcSeason;
  Cheese? cheese;
  Guard? guard;
  List<SpaceTab2>? tab2;
  int? relSpecial;
  bool? hasItem;
  List<ReservationCardItem>? reservationCardList;

  SpaceData({
    this.relation,
    this.guestRelation,
    this.medal,
    this.defaultTab,
    this.setting,
    this.tab,
    this.card,
    this.images,
    this.live,
    this.elec,
    this.archive,
    this.series,
    this.article,
    this.season,
    this.coinArchive,
    this.likeArchive,
    this.audios,
    this.favourite2,
    this.comic,
    this.ugcSeason,
    this.cheese,
    this.guard,
    this.tab2,
    this.relSpecial,
    this.reservationCardList,
  });

  SpaceData.fromJson(Map<String, dynamic> json) {
    relation = json['relation'] as int?;
    guestRelation = json['guest_relation'] as int?;
    medal = json['medal'] as int?;
    defaultTab = json['default_tab'] as String?;
    setting = json.object('setting', SpaceSetting.fromJson);
    tab = json.object('tab', SpaceTab.fromJson);
    card = json.object('card', SpaceCard.fromJson);
    images = json.object('images', SpaceImages.fromJson);
    live = json.object('live', Live.fromJson);
    elec = json.object('elec', Elec.fromJson);
    archive = json.object('archive', Archive.fromJson);
    series = json.object('series', SpaceSeries.fromJson);
    article = json.object('article', Article.fromJson);
    season = json.object('season', SpaceSeason.fromJson);
    coinArchive = json.object('coin_archive', CoinArchive.fromJson);
    likeArchive = json.object('like_archive', LikeArchive.fromJson);
    audios = json.object('audios', Audios.fromJson);
    favourite2 = json.object('favourite2', Favourite2.fromJson);
    comic = json.object('comic', Comic.fromJson);
    ugcSeason = json.object('ugc_season', UgcSeason.fromJson);
    cheese = json.object('cheese', Cheese.fromJson);
    guard = json.object('guard', Guard.fromJson);
    tab2 = json.objects('tab2', SpaceTab2.fromJson);
    relSpecial = (json['rel_special'] as num?)?.toInt();
    reservationCardList = json.objects(
      'reservation_card_list',
      ReservationCardItem.fromJson,
    );
    hasItem =
        archive?.item?.isNotEmpty == true ||
        favourite2?.item?.isNotEmpty == true ||
        coinArchive?.item?.isNotEmpty == true ||
        likeArchive?.item?.isNotEmpty == true ||
        article?.item?.isNotEmpty == true ||
        audios?.item?.isNotEmpty == true ||
        comic?.item?.isNotEmpty == true ||
        season?.item?.isNotEmpty == true;
  }
}
