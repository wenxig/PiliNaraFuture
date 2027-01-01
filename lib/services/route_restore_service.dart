import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/models/common/fav_type.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/utils.dart';

class RouteRestoreService extends NavigatorObserver {
  static const _channel = MethodChannel('PiliNaraFuture');
  static final instance = RouteRestoreService();

  String? mainTab;
  String? homeTab;
  Map<String, dynamic>? _page;
  Map<String, dynamic>? _pendingPage;
  PageRoute<dynamic>? _topPage;

  Future<void> load() async {
    if (!PlatformUtils.isAndroid || !prefs.read(K.enableAndroidRouteRestore)) {
      return;
    }
    try {
      final raw = await _channel.invokeMethod<String>('getSavedNavigation');
      if (raw == null) return;
      final state = jsonDecode(raw);
      if (state is! Map || !const {1, 2}.contains(state['version'])) return;
      mainTab = state['mainTab'] as String?;
      homeTab = state['homeTab'] as String?;
      _pendingPage = state['version'] == 2
          ? decodeAddress(state['uri'], isVertical: state['isVertical'] == true)
          : state['page'] as Map<String, dynamic>?;
    } on Exception {
      // Android may launch without saved task state.
    } on TypeError {
      // Ignore malformed state from a previous version.
    }
  }

  @visibleForTesting
  static Map<String, dynamic>? decodeAddress(
    Object? raw, {
    bool isVertical = false,
  }) {
    if (raw is! String) return null;
    try {
      final input = parseLocation(Uri.parse(raw));
      if (input.id == RouteId.videoV) {
        final args = input.arguments as Map;
        if (isVertical && args['videoType'] == VideoType.ugc) {
          args['isVertical'] = true;
        }
        if (args['videoType'] == VideoType.pgc ||
            args['videoType'] == VideoType.pugv) {
          return {
            'route': '/videoV',
            'type': (args['videoType'] as VideoType).name,
            'epId': args['epId'],
            'seasonId': args['seasonId'],
          };
        }
      }
      return snapshot(
        RouteSettings(name: input.id.legacy, arguments: input.arguments),
        parameters: input.params,
      );
    } on FormatException {
      return null;
    }
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (!PlatformUtils.isAndroid || topRoute is! PageRoute) return;
    _topPage = topRoute;
    final pending = _pendingPage;
    _pendingPage = null;
    if (pending != null && topRoute.settings.name == '/') {
      _page = pending;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (identical(_topPage, topRoute) &&
            topRoute.isCurrent &&
            prefs.read(K.enableAndroidRouteRestore)) {
          _restore(pending);
        }
      });
    } else {
      _page = snapshot(
        topRoute.settings,
        parameters: RouteStackObserver.inputOf(topRoute.settings)?.params,
      );
    }
    unawaited(_save());
  }

  // Tab changes replace the current URL without triggering didChangeTop.
  void addressChanged(RouteSettings owner, Uri uri) {
    if (!PlatformUtils.isAndroid ||
        owner != _topPage?.settings ||
        owner.name == '/videoV') {
      return;
    }
    if (decodeAddress(uri.toString()) case final page?) {
      _page = page;
      unawaited(_save());
    }
  }

  void updateVideo(
    int? visitId,
    Map<dynamic, dynamic> args, {
    required int aid,
    required int cid,
    int? epId,
  }) {
    // Detached playback (audio, PiP or preloading) does not own an address.
    if (visitId == null) return;
    nav.videoChanged(visitId, args, aid: aid, cid: cid, epId: epId);
    if (!PlatformUtils.isAndroid ||
        nav.visitIdFor(_topPage?.settings) != visitId) {
      return;
    }
    _page = snapshot(
      RouteSettings(
        name: '/videoV',
        arguments: {...args, 'aid': aid, 'cid': cid, 'epId': epId},
      ),
    );
    unawaited(_save());
  }

  void updateTabs({String? main, String? home}) {
    if (!PlatformUtils.isAndroid) return;
    mainTab = main ?? mainTab;
    homeTab = home ?? homeTab;
    unawaited(_save());
  }

  void savePreferenceChange() => unawaited(_save());

  Future<void> _save() async {
    try {
      final uri = _page == null
          ? null
          : nav.addressFor(_topPage?.settings)?.toString();
      final useUri = uri != null && decodeAddress(uri) != null;
      await _channel.invokeMethod<void>(
        'setNavigation',
        prefs.read(K.enableAndroidRouteRestore)
            ? jsonEncode({
                'version': useUri ? 2 : 1,
                'mainTab': ?mainTab,
                'homeTab': ?homeTab,
                if (useUri) 'uri': uri else 'page': ?_page,
                if (useUri && _page?['isVertical'] == true) 'isVertical': true,
              })
            : null,
      );
    } on PlatformException {
      // The activity can detach while a navigation update is in flight.
    } on MissingPluginException {
      // No activity is attached to the engine.
    }
  }

  @visibleForTesting
  static Map<String, dynamic>? snapshot(
    RouteSettings settings, {
    Map<String, String>? parameters,
  }) {
    final uri = Uri.tryParse(settings.name ?? '');
    if (uri == null) return null;
    final args = settings.arguments;
    final map = args is Map ? args : const <Object?, Object?>{};
    parameters = {...uri.queryParameters, ...?parameters};
    final aid = map['aid'];
    final cid = map['cid'];
    final data = switch (uri.path) {
      '/videoV'
          when map['sourceType'] != SourceType.file &&
              aid is int &&
              aid > 0 &&
              cid is int &&
              cid > 0 =>
        {
          'aid': aid,
          'cid': cid,
          'type': map['videoType'] is VideoType
              ? (map['videoType'] as VideoType).name
              : null,
          'epId': map['epId'] is int ? map['epId'] : null,
          'seasonId': map['seasonId'] is int ? map['seasonId'] : null,
          'isVertical': map['isVertical'] == true,
        },
      '/liveRoom' => {
        'roomId': args is int
            ? args
            : (map['roomId'] ?? map['id']) is int
            ? map['roomId'] ?? map['id']
            : null,
      },
      '/member' => {'mid': parameters['mid']},
      '/searchResult' => {
        'keyword': parameters['keyword'],
        'tab': map['initIndex'] is int ? map['initIndex'] : 0,
      },
      '/favDetail' => {'mediaId': parameters['mediaId']},
      '/fav' => {'tab': args is int ? args : 0},
      '/history' ||
      '/later' ||
      '/download' ||
      '/dynamics' => <String, dynamic>{},
      _ => null,
    };
    return data == null ? null : {'route': uri.path, ...data};
  }

  static void _restore(Map<String, dynamic> page) {
    switch (page) {
      case {'route': '/videoV', 'type': 'pgc' || 'pugv'}
          when page['aid'] == null:
        if (page['type'] == 'pgc') {
          unawaited(
            openSeries(epId: page['epId'], seasonId: page['seasonId']),
          );
        } else {
          unawaited(
            openSeries(
              course: true,
              epId: page['epId'],
              seasonId: page['seasonId'],
            ),
          );
        }
      case {'route': '/videoV', 'aid': final int aid, 'cid': final int cid}
          when aid > 0 && cid > 0:
        switch (page['type']) {
          case 'pgc':
            if (page['epId'] case final int epId) {
              unawaited(openSeries(epId: epId));
            } else if (page['seasonId'] case final int seasonId) {
              unawaited(openSeries(seasonId: seasonId));
            }
          case 'pugv':
            if (page['epId'] case final int epId) {
              unawaited(openSeries(course: true, epId: epId, aid: aid));
            } else if (page['seasonId'] case final int seasonId) {
              unawaited(openSeries(course: true, seasonId: seasonId, aid: aid));
            }
          case 'ugc' || null:
            openVideo(
              aid: aid,
              cid: cid,
              isVertical: page['isVertical'] == true,
            );
        }
      case {'route': '/liveRoom', 'roomId': final int id} when id > 0:
        nav.live(id);
      case {'route': '/member', 'mid': final String mid}
          when (int.tryParse(mid) ?? 0) > 0:
        nav.space(mid);
      case {'route': '/searchResult', 'keyword': final String keyword}
          when keyword.isNotEmpty:
        final tab = page['tab'];
        nav.results(
          keyword,
          tab: tab is int && tab >= 0 && tab < SearchType.actives.length
              ? tab
              : 0,
        );
      case {'route': '/favDetail', 'mediaId': final String id}
          when (int.tryParse(id) ?? 0) > 0:
        nav.open<void>(
          RouteId.favDetail,
          parameters: {'mediaId': id, 'heroTag': Utils.makeHeroTag(id)},
        );
      case {'route': '/fav', 'tab': final int tab}:
        nav.open<void>(
          RouteId.fav,
          arguments: tab.clamp(0, FavTabType.values.length - 1),
        );
      case {'route': final String route}
          when const {
            '/history',
            '/later',
            '/download',
            '/dynamics',
          }.contains(route):
        nav.open<void>(RouteId.values.firstWhere((id) => id.legacy == route));
    }
  }
}
