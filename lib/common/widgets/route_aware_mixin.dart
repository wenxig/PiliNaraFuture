import 'package:flutter/widgets.dart';

final routeObserver = RouteObserver<PageRoute<dynamic>>();

mixin RouteAwareMixin<T extends StatefulWidget> on State<T>, RouteAware {
  PageRoute<dynamic>? _observed;
  PageRoute<dynamic>? get observedPage => _observed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (identical(route, _observed)) return;
    if (_observed != null) routeObserver.unsubscribe(this);
    _observed = route is PageRoute ? route : null;
    if (route is PageRoute) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }
}
