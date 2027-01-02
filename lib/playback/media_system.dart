import 'package:pilinarafuture/playback/audio_focus.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/sleep_timer.dart';
import 'package:pilinarafuture/playback/system_controls.dart';

/// Installed by the native app host. Web and headless rooms have no OS controls.
MediaSystem? mediaSystem;

/// In-app playback also runs on platforms without system media controls.
final playbackTimer = PlaybackTimer();

void claimPlayback(MediaOwner owner, {SleepTransfer? transfer}) {
  playbackTimer.attach(owner, transfer: transfer);
  mediaSystem?.controls.activate(owner);
}

bool releasePlayback(MediaOwner owner) {
  playbackTimer.detach(owner);
  return mediaSystem?.controls.release(owner) ?? false;
}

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
