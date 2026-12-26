import 'package:pilinarafuture/pages/member/collection/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

CollectionHall memberCollection(RouteInput input) =>
    CollectionHall(args: input.arguments as CollectionArgs);
