import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/routes/layout.dart';
import 'package:pilinarafuture/routes/not_found.dart';
import 'package:pilinarafuture/router/app_pages.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/router/browser_stub.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/router/browser_web.dart'
    as browser;
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/resolve.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
export 'package:pilinarafuture/router/route_id.dart';

export 'package:pilinarafuture/router/targets.dart';

final nav = AppNavigation();

class RouteParametersObserver extends NavigatorObserver {
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is GetPageRoute) {
      Get.parameters = topRoute.parameter ?? <String, String>{};
    }
  }
}

class AddressParser extends RouteInformationParser<RouteInformation> {
  const AddressParser();
  @override
  Future<RouteInformation> parseRouteInformation(
    RouteInformation routeInformation,
  ) => SynchronousFuture(routeInformation);
  @override
  RouteInformation restoreRouteInformation(RouteInformation configuration) =>
      configuration;
}

class _Visit {
  _Visit(this.address);
  Uri? address;
  bool installed = false;
  final result = Completer<dynamic>();
}

class _Entry extends Page<dynamic> {
  _Entry(
    this.input,
    this.number, {
    this.failure,
    this.retry,
    this.home,
    this.builder,
  }) : visit = _Visit(locationOf(input)),
       super(
         key: UniqueKey(),
         name: input.id.legacy,
         arguments: input.arguments,
       );
  final Widget Function(RouteInput)? builder;
  final RouteInput input;
  bool get isPlayback =>
      input.id == RouteId.videoV || input.id == RouteId.liveRoom;

  final int number;
  final String? failure;
  final VoidCallback? retry;
  final VoidCallback? home;
  final _Visit visit;
  Uri? get address => visit.address;
  set address(Uri? value) => visit.address = value;
  Completer<dynamic> get result => visit.result;
  @override
  Route<dynamic> createRoute(BuildContext context) {
    visit.installed = true;
    final route = GetPageRoute<dynamic>(
      settings: this,
      parameter: input.params,
      routeName: name,
      page: () {
        if (failure != null) {
          return RouteFailurePage(message: failure!, retry: retry, home: home!);
        }
        return (builder ?? pageFactories[input.id]!)(input.forVisit(number));
      },
    );
    route.popped.then((value) {
      if (!result.isCompleted) result.complete(value);
    });
    return route;
  }
}

class AppNavigation extends RouterDelegate<RouteInformation>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<RouteInformation> {
  AppNavigation({this.builder});
  final Widget Function(RouteInput)? builder;
  late final _pages = [
    _Entry(const RouteInput(RouteId.root), 0, builder: builder),
  ];
  final _pushed = <int>{};
  int _serial = 0;
  int _revision = 0;
  late final List<NavigatorObserver> observers;
  @override
  GlobalKey<NavigatorState> get navigatorKey => Get.key;
  @override
  RouteInformation get currentConfiguration {
    final current = _pages.lastWhere((p) => p.address != null);
    return RouteInformation(uri: current.address!, state: current.number);
  }

  void _report({bool replace = false}) {
    _revision++;
    final context = navigatorKey.currentContext;
    if (kIsWeb && context != null) {
      if (replace) {
        Router.neglect(context, notifyListeners);
      } else {
        Router.navigate(context, notifyListeners);
      }
    } else {
      notifyListeners();
    }
  }

  void Function(String?, String?)? restoreTabs;
  String? get mainTab => _pages.first.address?.queryParameters['main'];
  String? get homeTab => _pages.first.address?.queryParameters['tab'];

  void selectTab(String main, {String? tab, bool replace = false}) {
    if (!kIsWeb || _pages.length != 1) return;
    final uri = Uri(
      path: '/',
      queryParameters: {'main': main, if (main == 'home') 'tab': ?tab},
    );
    if (_pages.first.address == uri) return;
    _pages.first.address = uri;
    _report(replace: replace);
  }

  void _truncate(int length) {
    for (final page in _pages.skip(length)) {
      if (!page.visit.installed && !page.result.isCompleted)
        page.result.complete(null);
    }
    _pages.removeRange(length, _pages.length);
  }

  void home() {
    _truncate(1);
    _report(replace: true);
  }

  Future<void>? space(Object? mid, {int? fromViewAid}) {
    final id = mid is int ? mid : int.tryParse(mid.toString());
    if (id == null || id <= 0) return null;
    return open<void>(
      RouteId.member,
      parameters: {
        'mid': id.toString(),
        'from_view_aid': ?fromViewAid?.toString(),
      },
    );
  }

  Future<bool?>? results(String keyword, {int tab = 0, String? sourceTag}) {
    return push(
      searchResults(keyword, tab: tab, sourceTag: sourceTag),
      preventDuplicates: false,
    );
  }

  Future<R?>? push<R>(
    RouteTarget<R> target, {
    bool off = false,
    bool preventDuplicates = true,
  }) => open<R>(
    target.input.id,
    parameters: target.input.params,
    arguments: target.input.arguments,
    off: off,
    preventDuplicates: preventDuplicates,
  );

  Future<T?>? open<T>(
    RouteId id, {
    Object? arguments,
    Map<String, String>? parameters,
    bool off = false,
    bool preventDuplicates = true,
  }) {
    final input = RouteInput(
      id,
      params: parameters ?? const {},
      arguments: arguments,
    );
    if (id == RouteId.root) {
      home();
      return null;
    }
    final entry = _Entry(input, ++_serial, builder: builder);
    if ((id == RouteId.member || id == RouteId.searchResult) &&
        entry.address == null)
      return null;
    if (preventDuplicates &&
        _pages.last.input.id == id &&
        entry.address == _pages.last.address &&
        (arguments == null || arguments == _pages.last.arguments))
      return null;
    final previous = _pages.last;
    if (off && _pages.length > 1) {
      _truncate(_pages.length - 1);
    }
    if (entry.address != null && (!off || _pushed.contains(previous.number)))
      _pushed.add(entry.number);
    _pages.add(entry);
    if (entry.address == null) {
      _revision++;
      notifyListeners();
    } else {
      _report(replace: off);
    }
    return entry.result.future.then((value) => value as T?);
  }

  static bool isPlayback(RouteSettings settings) =>
      settings is _Entry && settings.isPlayback;

  // A PiP handoff removes intermediate routes without popping the active one.
  void detach(RouteSettings settings) {
    if (settings is _Entry && settings != _pages.last) {
      _pages.remove(settings);
      _pushed.remove(settings.number);
    }
  }

  Uri? addressFor(RouteSettings? settings) =>
      settings is _Entry ? settings.address : null;

  int? visitIdFor(RouteSettings? settings) =>
      settings is _Entry ? settings.number : null;

  void videoChanged(
    int? visitId,
    Map args, {
    required int aid,
    required int cid,
    int? epId,
  }) {
    final owner = _pages.last;
    if (owner.input.id != RouteId.videoV ||
        owner.number != visitId ||
        owner.address == null)
      return;
    final next = locationOf(
      RouteInput(
        RouteId.videoV,
        arguments: {
          'aid': aid,
          'bvid': IdUtils.av2bv(aid),
          'cid': cid,
          'epId': epId,
          'videoType': args['videoType'],
          'seasonId': args['seasonId'],
        },
      ),
    );
    if (next == null ||
        (args['aid'] == aid &&
            args['cid'] == cid &&
            owner.address?.path == next.path &&
            (owner.address!.queryParameters['cid'] == null ||
                owner.address!.queryParameters['cid'] == '$cid')))
      return;
    updateAddress(owner, next);
  }

  void updateAddress(RouteSettings? owner, Uri uri) {
    final page = _pages.last;
    if (owner != page || page.address == uri) return;
    page.address = uri;
    _report(replace: true);
  }

  @override
  Future<void> setNewRoutePath(RouteInformation configuration) async {
    final revision = ++_revision;
    final uri = configuration.uri;
    if (uri.hasScheme || uri.hasAuthority) {
      _truncate(1);
      return;
    }
    final index = _pages.indexWhere(
      (p) => p.number == configuration.state && p.address == uri,
    );
    if (index >= 0) {
      _truncate(index + 1);
      return;
    }
    if (uri.path == '/' || uri.path.isEmpty || uri.path == '/home') {
      final main = uri.path == '/home' ? 'home' : uri.queryParameters['main'];
      final tab = uri.queryParameters['tab'];
      _pages.first.address = Uri(
        path: '/',
        queryParameters: main == null
            ? null
            : {'main': main, if (main == 'home') 'tab': ?tab},
      );
      restoreTabs?.call(main, tab);
      _truncate(1);
      return;
    }
    final id = configuration.state is int
        ? configuration.state as int
        : ++_serial;
    if (id > _serial) _serial = id;
    try {
      final input = await resolveLocation(parseLocation(uri));
      if (revision != _revision) return;
      _pages.add(_Entry(input, id, builder: builder));
    } catch (error) {
      if (revision != _revision) return;
      _pages.add(
        _Entry(
          const RouteInput(RouteId.root),
          id,
          home: home,
          failure: error is FormatException ? error.message : '加载失败，请稍后重试',
          retry: () {
            _pages.removeLast();
            setNewRoutePath(configuration).then((_) {
              notifyListeners();
            });
          },
        )..address = uri,
      );
    }
  }

  void _removed(Page<Object?> page) {
    final wasTop = _pages.last == page;
    if (!_pages.remove(page)) return;
    _revision++;
    if (wasTop &&
        page is _Entry &&
        _pushed.contains(page.number) &&
        kIsWeb &&
        page.address != null &&
        _pages.isNotEmpty) {
      browser.back();
    } else {
      _report(replace: true);
    }
  }

  @override
  Widget build(BuildContext context) => rootLayout(
    key: navigatorKey,
    pages: _pages,
    onRemove: _removed,
    observers: observers,
  );
}
