import 'package:pilinarafuture/pages/article_list/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

ArticleListPage articleList(RouteInput input) =>
    ArticleListPage(id: input.params['id']!);
