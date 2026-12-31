import 'package:pilinarafuture/playback/audio_focus.dart';
import 'package:pilinarafuture/playback/system_controls.dart';

/// Installed by the native app host. Web and headless rooms have no OS controls.
MediaSystem? mediaSystem;

final class MediaSystem {
  MediaSystem(this.controls, this.focus);

  final SystemControls controls;
  final AudioFocus focus;

  Future<void> close() async {
    if (identical(mediaSystem, this)) mediaSystem = null;
    if (controls.owner case final owner?) controls.release(owner);
    await focus.close();
  }
}
