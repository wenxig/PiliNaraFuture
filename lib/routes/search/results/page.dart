import 'package:pilinarafuture/pages/search_result/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

SearchResultPage searchResult(RouteInput input) => SearchResultPage(
  keyword: input.params['keyword']!,
  initialIndex: input.tab,
  sourceTag: input.params['tag'],
);
