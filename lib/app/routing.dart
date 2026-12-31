import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/app/link_handler.dart';
import 'package:pilinarafuture/app/pages.dart';
import 'package:pilinarafuture/app/resolve.dart';
import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';

AppNavigation createAppNavigation() => AppNavigation(
  builder: (input) => pageFactories[input.id]!(input),
  resolve: resolveLocation,
  links: const AppLinkHandler(),
);

void configureNavigation(AppNavigation nav) {
  nav
    ..onAddressChanged = RouteRestoreService.instance.addressChanged
    ..observers = [
      GetObserver(null, Get.routing),
      RouteActivityObserver(nav.activity),
      routeStackObserver,
      routeObserver,
      RouteRestoreService.instance,
      FlutterSmartDialog.observer,
    ];
}
