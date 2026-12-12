import 'package:pilinarafuture/pages/search/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

SearchPage search(RouteInput input) =>
    SearchPage(text: input.params['text'], hintText: input.params['hintText']);
