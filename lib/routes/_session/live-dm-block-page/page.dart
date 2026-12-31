import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/features/live/presentation/blocks_page.dart';
import 'package:pilinarafuture/router/route_input.dart';

LiveDmBlockPage liveDmBlockPage(RouteInput input) => LiveDmBlockPage(
  roomId: input.params['roomId']!,
  apply: input.arguments as ApplyRoomBlocks?,
);
