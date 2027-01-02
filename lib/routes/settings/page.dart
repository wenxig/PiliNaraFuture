import 'package:flutter/widgets.dart' show Widget;

import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';

Widget setting(RouteInput input) {
  final id = input.params['node'];
  if (id != null) {
    final node = findSettingNode(id);
    if (node != null) return CatalogPage(group: node);
  }
  return const SettingPage();
}
