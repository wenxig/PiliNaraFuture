import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/articles/data/source.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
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
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class ArticleController extends CommonDynController
    with MainReplyLocateMixin, DynReplyLocateMixin {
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

  ArticleController(
    this.params, {
    super.startAt,
    this._source = const ArticleSource(),
  });
  final ArticleSource _source;
  final _content = RequestSlot();
  final _statChanges = InFlight<DynamicStat, void>.identity();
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
  void initialize() {
    super.initialize();
    id = params['id']!;
    type = params['type']!;
    _entryTitle = params['title'];
    _entryCover = params['cover'];

    url = (type: type, id: id).url;
    queryData();
  }

  @override
  void release() {
    _content.close();
    super.release();
  }

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (isLoaded.peek()) return super.queryData(isRefresh);
    return _content.run((attempt) async {
      final heartbeat = activeAccounts.heartbeat;
      final location = (type: params['type']!, id: params['id']!);
      final result = await _source.resolve(
        location,
        current: () => attempt.current,
      );
      if (!attempt.current) return;
      if (result case Failure error) {
        loadingState.value = error;
        return;
      }
      final doc = result.data;
      id = doc.location.id;
      type = doc.location.type;
      url = doc.location.url;
      commentType = doc.replyType;
      commentId = doc.subject;
      final article = articleData = doc.article;
      final modules = (opusData = doc.opus)?.modules;
      summary
        ..author = article?.author ?? modules?.moduleAuthor
        ..title = article?.title ?? modules?.moduleTag?.text
        ..cover =
            article?.originImageUrls?.firstOrNull ??
            modules?.moduleTop?.display?.album?.pics?.firstOrNull?.url;
      if (showDynActionBar && modules?.moduleStat != null) {
        stats.value = modules!.moduleStat;
      }
      if (commentType == 12 &&
          (showDynActionBar ||
              summary.title == null ||
              summary.cover == null)) {
        await getArticleInfo().catchError((Object error) => false);
      }
      if (!attempt.current) return;
      summary
        ..title ??= _entryTitle
        ..cover ??= _entryCover;
      isLoaded.value = true;
      final replies = super.queryData();
      if (identical(heartbeat, activeAccounts.heartbeat) &&
          heartbeat.isLogin &&
          !Pref.historyPause) {
        VideoHttp.historyReport(aid: commentId, type: 5);
      }
      await replies;
    });
  }

  Future<bool> getArticleInfo([bool isGetCover = false]) async {
    if (disposed) return false;
    final actor = activeAccounts.main;
    final res = await DynamicsHttp.articleInfo(cvId: commentId);
    if (disposed || !identical(actor, activeAccounts.main)) return false;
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
  Future<void> onFav() async {
    final favorite = stats.value?.favorite;
    if (disposed || favorite == null) return;
    final actor = activeAccounts.main;
    return _statChanges.run(favorite, () async {
      final isFav = favorite.status ?? false;
      final res = type == 'read'
          ? isFav
                ? await FavHttp.delFavArticle(id: commentId)
                : await FavHttp.addFavArticle(id: commentId)
          : await FavHttp.communityAction(opusId: id, action: isFav ? 4 : 3);
      if (disposed ||
          !identical(actor, activeAccounts.main) ||
          !identical(favorite, stats.peek()?.favorite)) {
        return;
      }
      if (res.isSuccess) {
        favorite
          ..status = !isFav
          ..count = max(0, (favorite.count ?? 0) + (isFav ? -1 : 1));
        stats.notifyMutation();
        SmartDialog.showToast(
          tr('pages.article.controller.showtoast_d8b6e2a7', [
            isFav ? tr('pages.article.controller.argument_2cd0f3be') : '',
          ]),
        );
      } else {
        res.toast();
      }
    });
  }

  Future<void> onLike() async {
    final like = stats.value?.like;
    if (disposed || like == null) return;
    final actor = activeAccounts.main;
    return _statChanges.run(like, () async {
      final isLike = like.status ?? false;
      final res = await DynamicsHttp.thumbDynamic(
        dynamicId: opusData?.idStr ?? articleData?.dynIdStr,
        up: isLike ? 2 : 1,
      );
      if (disposed ||
          !identical(actor, activeAccounts.main) ||
          !identical(like, stats.peek()?.like)) {
        return;
      }
      if (res.isSuccess) {
        like
          ..status = !isLike
          ..count = max(0, (like.count ?? 0) + (isLike ? -1 : 1));
        stats.notifyMutation();
        SmartDialog.showToast(
          !isLike
              ? tr('pages.article.controller.showtoast_1b3f994b')
              : tr('pages.article.controller.showtoast_341f41d6'),
        );
      } else {
        res.toast();
      }
    });
  }

  // 投币（专栏 avtype: 2）
  final _coins = CoinAction();
  void actionCoin(BuildContext context) {
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_14a2c5dc'));
      return;
    }
    if (coinNum.value >= 2) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_52f4b9c1'));
      return;
    }
    _coins.run(
      target: () => disposed || !isLoaded.peek() ? null : commentId,
      wallet: () => coinBalances.main,
      read: () => CoinOffer(
        given: coinNum.peek(),
        available: coinBalances.main.amount,
        hasCopyright: true,
        allowLike: !activeAccounts.main.accessKey.isNullOrEmpty,
      ),
      choose: (offer) => chooseCoins(context, offer),
      send: (choice) => VideoHttp.coinVideo(
        aid: commentId,
        multiply: choice.count,
        selectLike: choice.like ? 1 : 0,
        avtype: 2,
        upid: summary.author?.mid,
        referer: url,
      ),
      completed: _coinResult,
    );
  }

  void _coinResult(CoinChoice choice, LoadingState<void> res) {
    if (res.isSuccess) {
      SmartDialog.showToast(tr('pages.article.controller.showtoast_b95df5a5'));
      coinNum.value += choice.count;
      final like = stats.value?.like;
      if (choice.like && like != null && like.status != true) {
        like
          ..status = true
          ..count = (like.count ?? 0) + 1;
        stats.notifyMutation();
      }
    } else {
      res.toast();
    }
  }
}

class Summary {
  Avatar? author;
  String? title;
  String? cover;

  Summary({this.author, this.title, this.cover});
}
