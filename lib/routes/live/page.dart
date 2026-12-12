import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/pages/live/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:material_ui/material_ui.dart';

SimpleScaffold live(RouteInput _) => SimpleScaffold(
  appBar: AppBar(title: const Text('直播')),
  body: const ViewSafeArea(child: LivePage()),
);
