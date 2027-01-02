import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/models/video/play/url.dart' show Volume;

typedef ResolveAudio = Future<LoadingState<ListenSource>> Function(
  AudioTrack track,
);

final class ListenSource {
  const ListenSource(this.url, {this.volume, this.browser = false});
  final String url;
  final Volume? volume;
  final bool browser;
}
