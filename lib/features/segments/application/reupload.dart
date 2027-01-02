import 'package:pilinarafuture/domain/loading_state.dart';

/// The YouTube link belongs to the part that was active on tap. Re-check
/// ownership even after a previous part has resumed playing.
final class Reupload {
  const Reupload({
    required this.active,
    required this.lookup,
    required this.submit,
  });

  final bool Function() active;
  final Future<LoadingState<String>> Function() lookup;
  final Future<LoadingState<String>> Function(String youtubeId) submit;
}
