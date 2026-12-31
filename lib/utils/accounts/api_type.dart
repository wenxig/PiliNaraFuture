import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/models/common/account_type.dart';

abstract final class ApiType {
  static AccountType? forPath(String path, {bool anonymous = false}) {
    if (anonymous && _search.contains(path)) return null;
    if (loginApi.contains(path)) return null;
    return AccountType.values.firstWhere(
      (type) => apiTypeSet[type]?.contains(path) == true,
      orElse: () => AccountType.main,
    );
  }

  static const _search = {
    Api.searchTrending,
    Api.searchRecommend,
    Api.hotSearchList,
    Api.searchDefault,
    Api.searchSuggest,
    Api.searchByType,
    Api.searchAll,
    Api.dynSearch,
    Api.searchArchive,
    Api.liveSearch,
  };

  // TODO: grpc api type
  static const Map<AccountType, Set<String>> apiTypeSet = {
    AccountType.heartbeat: {
      Api.videoIntro,
      Api.replyList,
      Api.replyReplyList,

      // history
      Api.heartBeat,
      Api.historyReport,
      Api.roomEntryAction,
      Api.liveLikeReport,
      Api.mediaListHistory,
      // Api.historyList,
      // Api.pauseHistory,
      // Api.clearHistory,
      // Api.delHistory,
      // Api.searchHistory,
      // Api.historyStatus,
      // progress
      Api.pgcInfo,
      Api.pugvInfo,
      Api.playInfo,

      Api.ab2c,
      Api.liveRoomInfo,
      Api.liveRoomInfoH5,
      Api.onlineTotal,
      Api.dynamicDetail,
      Api.aiConclusion,
      Api.seasonArchives,
      Api.seriesArchives,
      Api.liveRoomDmToken,
      Api.mobileHeartBeat,
      Api.liveRoomDmPrefetch,
      Api.superChatMsg,
      Api.getLiveInfoByUser,

      // Api.memberInfo,
      // Api.bgmDetail,
      // Api.space,
      // Api.spaceAudio,
      // Api.spaceComic,
      // Api.spaceArchive,
      // Api.spaceChargingArchive,
      // Api.spaceSeason,
      // Api.spaceSeries,
      // Api.spaceBangumi,
      // Api.spaceOpus,
      // Api.spaceFav,
      // Api.seasonSeries,
      // Api.matchInfo,
      // Api.articleList,
      // Api.opusDetail,
      // Api.articleView,
      // Api.articleInfo,
    },
    AccountType.recommend: {
      Api.recommendListWeb,
      Api.recommendListApp,
      Api.feedDislike,
      Api.feedDislikeCancel,
      Api.hotList,
      Api.relatedList,
      Api.liveList,
      Api.getRankApi,
      Api.pgcRank,
      Api.pgcSeasonRank,
      Api.pgcIndexResult,
      Api.popularSeriesOne,
      Api.popularSeriesList,
      Api.popularPrecious,
      Api.liveAreaList,
      Api.liveFeedIndex,
      Api.liveSecondList,
      Api.liveRoomAreaList,
      Api.bgmRecommend,
      Api.dynTopicRcmd,
      Api.topicFeed,
      Api.topicTop,
      Api.liveFeedback,
      ..._search,
    },
    // progress
    AccountType.video: {
      Api.ugcUrl,
      Api.pgcUrl,
      Api.pugvUrl,
      Api.ogvUrl,
      Api.tvPlayUrl,
      Api.videoshot,
    },
  };

  static const loginApi = {
    Api.getTVCode,
    Api.qrcodePoll,
    Api.getCaptcha,
    Api.getWebKey,
    Api.appSmsCode,
    Api.loginByPwdApi,
    Api.logInByAppSms,
    Api.safeCenterGetInfo,
    Api.preCapture,
    Api.safeCenterSmsCode,
    Api.safeCenterSmsVerify,
    Api.oauth2AccessToken,
  };
}
