import 'package:pilinarafuture/pages/danmaku/archive_page.dart';
import 'package:pilinarafuture/router/route_input.dart';

DanmakuArchivePage danmakuArchive(RouteInput input) =>
    DanmakuArchivePage(cid: int.tryParse(input.params['cid'] ?? ''));
