import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/dynamics/article_content_model.dart'
    show ArticleContentModel;
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models_new/article/article_view/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/video/pay_coins/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/url_utils.dart';

class ArticleController extends CommonDynController
    with
        GetSingleTickerProviderStateMixin,
        ReplyLocateMixin,
        MainReplyLocateMixin,
        DynReplyLocateMixin {
  late String id;
  late String type;
  String? _entryTitle;
  String? _entryCover;

  late String url;
  late int commentId;
  @override
  int get oid => commentId;
  late int commentType;
  @override
  int get replyType => commentType;
  final summary = Summary();
  @override
  MentionItem? get mentionItem => summary.author?.mentionItem;

  late final Signal<int> topIndex = signal(0);

  @override
  dynamic get sourceId => commentType == 12 ? 'cv$commentId' : id;

  final Signal<bool> isLoaded = signal(false);
  DynamicItemModel? opusData; // 标题信息从summary获取, 动态没有favorite
  ArticleViewData? articleData;
  final stats = Signal<ModuleStatModel?>(null);

  ArticleController(this.params, {super.startAt});
  final Map<String, String> params;
  // 投币数量（0/1/2）
  final Signal<int> coinNum = signal(0);
  bool get hasCoin => coinNum.value != 0;

  List<ArticleContentModel>? get opus =>
      opusData?.modules.moduleContent ?? articleData?.opus?.content;

  List<SourceModel>? _images;
  List<SourceModel> images() => _images ??= opus!
      .where((e) => e.paraType == 2 && e.pic != null)
      .map((e) => SourceModel(url: e.pic!.pics!.first.url!))
      .toList();

  @override
  void onInit() {
    super.onInit();
    id = params['id']!;
    type = params['type']!;
    _entryTitle = params['title'];
    _entryCover = params['cover'];

    // to opus
    if (type == 'read') {
      UrlUtils.parseRedirectUrl('https://www.bilibili.com/read/cv$id/').then((
        url,
      ) {
        if (url != null) {
          final uri = Uri.tryParse(url);
          final opusId =
              uri != null &&
                  (uri.host == 'www.bilibili.com' || uri.host == 'bilibili.com')
              ? RegExp(r'^/opus/(\d+)/?$').firstMatch(uri.path)?.group(1)
              : null;
          if (opusId != null) {
            id = opusId;
            type = 'opus';
          }
          Get.putOrFind(() => this, tag: type + id);
        }
        init();
      });
    } else {
      init();
    }
  }

  void init() {
    url = type == 'read'
        ? 'https://www.bilibili.com/read/cv$id'
        : 'https://www.bilibili.com/opus/$id';
    commentType = type == 'picture' ? 11 : 12;

    _queryContent();
  }

  Future<bool> queryOpus(String opusId, {bool allowFallback = true}) async {
    final res = await DynamicsHttp.opusDetail(opusId: opusId);
    if (res case Success(:final response)) {
      //fallback
      if (response.fallback?.id != null) {
        if (!allowFallback) return false;
        id = response.fallback!.id!;
        type = 'read';
        url = 'https://www.bilibili.com/read/cv$id';
        commentId = int.parse(id);
        commentType = 12;
        return queryRead(commentId, resolveOpus: false);
      }
      opusData = response;
      commentType = response.basic!.commentType!;
      commentId = int.parse(response.basic!.commentIdStr!);
      if (showDynActionBar && response.modules.moduleStat != null) {
        stats.value = response.modules.moduleStat;
      }
      summary
        ..author ??= response.modules.moduleAuthor
        ..title ??= response.modules.moduleTag?.text
        ..cover ??=
            response.modules.moduleTop?.display?.album?.pics?.firstOrNull?.url;
      if (commentType == 12 &&
          (showDynActionBar ||
              summary.title == null ||
              summary.cover == null)) {
        await getArticleInfo().catchError((Object error) => false);
      }
      return true;
    } else {
      if (allowFallback) loadingState.value = res as Failure;
      return false;
    }
  }

  Future<bool> queryRead(int cvid, {bool resolveOpus = true}) async {
    final res = await DynamicsHttp.articleView(cvId: cvid);
    if (res case Success(:final response)) {
      articleData = response;
      summary
        ..author ??= response.author
        ..title ??= response.title
        ..cover ??= response.originImageUrls?.firstOrNull;

      final dynId = response.dynIdStr;
      if (resolveOpus && dynId != null && dynId.isNotEmpty) {
        if (await queryOpus(
          dynId,
          allowFallback: false,
        ).catchError((Object error) => false)) {
          id = dynId;
          type = 'opus';
          url = 'https://www.bilibili.com/opus/$id';
        }
      }
      if (opusData == null &&
          (showDynActionBar ||
              summary.title == null ||
              summary.cover == null)) {
        await getArticleInfo().catchError((Object error) => false);
      }
      return true;
    } else {
      loadingState.value = res as Failure;
      return false;
    }
  }

  // stats
  Future<bool> getArticleInfo([bool isGetCover = false]) async {
    final res = await DynamicsHttp.articleInfo(cvId: commentId);
    if (res case Success(:final response)) {
      summary
        ..cover ??= response.originImageUrls?.firstOrNull
        ..title ??= response.title;

      if (response.coin case final coin?) {
        coinNum.value = coin;
      }

      stats.value ??= ModuleStatModel(
        comment: DynamicStat(count: response.stats?.reply),
        forward: DynamicStat(count: response.stats?.share),
        like: DynamicStat(
          count: response.stats?.like,
          status: response.stats?.like == 1,
        ),
        favorite: DynamicStat(
          count: response.stats?.favorite,
          status: response.favorite,
        ),
      );
      return true;
    }
    if (isGetCover) {
      res.toast();
    }
    return false;
  }

  // 请求动态内容
  Future<void> _queryContent() async {
    final bool loaded;
    if (type != 'read') {
      loaded = await queryOpus(id);
    } else {
      commentId = int.parse(id);
      commentType = 12;
      loaded = await queryRead(commentId);
    }
    if (loaded) {
      summary
        ..title ??= _entryTitle
        ..cover ??= _entryCover;
      isLoaded.value = true;
      queryData();
      if (activeAccounts.heartbeat.isLogin && !Pref.historyPause) {
        VideoHttp.historyReport(aid: commentId, type: 5);
      }
    }
  }

  Future<void> onFav() async {
    final favorite = stats.value?.favorite;
    if (favorite == null) return;
    final isFav = favorite.status ?? false;
    final res = type == 'read'
        ? isFav
              ? await FavHttp.delFavArticle(id: commentId)
              : await FavHttp.addFavArticle(id: commentId)
        : await FavHttp.communityAction(opusId: id, action: isFav ? 4 : 3);
    if (res.isSuccess) {
      favorite
        ..status = !isFav
        ..count = (favorite.count ?? 0) + (isFav ? -1 : 1);
      stats.notifyMutation();
      SmartDialog.showToast(
        tr('pages.article.controller.showtoast_d8b6e2a7', [
          isFav ? tr('pages.article.controller.argument_2cd0f3be') : '',
        ]),
      );
    } else {
      res.toast();
    }
  }

  Future<void> onLike() async {
    final like = stats.value?.like;
    if (like == null) return;
    final isLike = like.status ?? false;
    final res = await DynamicsHttp.thumbDynamic(
      dynamicId: opusData?.idStr ?? articleData?.dynIdStr,
      up: isLike ? 2 : 1,
    );
    if (res.isSuccess) {
      like
        ..status = !isLike
        ..count = (like.count ?? 0) + (isLike ? -1 : 1);
      stats.notifyMutation();
      SmartDialog.showToast(
        !isLike
            ? tr('pages.article.controller.showtoast_1b3f994b')
            : tr('pages.article.controller.showtoast_341f41d6'),
      );
    } else {
      res.toast();
    }
  }

  // 投币（专栏 avtype: 2）
  void actionCoin() {
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_14a2c5dc'));
      return;
    }
    if (coinNum.value >= 2) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_52f4b9c1'));
      return;
    }
    PayCoinsPage.toPayCoinsPage(
      onPayCoin: onPayCoin,
      hasCoin: coinNum.value == 1,
      hasCopyright: true,
      // web 端专栏投币接口不支持 select_like，隐藏“同时点赞”
      showCoinWithLike: !activeAccounts.main.accessKey.isNullOrEmpty,
    );
  }

  Future<void> onPayCoin(int coin, bool coinWithLike) async {
    final balance = coinBalances.main;
    final res = await VideoHttp.coinVideo(
      aid: commentId,
      multiply: coin,
      selectLike: coinWithLike ? 1 : 0,
      avtype: 2,
      upid: summary.author?.mid,
      referer: url,
    );
    if (!identical(balance, coinBalances.main)) return;
    if (res.isSuccess) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_b95df5a5'));
      coinNum.value += coin;
      balance.spend(coin);
      final like = stats.value?.like;
      if (coinWithLike && like != null && like.status != true) {
        like
          ..status = true
          ..count = (like.count ?? 0) + 1;
        stats.notifyMutation();
      }
    } else {
      res.toast();
    }
  }

  @override
  Future<void> onReload() {
    if (!isLoaded.value) {
      return Future.syncValue(null);
    }
    return super.onReload();
  }
}

class Summary {
  Avatar? author;
  String? title;
  String? cover;

  Summary({this.author, this.title, this.cover});
}
