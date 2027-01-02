import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/pages/article/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

ArticlePage articlePage(RouteInput input) => ArticlePage(
  params: input.params,
  startAt: ReplyStart.from(input.arguments),
);
