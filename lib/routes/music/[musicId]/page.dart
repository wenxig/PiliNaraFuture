import 'package:pilinarafuture/pages/music/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

MusicDetailPage musicDetail(RouteInput input) =>
    MusicDetailPage(id: input.params['musicId']!);
