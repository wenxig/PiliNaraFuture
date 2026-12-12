import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/pages/rank/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:material_ui/material_ui.dart';

SimpleScaffold rank(RouteInput _) => SimpleScaffold(
  appBar: AppBar(title: const Text('排行榜')),
  body: const ViewSafeArea(child: RankPage()),
);
