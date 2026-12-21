import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/pages/live/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:material_ui/material_ui.dart';

SimpleScaffold live(RouteInput _) => SimpleScaffold(
  appBar: AppBar(title: Text(tr('routes.live.page.text_e472b37c'))),
  body: const ViewSafeArea(child: LivePage()),
);
