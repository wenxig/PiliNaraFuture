import 'package:pilinarafuture/pages/live_area_detail/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

LiveAreaDetailPage liveAreaDetail(RouteInput input) => LiveAreaDetailPage(
  areaId: input.positive('areaId'),
  parentAreaId: input.positive('parentAreaId'),
  parentName: input.params['parentName'] ?? '直播分区',
);
