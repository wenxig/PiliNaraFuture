import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/foundation.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/url_utils.dart';

Future<void> openDynamicById({
  String? id,
  Object? rid,
  bool off = false,
  Int64? rootRpId,
  Int64? secondRpId,
}) async {
  if (id == null && rid == null) return;
  SmartDialog.showLoading();
  final LoadingState<DynamicItemModel> result;
  try {
    result = await DynamicsHttp.dynamicDetail(
      id: id,
      rid: rid,
      type: rid != null ? 2 : null,
    );
  } finally {
    SmartDialog.dismiss();
  }
  if (result case Success(:final response)) {
    _push(
      response,
      off: off,
      rootRpId: rootRpId,
      secondRpId: secondRpId,
      fallbackId: id,
    );
  } else {
    result.toast();
  }
}

void _push(
  DynamicItemModel item, {
  bool off = false,
  bool viewComment = false,
  bool article = false,
  String? fallbackId,
  ValueChanged<DynamicItemModel>? onUpdate,
  Int64? rootRpId,
  Int64? secondRpId,
}) {
  final reply = {rootRpIdKey: ?rootRpId, secondRpIdKey: ?secondRpId};
  if (article || item.basic?.commentType == 12) {
    final id = item.idStr?.toString() ?? fallbackId;
    if (id == null || id.isEmpty) {
      SmartDialog.showToast(tr('links.unknown'));
      return;
    }
    nav.openAnother(
      RouteId.articlePage,
      parameters: {
        'id': id,
        'type': 'opus',
        if (viewComment) 'viewComment': '',
      },
      arguments: reply.isEmpty ? null : reply,
      off: off,
    );
  } else {
    nav.openAnother(
      RouteId.dynamicDetail,
      arguments: {
        'item': item,
        'onUpdate': ?onUpdate,
        if (viewComment) 'viewComment': true,
        ...reply,
      },
      off: off,
    );
  }
}

/// Each card variant resolves only the identifiers it actually owns. A
/// partial card still opens its detail instead of dereferencing missing data.
Future<void> openDynamic(
  DynamicItemModel item, {
  bool isPush = false,
  ValueChanged<DynamicItemModel>? onUpdate,
  bool viewComment = false,
}) async {
  feedBack();
  void detail({bool article = false}) => _push(
    item,
    viewComment: viewComment,
    onUpdate: onUpdate,
    article: article,
  );
  if (isPush) {
    detail();
    return;
  }
  final major = item.modules.moduleDynamic?.major;
  switch (item.type) {
    case 'DYNAMIC_TYPE_AV':
      final archive = major?.archive;
      if (archive == null) {
        detail();
        return;
      }
      final jump = archive.jumpUrl;
      final bvid = archive.bvid;
      if (archive.type == 2) {
        if (jump != null && openSeriesLink(jump)) return;
        if (bvid != null) {
          final intro = await VideoHttp.videoIntro(bvid: bvid);
          if (intro.dataOrNull?.redirectUrl case final redirect?) {
            if (openSeriesLink(redirect)) return;
          }
        }
        if (jump != null && jump.isNotEmpty) {
          final redirect = await UrlUtils.parseRedirectUrl(jump.http2https);
          if (redirect != null && openSeriesLink(redirect)) return;
        }
      }
      if (bvid == null) {
        detail();
        return;
      }
      await _video(bvid, cover: archive.cover, title: archive.title);
    case 'DYNAMIC_TYPE_UGC_SEASON':
      final season = major?.ugcSeason;
      final aid = season?.aid;
      if (season == null || aid == null) {
        detail();
        return;
      }
      await _video(
        IdUtils.av2bv(aid),
        aid: aid,
        cover: season.cover,
        title: season.title,
      );
    case 'DYNAMIC_TYPE_ARTICLE':
      detail(article: true);
    case 'DYNAMIC_TYPE_PGC':
      SmartDialog.showToast(tr('utils.page_utils.showtoast_1500fed4'));
    case 'DYNAMIC_TYPE_LIVE' ||
        'DYNAMIC_TYPE_LIVE_RCMD' ||
        'DYNAMIC_TYPE_SUBSCRIPTION_NEW':
      final id = switch (item.type) {
        'DYNAMIC_TYPE_LIVE' => major?.live?.id,
        'DYNAMIC_TYPE_LIVE_RCMD' => major?.liveRcmd?.roomId,
        _ => major?.subscriptionNew?.liveRcmd?.content?.livePlayInfo?.roomId,
      };
      if (id == null) {
        detail();
      } else {
        nav.live(id);
      }
    case 'DYNAMIC_TYPE_PGC_UNION':
      if (major?.pgc?.epid case final id?) {
        openSeries(epId: id);
      } else {
        detail();
      }
    case 'DYNAMIC_TYPE_MEDIALIST':
      final list = major?.medialist;
      final url = list?.jumpUrl;
      if (list == null || url == null) {
        detail();
        return;
      }
      if (url.contains('medialist/detail/ml')) {
        nav.open(
          RouteId.favDetail,
          parameters: {'heroTag': '${list.cover}', 'mediaId': '${list.id}'},
        );
      } else {
        openLink(url.http2https);
      }
    case 'DYNAMIC_TYPE_COURSES_SEASON':
      if (major?.courses?.id case final id?) {
        openSeries(course: true, seasonId: id);
      } else {
        detail();
      }
    default:
      detail();
  }
}

Future<void> _video(
  String bvid, {
  int? aid,
  String? cover,
  String? title,
}) async {
  final part = await resolveVideoPart(bvid: bvid);
  if (part?.cid case final cid?) {
    openVideo(
      aid: aid,
      bvid: bvid,
      cid: cid,
      cover: cover,
      dimension: part!.dimension,
      title: title,
    );
  }
}
