import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/pages/rank/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:material_ui/material_ui.dart';

SimpleScaffold rank(RouteInput _) => SimpleScaffold(
  appBar: AppBar(title: Text(tr('routes.rank.page.text_1ee95aa9'))),
  body: const ViewSafeArea(child: RankPage()),
);
