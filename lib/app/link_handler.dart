import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/audio/presentation/navigation.dart';
import 'package:pilinarafuture/features/dynamics/presentation/ballot.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/favorites/presentation/navigation.dart';
import 'package:pilinarafuture/features/people/presentation/navigation.dart';
import 'package:pilinarafuture/features/people/presentation/real_name.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_type.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/router/links.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/bubble/input.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/input.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/parse_string.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/url_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

final class AppLinkHandler extends LinkNavigation {
  const AppLinkHandler();
  static final uriDigitRegExp = RegExp(r'/(\d+)');

  @override
  bool get preferExternal => prefs.read(K.openInBrowser);
  @override
  Future<void> launch(String url) => LinkOpener.open(url);

  @override
  void web(String url, {bool off = false}) {
    if (preferExternal) {
      launch(url);
    } else {
      nav.open<void>(
        RouteId.webview,
        parameters: {'url': url},
        arguments: const {'inApp': true},
        off: off,
      );
    }
  }

  @override
  Future<bool> routeUri(
    Uri uri, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
    int? businessId,
    int? oid,
  }) async {
    try {
      return await _route(
        uri,
        selfHandle: selfHandle,
        off: off,
        parameters: parameters,
        businessId: businessId,
        oid: oid,
      );
    } on FormatException {
      // A bad number or nested URI in an external link must not break the listener.
      return false;
    }
  }

  /// 路由跳转
  Future<bool> _route(
    Uri uri, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
    int? businessId,
    int? oid,
  }) async {
    // if (kDebugMode) debugPrint('onAppLink: $uri');

    final String scheme = uri.scheme;
    final String host = uri.host;
    final String path = uri.path;

    switch (scheme) {
      case 'bilibili':
        switch (host) {
          case 'root':
            nav.navigatorKey.currentState?.popUntil(
              (Route<dynamic> route) => route.isFirst,
            );
            return true;
          case 'pgc':
            // bilibili://pgc/season/ep/123456?h5_awaken_params=random
            String? id = uriDigitRegExp.firstMatch(path)?.group(1);
            if (id != null) {
              bool isEp = path.contains('/ep/');
              openSeries(
                seasonId: isEp ? null : id,
                epId: isEp ? .parse(id) : null,
                progress: linkVideoProgress(uri.queryParameters),
              );
              return true;
            }
            return false;
          case 'space':
            // bilibili://space/12345678?frommodule=XX&h5awaken=random
            String? mid = uriDigitRegExp.firstMatch(path)?.group(1);
            if (mid != null) {
              if (path.startsWith('/realname')) {
                final context = nav.navigatorKey.currentContext;
                if (context == null || !context.mounted) return false;
                showUserRealName(context, mid);
                return true;
              }
              nav.space(mid, off: off, preventDuplicates: false);
              return true;
            }
            return false;
          case 'video':
            // bilibili://video/12345678?page=0&h5awaken=random
            // bilibili://video/12345678?dm_progress=123000&cid=12345678&dmid=12345678
            // bilibili://video/{aid}/?comment_root_id=***&comment_secondary_id=***
            final queryParameters = uri.queryParameters;
            final (rootRpId, secondRpId) = parseCommentId(queryParameters);
            final aid = uriDigitRegExp.firstMatch(path)?.group(1);
            final bvid = IdUtils.bvRegex.firstMatch(path)?.group(0);
            if (aid != null || bvid != null) {
              final cid = queryParameters['cid'];
              if (cid != null) {
                openVideo(
                  aid: aid != null ? int.parse(aid) : null,
                  bvid: bvid,
                  cid: int.parse(cid),
                  progress: linkVideoProgress(queryParameters),
                  off: off,
                  rootRpId: rootRpId,
                  secondRpId: secondRpId,
                );
              } else {
                video(
                  aid != null ? int.parse(aid) : null,
                  bvid,
                  off: off,
                  progress: linkVideoProgress(queryParameters),
                  rootRpId: rootRpId,
                  secondRpId: secondRpId,
                );
              }
              return true;
            }
            return false;
          case 'live':
            // bilibili://live/12345678?extra_jump_from=1&from=1&is_room_feed=1&h5awaken=random
            String? roomId = uriDigitRegExp.firstMatch(path)?.group(1);
            if (roomId != null) {
              final number = int.tryParse(roomId);
              if (number == null) return false;
              nav.live(number, off: off);
              return true;
            }
            return false;
          case 'bangumi':
            // bilibili://bangumi/season/12345678?h5_awaken_params=random
            if (path.startsWith('/season')) {
              String? seasonId = uriDigitRegExp.firstMatch(path)?.group(1);
              if (seasonId != null) {
                openSeries(seasonId: seasonId, epId: null);
                return true;
              }
            }
            return false;
          case 'opus':
            bool hasMatch = _onPushDynDetail(uri, off);
            return hasMatch;
          case 'search':
            final keyword = uri.queryParameters['keyword'];
            if (keyword != null) {
              nav.results(keyword, off: off);
              return true;
            }
            nav.open<void>(RouteId.search);
            return true;
          case 'article':
            // bilibili://article/40679479?jump_opus=1&jump_opus_type=1&opus_type=article&h5awaken=random
            String? id = uriDigitRegExp.firstMatch(path)?.group(1);
            if (id != null) {
              nav.openAnother<void>(
                RouteId.articlePage,
                parameters: {'id': id, 'type': 'read'},
                off: off,
              );
              return true;
            }
            return false;
          case 'comment':
            if (path.startsWith("/detail/") || path.startsWith("/msg_fold/")) {
              // bilibili://comment/detail/17/832703053858603029/238686570016/?subType=0&anchor=238686628816&showEnter=1&extraIntentId=0&scene=1&enterName=%E6%9F%A5%E7%9C%8B%E5%8A%A8%E6%80%81%E8%AF%A6%E6%83%85&enterUri=bilibili://following/detail/832703053858603029
              // bilibili://comment/msg_fold/1/22222/33333/11111/?enterUri=bilibili://video/22222 //(aid)
              // bilibili://comment/msg_fold/11/22222/33333/11111/?enterUri=bilibili://following/detail/44444 (dynId)
              final pathSegs = uri.pathSegments;
              final queryParams = uri.queryParameters;
              final type = int.parse(pathSegs[1]); // business_id
              final oid = pathSegs[2]; // subject_id
              final rootRpId = commentId(pathSegs[3]);
              if (rootRpId == null) return false; // root_id // target_id
              final anchor = queryParams['anchor']; // comment_secondary_id
              final secondRpId = commentId(anchor);
              if (BiliUtils.isDynOrArticle(type)) {
                String? dynId;
                if (type == 17) {
                  dynId = oid;
                } else {
                  final enterUri = queryParams['enterUri'];
                  if (enterUri != null) {
                    dynId = uriDigitRegExp.firstMatch(enterUri)?.group(1);
                  }
                  if (dynId == null) return false;
                }
                openDynamicById(
                  id: dynId,
                  rootRpId: rootRpId,
                  secondRpId: secondRpId,
                );
              } else {
                if (type == 1) {
                  video(
                    int.parse(oid),
                    null,
                    rootRpId: rootRpId,
                    secondRpId: secondRpId,
                  );
                } else {
                  final enterUri = queryParams['enterUri'];
                  nav.push(
                    threadTarget(
                      ThreadInput.link(
                        oid: int.parse(oid),
                        rootId: rootRpId,
                        rpId: secondRpId,
                        type: type,
                        uri: enterUri != null
                            ? Uri.parse(enterUri)
                            : const [11, 16, 17].contains(type)
                            ? Uri(
                                scheme: 'bilibili',
                                host: 'following',
                                path: 'detail/$oid',
                              )
                            : null,
                      ),
                    ),
                  );
                }
              }
              return true;
            }
            return false;
          case 'following':
            // businessId == 17 => dynId == oid
            // bilibili://following/detail/832703053858603029 (dynId)
            // bilibili://following/detail/12345678?comment_root_id=654321\u0026comment_on=1
            String? cvid = RegExp(
              r'^/detail/cv(\d+)',
              caseSensitive: false,
            ).matchAsPrefix(path)?.group(1);
            if (cvid != null) {
              nav.openAnother<void>(
                RouteId.articlePage,
                parameters: {'id': cvid, 'type': 'read'},
                off: off,
              );
              return true;
            }
            if ((oid != null || BiliUtils.isDynOrArticle(businessId)) &&
                path.startsWith("/detail/")) {
              final queryParameters = uri.queryParameters;
              final dynId = uriDigitRegExp.firstMatch(path)?.group(1);
              final (rootRpId, secondRpId) = parseCommentId(queryParameters);
              if (dynId != null && rootRpId != null) {
                openDynamicById(
                  id: dynId,
                  rootRpId: rootRpId,
                  secondRpId: secondRpId,
                );
                return true;
              }
            }
            return _onPushDynDetail(uri, off);
          case 'album':
            String? rid = uriDigitRegExp.firstMatch(path)?.group(1);
            if (rid != null) {
              openDynamicById(rid: rid, off: off);
              return true;
            }
            return false;
          case 'medialist':
            String? mediaId = uriDigitRegExp.firstMatch(path)?.group(1);
            if (mediaId != null) {
              nav.openAnother<void>(
                RouteId.favDetail,
                parameters: {
                  'mediaId': mediaId,
                  'heroTag': Utils.makeHeroTag(mediaId),
                },
                off: off,
              );
              return true;
            }
            return false;
          // bilibili://browser/?url=https%3A%2F%2Fwww.bilibili.com%2F
          case 'browser':
            if (selfHandle) return false;
            final url = uri.queryParameters['url'];
            if (url != null) {
              _toWebview(url, off, parameters);
              return true;
            }
            return false;
          case bilibiliM:
            // bilibili://m.bilibili.com/topic-detail?topic_id=1028161&frommodule=H5&h5awaken=xxx
            final id = uri.queryParameters['topic_id'];
            if (id != null) {
              nav.openAnother<void>(
                RouteId.dynTopic,
                parameters: {'id': id},
                off: off,
              );
              return true;
            }
            return false;
          case 'cheese':
            // bilibili://cheese/season/123456
            String? seasonId = uriDigitRegExp.firstMatch(path)?.group(1);
            if (seasonId != null) {
              openSeries(course: true, seasonId: seasonId);
              return true;
            }
            return false;
          case 'history':
            nav.open<void>(RouteId.history);
            return true;
          case 'main':
            if (path.startsWith('/favorite')) {
              final tab = uri.queryParameters['tab'];
              final index = FavTabType.values.asNameMap()[tab]?.index ?? 0;
              nav.open<void>(RouteId.fav, arguments: index);
              return true;
            }
            return false;
          case 'livearea':
            nav.open<void>(RouteId.live);
            return true;
          case 'rank':
            nav.open<void>(RouteId.rank);
            return true;
          case 'login':
            nav.open<void>(RouteId.loginPage);
            return true;
          case 'music':
            if (path.startsWith('/playlist/')) {
              final mediaId = uriDigitRegExp.firstMatch(path)?.group(1);
              if (mediaId != null) {
                nav.open<void>(
                  RouteId.favDetail,
                  parameters: {
                    'mediaId': mediaId,
                    'heroTag': Utils.makeHeroTag(mediaId),
                  },
                );
                return true;
              }
            }
            return false;
          case 'download':
            nav.open<void>(RouteId.download);
            return true;
          default:
            if (!selfHandle) {
              // if (kDebugMode) debugPrint('$uri');
              SmartDialog.showToast(
                tr('utils.app_scheme.showtoast_221bc8e9', [uri]),
              );
            }
            return false;
        }
      case 'http' || 'https':
        return _fullPathPush(
          uri,
          selfHandle: selfHandle,
          off: off,
          parameters: parameters,
        );
      default:
        final aid = IdUtils.avRegexExact.matchAsPrefix(path)?.group(1);
        final bvid = IdUtils.bvRegexExact.matchAsPrefix(path)?.group(0);
        if (aid != null || bvid != null) {
          video(aid != null ? int.parse(aid) : null, bvid, off: off);
          return true;
        }
        if (!selfHandle) {
          // if (kDebugMode) debugPrint('$uri');
          SmartDialog.showToast(
            tr('utils.app_scheme.showtoast_221bc8e9', [uri]),
          );
        }
        return false;
    }
  }

  static const b23Tv = 'b23.tv';
  static const bilibili = 'bilibili.com';
  static const bilibiliM = 'm.$bilibili';
  static const bilibiliT = 't.$bilibili';
  static const bilibiliLive = 'live.$bilibili';
  static const bilibiliSpace = 'space.$bilibili';
  static const bilibiliSearch = 'search.$bilibili';
  static const bilibiliMusic = 'music.$bilibili';

  Future<bool> _fullPathPush(
    Uri uri, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
  }) async {
    // https://m.bilibili.com/bangumi/play/ss39708
    // https | m.bilibili.com | /bangumi/play/ss39708

    String host = uri.host;

    void launchURL() {
      if (!selfHandle) {
        _toWebview(uri.toString(), off, parameters);
      }
    }

    if (!matchesHost(host, bilibili) && !matchesHost(host, b23Tv)) {
      launchURL();
      return false;
    }

    // redirect
    if (matchesHost(host, b23Tv)) {
      String? redirectUrl = await UrlUtils.parseRedirectUrl(uri.toString());
      if (redirectUrl != null) {
        uri = Uri.parse(redirectUrl);
        host = uri.host;
      }
    }

    if (!matchesHost(host, bilibili)) {
      launchURL();
      return false;
    }

    final path = uri.path;
    late final queryParameters = uri.queryParameters;

    if (matchesHost(host, bilibiliT)) {
      if (_onPushDynDetail(uri, off)) {
        return true;
      } else if (path.startsWith('/vote')) {
        // t.bilibili.com/vote/h5/index?vote_id={{vote_id}}#/result
        if (queryParameters['vote_id'] case final voteIdStr?) {
          final voteId = int.tryParse(voteIdStr);
          if (voteId != null) {
            final context = nav.navigatorKey.currentContext;
            if (context == null || !context.mounted) return false;
            showVoteDialog(context, voteId);
            return true;
          }
        }
      }
      launchURL();
      return false;
    } else if (matchesHost(host, bilibiliLive)) {
      String? roomId = uriDigitRegExp.firstMatch(path)?.group(1);
      if (roomId != null) {
        final number = int.tryParse(roomId);
        if (number == null) return false;
        nav.live(number, off: off);
        return true;
      }
      launchURL();
      return false;
    } else if (matchesHost(host, bilibiliSpace)) {
      void toType({required String mid, required String? type}) {
        switch (type) {
          case 'follow':
            openMemberList(MemberList.following, mid: mid);
            break;
          case 'fans':
            openMemberList(MemberList.fans, mid: mid);
            break;
          case 'followed':
            openMemberList(MemberList.followed, mid: mid);
            break;
          default:
            nav.space(mid, off: off, preventDuplicates: false);
        }
      }

      // space.bilibili.com/h5/follow?mid={{mid}}&type={{type}}
      if (path.startsWith('/h5/follow')) {
        final mid = queryParameters['mid'];
        final type = queryParameters['type'];
        if (mid != null) {
          toType(mid: mid, type: type);
          return true;
        }
      }

      // space.bilibili.com/{{uid}}/lists/{{season_id}}
      // space.bilibili.com/{{uid}}/lists?sid={{season_id}}
      // space.bilibili.com/{{uid}}/channel/collectiondetail?sid={{season_id}}
      final sid =
          queryParameters['sid'] ??
          RegExp(r'lists/(\d+)').firstMatch(path)?.group(1);
      if (sid != null) {
        openSubscription(int.parse(sid));
        return true;
      }

      // space.bilibili.com/{{mid}}/relation/{{type}}
      final mid = uriDigitRegExp.firstMatch(path)?.group(1);
      final type = RegExp(r'relation/([a-z]+)').firstMatch(path)?.group(1);
      if (mid != null) {
        toType(mid: mid, type: type);
        return true;
      }
      launchURL();
      return false;
    } else if (matchesHost(host, bilibiliSearch)) {
      String? keyword = uri.queryParameters['keyword'];
      if (keyword != null) {
        nav.results(keyword, off: off);
        return true;
      }
      launchURL();
      return false;
    } else if (matchesHost(host, bilibiliMusic)) {
      // music.bilibili.com/pc/music-detail?music_id=MA***
      // music.bilibili.com/h5-music-detail?music_id=MA***
      if (path.contains('music-detail')) {
        final musicId = uri.queryParameters['music_id'];
        if (musicId != null && musicId.startsWith('MA')) {
          nav.openAnother<void>(
            RouteId.musicDetail,
            parameters: {'musicId': musicId},
          );
          return true;
        }
      }
      launchURL();
      return false;
    }

    final pathSegments = uri.pathSegments;
    if (pathSegments.isEmpty) {
      launchURL();
      return false;
    }
    final first = pathSegments.first;
    final String? area = const ['mobile', 'h5', 'v'].contains(first)
        ? pathSegments.elementAtOrNull(1)
        : first;
    // if (kDebugMode) debugPrint('area: $area');
    switch (area) {
      case 'note' || 'note-app':
        String? id = uri.queryParameters['cvid'];
        if (id != null) {
          nav.openAnother<void>(
            RouteId.articlePage,
            parameters: {'id': id, 'type': 'read'},
            off: off,
          );
          return true;
        }
        launchURL();
        return false;
      case 'dynamic' || 'opus':
        bool hasMatch = _onPushDynDetail(uri, off);
        if (!hasMatch) {
          launchURL();
        }
        return hasMatch;
      case 'playlist':
        // http://m.bilibili.com/playlist/pl12345678?bvid=BVxxxxxxxx&page_type=4
        String? mediaId = RegExp(
          r'/pl(\d+)',
          caseSensitive: false,
        ).firstMatch(path)?.group(1);
        String? bvid =
            uri.queryParameters['bvid'] ??
            IdUtils.bvRegex.firstMatch(path)?.group(0);
        if (bvid != null) {
          if (mediaId != null) {
            final res = await resolveVideoPart(bvid: bvid);
            final cid = res?.cid;
            if (cid != null) {
              openVideo(
                bvid: bvid,
                cid: cid,
                dimension: res!.dimension,
                // title: res.title,
                extraArguments: {
                  'sourceType': SourceType.playlist,
                  'favTitle': '播放列表',
                  'mediaId': mediaId,
                  'desc': true,
                  'isContinuePlaying': true,
                },
              );
            }
          } else {
            video(null, bvid, off: off);
          }
          return true;
        }
        launchURL();
        return false;
      case 'bangumi':
        // www.bilibili.com/bangumi/play/ep{eid}?start_progress={offset}&thumb_up_dm_id={dmid}
        // if (kDebugMode) debugPrint('番剧');
        bool hasMatch = openSeriesLink(
          path,
          progress: linkVideoProgress(uri.queryParameters),
        );
        if (hasMatch) {
          return true;
        }
        launchURL();
        return false;
      case 'video':
        // if (kDebugMode) debugPrint('投稿');
        final res = IdUtils.matchAvorBv(input: path);
        if (res.isNotEmpty) {
          final queryParameters = uri.queryParameters;
          final part = queryParameters['p'];
          final (rootRpId, secondRpId) = parseCommentId(queryParameters);
          video(
            res.av,
            res.bv,
            off: off,
            progress: linkVideoProgress(queryParameters),
            part: part,
            rootRpId: rootRpId,
            secondRpId: secondRpId,
          );
          return true;
        }
        launchURL();
        return false;
      case 'read':
        if (path.contains('readlist')) {
          String? id = RegExp(
            r'/rl(\d+)',
            caseSensitive: false,
          ).firstMatch(path)?.group(1);
          if (id != null) {
            nav.openAnother<void>(
              RouteId.articleList,
              parameters: {'id': id},
              off: off,
            );
            return true;
          }
          launchURL();
          return false;
        }
        // if (kDebugMode) debugPrint('专栏');
        String? id = RegExp(
          r'cv(\d+)',
          caseSensitive: false,
        ).firstMatch(path)?.group(1);
        if (id != null) {
          nav.openAnother<void>(
            RouteId.articlePage,
            parameters: {'id': id, 'type': 'read'},
            off: off,
          );
          return true;
        }
        launchURL();
        return false;
      case 'space':
        // if (kDebugMode) debugPrint('个人空间');
        String? mid = uriDigitRegExp.firstMatch(path)?.group(1);
        if (mid != null) {
          nav.space(mid, off: off, preventDuplicates: false);
          return true;
        }
        launchURL();
        return false;
      case 'medialist':
        String? mediaId = RegExp(r'/ml(\d+)').firstMatch(path)?.group(1);
        if (mediaId != null) {
          nav.openAnother<void>(
            RouteId.favDetail,
            parameters: {
              'mediaId': mediaId,
              'heroTag': Utils.makeHeroTag(mediaId),
            },
            off: off,
          );
          return true;
        }
        launchURL();
        return false;
      case 'topic' || 'topic-detail':
        String? id = uri.queryParameters['topic_id'];
        if (id != null) {
          nav.openAnother<void>(
            RouteId.dynTopic,
            parameters: {'id': id},
            off: off,
          );
          return true;
        }
        launchURL();
        return false;
      case 'comment':
        // https://www.bilibili.com/h5/comment/sub?oid=123456&pageType=1&root=87654321
        // https://www.bilibili.com/h5/comment/sub?oid=***&pageType=***&root=***&comment_secondary_id=***
        final queryParameters = uri.queryParameters;
        final oid = queryParameters['oid'];
        final root = queryParameters['root'];
        final pageType = queryParameters['pageType'];
        final commentSecondaryId = queryParameters[secondRpIdKey];
        if (oid != null && root != null) {
          final rootRpId = commentId(root);
          final secondRpId = commentId(commentSecondaryId);
          if (BiliUtils.isDynOrArticle(pageType)) {
            openDynamicById(
              id: oid,
              rootRpId: rootRpId,
              secondRpId: secondRpId,
            );
          } else {
            video(
              int.parse(oid),
              null,
              rootRpId: rootRpId,
              secondRpId: secondRpId,
            );
          }
          return true;
        }
        launchURL();
        return false;
      case 'match' || 'game':
        if (path.contains('match/data/detail') ||
            path.contains('match/singledata')) {
          String? cid = uriDigitRegExp.firstMatch(path)?.group(1);
          if (cid != null) {
            nav.openAnother<void>(
              RouteId.matchInfo,
              parameters: {'cid': cid},
              off: off,
            );
            return true;
          }
        }
        launchURL();
        return false;
      case 'cheese':
        // https://www.bilibili.com/cheese/play/ss123456
        bool hasMatch = openSeriesLink(path, isPgc: false);
        if (hasMatch) {
          return true;
        }
        launchURL();
        return false;
      case 'audio':
        // https://www.bilibili.com/audio/au123456
        String? oid = RegExp(
          r'/au(\d+)',
          caseSensitive: false,
        ).firstMatch(path)?.group(1);
        if (oid != null) {
          openAudio(
            itemType: 3,
            oid: int.parse(oid),
            from: PlaylistSource.AUDIO_CARD,
          );
          return true;
        }
        launchURL();
        return false;
      case 'bubble' || 'tribee':
        // https://www.bilibili.com/bubble/home/1
        // https://www.bilibili.com/tribee/home/1
        final id = uriDigitRegExp.firstMatch(path)?.group(1);
        if (id != null) {
          nav.push(bubbleTarget(id));
          return true;
        }
        launchURL();
        return false;
      case 'vote':
        // www.bilibili.com/h5/vote?vote_id=***&dynamic_id=***
        final queryParameters = uri.queryParameters;
        final voteId = parseIntOrNull(queryParameters['vote_id']);
        final dynamicId = queryParameters['dynamic_id'];
        if (voteId != null) {
          final context = nav.navigatorKey.currentContext;
          if (context == null || !context.mounted) return false;
          showVoteDialog(
            context,
            voteId,
            dynamicId: parseIntOrNull(dynamicId),
          );
          return true;
        }
        return false;
      default:
        final res = IdUtils.matchAvorBv(input: area?.split('?').first);
        if (res.isNotEmpty) {
          video(res.av, res.bv, off: off);
          return true;
        }
        launchURL();
        return false;
    }
  }

  static bool _onPushDynDetail(Uri uri, bool off) {
    String? id = uriDigitRegExp.firstMatch(uri.path)?.group(1);
    final queryParameters = uri.queryParameters;
    final isRid = queryParameters['type'] == '2';
    final (rootRpId, secondRpId) = parseCommentId(queryParameters);
    if (id != null) {
      openDynamicById(
        id: isRid ? null : id,
        rid: isRid ? id : null,
        off: off,
        rootRpId: rootRpId,
        secondRpId: secondRpId,
      );
      return true;
    }
    return false;
  }

  static void _toWebview(
    String url,
    bool off,
    Map<String, String>? parameters,
  ) {
    nav.openAnother<void>(
      RouteId.webview,
      parameters: {'url': url, ...?parameters},
      off: off,
    );
  }

  // 投稿跳转
  @override
  Future<void> video(
    int? aid,
    String? bvid, {
    bool showDialog = true,
    bool off = false,
    int? progress, // milliseconds
    String? part,
    VideoReplyPreview? preview,
    Int64? rootRpId,
    Int64? secondRpId,
  }) async {
    try {
      aid ??= IdUtils.bv2av(bvid!);
      bvid ??= IdUtils.av2bv(aid);
      if (showDialog) {
        SmartDialog.showLoading<void>(msg: tr('links.fetching'));
      }
      final res = await resolveVideoPart(
        bvid: bvid,
        aid: aid,
        part: parseIntOrNull(part),
      );
      final cid = res?.cid;
      if (showDialog) {
        SmartDialog.dismiss<void>();
      }
      if (cid != null) {
        openVideo(
          aid: aid,
          bvid: bvid,
          cid: cid,
          progress: progress,
          off: off,
          dimension: res!.dimension,
          extraArguments: preview == null ? null : {replyPreviewKey: preview},
          rootRpId: rootRpId,
          secondRpId: secondRpId,
        );
      }
    } catch (e) {
      if (showDialog) SmartDialog.dismiss<void>();
      SmartDialog.showToast(
        tr('utils.app_scheme.showtoast_9ade860d', [e.runtimeType]),
      );
    }
  }
}
