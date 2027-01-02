import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

/// Only the originating playback session may receive progress, and only
/// until the selected track changes or the source consumes the handoff.
typedef AudioOrigin = ({Volume? volume, void Function(Duration) position});

final class AudioRequest {
  AudioRequest({
    this.id,
    required this.oid,
    List<int>? subId,
    required this.itemType,
    required this.from,
    required this.heroTag,
    this.start,
    this.audioUrl,
    this.extraId,
    this.origin,
  }) : subId = List.unmodifiable(subId ?? [oid]);

  final int? id;
  final int oid;
  final List<int> subId;
  final int itemType;
  final PlaylistSource from;
  final String heroTag;
  final Duration? start;
  final String? audioUrl;
  final int? extraId;
  final AudioOrigin? origin;
}

const audioTarget = SessionRoute<AudioRequest, void>(RouteId.audio);
