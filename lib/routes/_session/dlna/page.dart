import 'package:pilinarafuture/pages/dlna/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

DLNAPage dlna(RouteInput input) =>
    DLNAPage(url: input.params['url']!, title: input.params['title']);
