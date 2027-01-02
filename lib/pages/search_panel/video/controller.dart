import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/data/review_preferences.dart';
import 'package:pilinarafuture/features/search/application/previews.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/url_utils.dart';

final _b23Regex = RegExp(r'b23\.tv/[A-Za-z0-9]{7}$', caseSensitive: false);

mixin SearchVideoMixin on SearchVideoController {
  late bool _hasJump2Video = false;

  @override
  void initialize() {
    super.initialize();
    _jump2Video();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SearchVideoData> response) {
    if (isRefresh && !_hasJump2Video) {
      _hasJump2Video = true;
      _onPushDetail(response.response.list);
    }
    return super.customHandleResponse(isRefresh, response);
  }

  void _onPushDetail(List<SearchVideoItemModel>? resultList) {
    try {
      final aid = int.tryParse(keyword);
      if (aid != null && resultList?.firstOrNull?.aid == aid) {
        nav.links.video(aid, null, showDialog: false);
      }
    } catch (_) {}
  }

  Future<void> _jump2Video() async {
    if (IdUtils.avRegexExact.hasMatch(keyword)) {
      final aid = int.tryParse(keyword.substring(2));
      if (aid == null || aid <= 0) return;
      _hasJump2Video = true;
      nav.links.video(
        aid,
        null,
        showDialog: false,
      );
    } else if (IdUtils.bvRegexExact.hasMatch(keyword)) {
      _hasJump2Video = true;
      nav.links.video(null, keyword, showDialog: false);
    } else if (_b23Regex.hasMatch(keyword)) {
      _hasJump2Video = true;
      final revision = activeAccounts.searchRevision.value;
      final redirectUrl = await UrlUtils.parseRedirectUrl(keyword);
      if (revision != activeAccounts.searchRevision.value) return;
      if (!disposed && redirectUrl != null) {
        final matchRes = IdUtils.matchAvorBv(input: redirectUrl);
        final aid = matchRes.av;
        String? bvid = matchRes.bv;
        if (aid != null || bvid != null) {
          bvid ??= IdUtils.av2bv(aid!);
          nav.links.video(aid, bvid, showDialog: false);
        }
      }
    }
  }
}

class SearchVideoController
    extends SearchPanelController<SearchVideoData, SearchVideoItemModel> {
  SearchVideoController({
    required super.session,
    required super.searchType,
    SearchPreviews? previews,
  }) : _previews = previews ?? SearchPreviews(read: replyLists.preview);

  VideoDurationType videoDurationType = .all;
  VideoZoneType videoZoneType = .all;
  PublicationRange? publication;

  @override
  VideoOptions get options => VideoOptions(
    order: selectedType.peek(),
    duration: videoDurationType,
    zone: videoZoneType,
    publication: publication,
  );

  @override
  List<SearchVideoItemModel>? getDataList(SearchVideoData response) =>
      discoveryPreferences.searchResults(
        response.list,
        (item) => item.owner.mid,
        (item) => item.title,
      );

  final SearchPreviews _previews;
  final _previewRevision = signal(0);
  ReadonlySignal<int> get previewRevision => _previewRevision;
  void Function()? _stopWatching;

  @override
  void initialize() {
    super.initialize();
    activeAccounts.mainRevision.addListener(_invalidatePreviews);
  }

  void _invalidatePreviews() {
    if (disposed) return;
    _previews.clear();
    _previewRevision.value = _previewRevision.peek() + 1;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SearchVideoData> response) {
    if (isRefresh) _invalidatePreviews();
    return super.customHandleResponse(isRefresh, response);
  }

  Future<VideoReplyPreview?> previewFor(int aid) {
    if (disposed) return Future.value();
    _stopWatching ??= reviewPreferences.watch(
      rulesChanged: _invalidatePreviews,
      policyChanged: _invalidatePreviews,
    );
    return _previews.forVideo(aid);
  }

  @override
  void release() {
    _stopWatching?.call();
    activeAccounts.mainRevision.removeListener(_invalidatePreviews);
    _previews.close();
    super.release();
  }

  final Signal<ArchiveFilterType> selectedType = signal(
    ArchiveFilterType.totalrank,
  );
  VideoPubTimeType? pubTimeType = VideoPubTimeType.all;
  late final _openedAt = DateTime.now();
  late DateTime pubBeginDate = DateTime(_openedAt.year, _openedAt.month);
  late DateTime pubEndDate = DateTime(
    _openedAt.year,
    _openedAt.month,
    _openedAt.day + 1,
  ).subtract(const Duration(seconds: 1));
  bool customPubBeginDate = false;
  bool customPubEndDate = false;

  void selectDate(DateTime value, {required bool first}) {
    if (first) {
      customPubBeginDate = true;
      pubBeginDate = value;
    } else {
      customPubEndDate = true;
      pubEndDate = value;
    }
    pubTimeType = null;
    publication = PublicationRange(pubBeginDate, pubEndDate);
  }

  void selectPeriod(VideoPubTimeType value) {
    pubTimeType = value;
    publication = PublicationRange.preset(value, DateTime.now());
  }
}
