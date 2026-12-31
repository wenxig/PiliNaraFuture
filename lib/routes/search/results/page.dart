import 'package:pilinarafuture/pages/search_result/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';

SearchResultPage searchResult(RouteInput input) => SearchResultPage(
  keyword: input.params['keyword']!,
  initialIndex: input.tab,
  origin: switch (input.arguments) {
    {'origin': final SearchOrigin origin} => origin,
    _ => null,
  },
);
