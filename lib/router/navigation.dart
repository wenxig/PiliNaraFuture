import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/domain/page_motion.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/router/history_scroll.dart';
import 'package:pilinarafuture/router/links.dart';
import 'package:pilinarafuture/router/route_activity.dart';
import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/routes/layout.dart';
import 'package:pilinarafuture/routes/not_found.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';
import 'package:pilinarafuture/routes/space/[mid]/params.dart'
    show memberTarget;
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

import 'package:pilinarafuture/router/browser_stub.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/router/browser_web.dart'
    as browser;
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

export 'package:pilinarafuture/router/route_id.dart';

export 'package:pilinarafuture/router/targets.dart';

/// Installed once by the application before bootstrapping any feature.
late final AppNavigation nav;

Future<void> openLink(String url, {bool inApp = false, Map? parameters}) =>
    nav.links.open(url, inApp: inApp, parameters: parameters);

typedef PageFactory = Widget Function(RouteInput);
typedef RouteResolver = Future<RouteInput> Function(RouteInput);

/// Track the last visible page without retaining route data. A popup does not
/// count as a page entry, but replacing the page below one must be recorded.
final class RouteActivityObserver extends NavigatorObserver {
  RouteActivityObserver(this.activity);
  final RouteActivity activity;
  int? _visit;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute.settings case _Entry(:final instanceId, :final input)) {
      if (_visit != instanceId) activity.show(input.id);
      _visit = instanceId;
    } else if (topRoute is PageRoute) {
      _visit = null;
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
  bool pushed = false;
  final offsets = <String, double>{};
  final result = Completer<dynamic>();
}

class _AppPageRoute extends GetPageRoute<dynamic> {
  _AppPageRoute({super.settings, super.routeName, super.page});

  bool get _fade => settings is _Entry && (settings as _Entry).fade;

  RouteId get _id => (settings as _Entry).input.id;

  bool get hasAccent =>
      !_fade &&
      switch (_id) {
        RouteId.search ||
        RouteId.searchResult ||
        RouteId.member ||
        RouteId.liveRoom => true,
        _ => false,
      };

  // GetX 不会为相邻的原生 GetPageRoute 连接底页动画。
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      (nextRoute is _AppPageRoute && !nextRoute._fade && !_fade) ||
      super.canTransitionTo(nextRoute);

  // 快照会冻结播放器纹理和跟随路由进度的局部动效。
  @override
  bool get allowSnapshotting =>
      _id != RouteId.videoV &&
      _id != RouteId.liveRoom &&
      !hasAccent &&
      super.allowSnapshotting;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _fade ? null : super.delegatedTransition;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_fade) {
      return FadeTransition(opacity: animation, child: child);
    }
    return super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }

  @override
  Duration get transitionDuration =>
      AppMotion.reduced ? Duration.zero : super.transitionDuration;
}

/// Keep the platform transition and gesture controller in charge of the page.
/// Only the wrapped content moves relative to its toolbar or player.
class RouteAccent extends StatelessWidget {
  const RouteAccent({super.key, required this.child, this.sidePanel = false})
    : _field = false;

  const RouteAccent.searchField({super.key, required this.child})
    : sidePanel = false,
      _field = true;

  final bool _field;
  final bool sidePanel;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! _AppPageRoute) return child;
    final progress =
        route.hasAccent &&
            pageMotionOf(context) == PageMotion.native &&
            !MediaQuery.disableAnimationsOf(context)
        ? route.animation!.drive(
            CurveTween(curve: AppMotion.move),
          )
        : kAlwaysCompleteAnimation;
    if (_field) {
      return ScaleTransition(
        alignment: AlignmentDirectional.centerStart.resolve(
          Directionality.of(context),
        ),
        scale: progress.drive(Tween(begin: .9, end: 1.0)),
        child: FadeTransition(opacity: progress, child: child),
      );
    }
    if (route._id == RouteId.member) {
      return ScaleTransition(
        scale: progress.drive(Tween(begin: .88, end: 1.0)),
        child: child,
      );
    }
    final start = switch (route._id) {
      RouteId.search => const Offset(0, -16),
      RouteId.searchResult => Offset(
        Directionality.of(context) == TextDirection.rtl ? -24 : 24,
        0,
      ),
      RouteId.liveRoom => sidePanel ? const Offset(28, 0) : const Offset(0, 24),
      _ => Offset.zero,
    };
    return ClipRect(
      clipper: route._id == RouteId.search ? _SearchReveal(progress) : null,
      child: AnimatedBuilder(
        animation: progress,
        builder: (_, child) => Transform.translate(
          offset: start * (1 - progress.value),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

// Reveal the list without resizing the viewport or moving keyboard focus.
class _SearchReveal extends CustomClipper<Rect> {
  _SearchReveal(this.progress) : super(reclip: progress);
  final Animation<double> progress;

  @override
  Rect getClip(Size size) =>
      Offset.zero & Size(size.width, size.height * progress.value);

  @override
  bool shouldReclip(_SearchReveal oldClipper) =>
      oldClipper.progress != progress;
}

class _Entry extends Page<dynamic> {
  _Entry(
    this.input,
    this.number, {
    int? instanceId,
    this.failure,
    this.retry,
    this.home,
    required this.builder,
    this.fade = false,
  }) : instanceId = instanceId ?? number,
       visit = _Visit(locationOf(input)),
       super(
         key: UniqueKey(),
         name: input.id.legacy,
         arguments: input.arguments,
       );
  final PageFactory builder;
  final RouteInput input;
  final bool fade;
  bool get isPlayback =>
      input.id == RouteId.videoV || input.id == RouteId.liveRoom;

  // History can replay the same entry after its old player was disposed.
  final int number;
  final int instanceId;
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
    final route = _AppPageRoute(
      settings: this,
      routeName: name,
      page: () {
        if (failure != null) {
          return RouteFailurePage(message: failure!, retry: retry, home: home!);
        }
        return builder(input.forVisit(instanceId));
      },
    );
    route.popped.then((value) {
      if (!result.isCompleted) result.complete(value);
    });
    return route;
  }
}

class AppNavigation extends RouterDelegate<RouteInformation>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<RouteInformation>
    implements ScrollHistory {
  AppNavigation({
    required this.builder,
    this.resolve = _identity,
    this._links,
  });

  final LinkNavigation? _links;
  LinkNavigation get links =>
      _links ?? (throw StateError('No link handler was configured'));

  static Future<RouteInput> _identity(RouteInput input) =>
      SynchronousFuture(input);
  final activity = RouteActivity(appPerformance);
  final RouteResolver resolve;
  final PageFactory builder;
  late final _pages = [
    _Entry(const RouteInput(RouteId.root), 0, builder: builder),
  ];

  int _serial = 0;
  int _revision = 0;
  late final List<NavigatorObserver> observers;
  @override
  GlobalKey<NavigatorState> get navigatorKey => Get.key;
  @override
  RouteInformation get currentConfiguration {
    final current = _pages.lastWhere((p) => p.address != null);
    return RouteInformation(
      uri: current.address!,
      state: current.visit.offsets.isEmpty && !kIsWeb
          ? current.number
          : {
              'id': current.number,
              'pushed': current.visit.pushed,
              if (current.visit.offsets.isNotEmpty)
                'offsets': {...current.visit.offsets},
            },
    );
  }

  @override
  double scrollOffset(RouteSettings? owner, String tab) =>
      owner is _Entry ? owner.visit.offsets[tab] ?? 0 : 0;

  @override
  void saveOffset(RouteSettings? owner, String tab, double pixels) {
    if (owner is! _Entry ||
        owner != _pages.last ||
        owner.address == null ||
        !pixels.isFinite ||
        pixels < 0 ||
        owner.visit.offsets[tab] == pixels) {
      return;
    }
    owner.visit.offsets[tab] = pixels;
    // Scroll events must not invalidate an in-flight browser navigation.
    final context = navigatorKey.currentContext;
    if (kIsWeb && context != null) Router.neglect(context, notifyListeners);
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
      if (!page.visit.installed && !page.result.isCompleted) {
        page.result.complete(null);
      }
    }
    _pages.removeRange(length, _pages.length);
  }

  void videoToHome() {
    // 先让首页成为视频页的相邻路由，再 pop。一次性清栈时 Flutter
    // 会把 didPopNext 交给中间页，首页收不到视频页的退场动画。
    final top = routeStackObserver.topRoute;
    if (top != null && top.isCurrent && top.settings == _pages.last) {
      final intermediate = routeStackObserver.routesBelowWhile(
        top,
        (route) => !route.isFirst,
      );
      for (final route in intermediate) {
        detach(route.settings);
        navigatorKey.currentState!.removeRoute(route);
      }
    }
    home();
  }

  void home() {
    _truncate(1);
    _report(replace: true);
  }

  Future<void>? space(
    Object? mid, {
    int? fromViewAid,
    bool off = false,
    bool preventDuplicates = true,
  }) {
    final id = mid is int ? mid : int.tryParse(mid.toString());
    if (id == null || id <= 0) return null;
    return push(
      memberTarget(id, fromViewAid: fromViewAid),
      off: off,
      preventDuplicates: preventDuplicates,
    );
  }

  Future<bool?>? results(
    String keyword, {
    int tab = 0,
    String? sourceTag,
    bool off = false,
  }) {
    return push(
      searchResults(keyword, tab: tab, sourceTag: sourceTag),
      off: off,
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

  void live(int? roomId, {bool off = false}) {
    if (roomId == null) {
      return;
    }
    open(
      RouteId.liveRoom,
      arguments: roomId,
      off: off,
      preventDuplicates: off,
    );
  }

  Future<T?>? openAnother<T>(
    RouteId page, {
    Object? arguments,
    Map<String, String>? parameters,
    bool off = false,
  }) => open(
    page,
    arguments: arguments,
    parameters: parameters,
    preventDuplicates: false,
    off: off,
  );

  Future<T?>? open<T>(
    RouteId id, {
    Object? arguments,
    Map<String, String>? parameters,
    bool off = false,
    bool fade = false,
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
    final entry = _Entry(input, ++_serial, builder: builder, fade: fade);
    if ((id == RouteId.member || id == RouteId.searchResult) &&
        entry.address == null) {
      return null;
    }
    if (preventDuplicates &&
        _pages.last.input.id == id &&
        entry.address == _pages.last.address &&
        (arguments == null || arguments == _pages.last.arguments)) {
      return null;
    }
    final previous = _pages.last;
    if (off && _pages.length > 1) {
      _truncate(_pages.length - 1);
    }
    if (entry.address != null && (!off || previous.visit.pushed)) {
      entry.visit.pushed = true;
    }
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
    }
  }

  Uri? addressFor(RouteSettings? settings) =>
      settings is _Entry ? settings.address : null;

  int? visitIdFor(RouteSettings? settings) =>
      settings is _Entry ? settings.instanceId : null;

  void videoChanged(
    int? visitId,
    Map args, {
    required int aid,
    required int cid,
    int? epId,
  }) {
    final owner = _pages.last;
    if (owner.input.id != RouteId.videoV ||
        owner.instanceId != visitId ||
        owner.address == null) {
      return;
    }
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
                owner.address!.queryParameters['cid'] == '$cid'))) {
      return;
    }
    updateAddress(owner, next);
  }

  void Function(RouteSettings owner, Uri uri)? onAddressChanged;

  void updateAddress(RouteSettings? owner, Uri uri) {
    final page = _pages.last;
    if (owner != page || page.address == uri) return;
    page.address = uri;
    onAddressChanged?.call(page, uri);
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
    final state = configuration.state;
    final number = state is Map ? state['id'] : state;
    final index = _pages.indexWhere(
      (p) => p.number == number && p.address == uri,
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
    final id =
        number is int &&
            number > 0 &&
            number < 9007199254740991 &&
            !_pages.any((p) => p.number == number)
        ? number
        : ++_serial;
    if (id > _serial) _serial = id;
    try {
      final input = await resolve(parseLocation(uri));
      if (revision != _revision) return;
      final entry = _Entry(input, id, instanceId: ++_serial, builder: builder);
      if (state is Map && number == id) {
        entry.visit.pushed = state['pushed'] == true;
        if (state['offsets'] case final Map offsets) {
          for (final item in offsets.entries.take(16)) {
            final key = item.key;
            final value = item.value;
            if (key is String &&
                key.length <= 32 &&
                value is num &&
                value.isFinite &&
                value >= 0) {
              entry.visit.offsets[key] = value.toDouble();
            }
          }
        }
      }
      _pages.add(entry);
    } catch (error) {
      if (revision != _revision) return;
      _pages.add(
        _Entry(
          const RouteInput(RouteId.root),
          id,
          home: home,
          builder: builder,
          failure: error is FormatException ? error.message : '加载失败，请稍后重试',
          retry: () {
            if (_pages.last.number != id || _pages.last.failure == null) return;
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
        page.visit.pushed &&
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
