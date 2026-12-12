import 'package:pilinarafuture/pages/dynamics_topic/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

DynTopicPage dynTopic(RouteInput input) =>
    DynTopicPage(id: input.params['id']!, name: input.params['name']);
