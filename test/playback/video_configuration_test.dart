import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';

void main() {
  test('a disabled decoder remains off on the player and its texture', () {
    final software = videoConfiguration(null);
    expect(software.enableHardwareAcceleration, isFalse);
    expect(software.hwdec, 'no');
    expect(software.androidAttachSurfaceAfterVideoParameters, isFalse);
    final automatic = videoConfiguration('mediacodec,auto-safe');
    expect(automatic.enableHardwareAcceleration, isTrue);
    expect(automatic.hwdec, 'mediacodec,auto-safe');
    expect(automatic.androidAttachSurfaceAfterVideoParameters, isFalse);
  });

  test('keep audio and synchronization choices platform-specific', () {
    expect(
      videoPlayerConfiguration(
        videoSync: 'display-resample',
        androidAudioOutput: 'aaudio',
        autosync: '30',
      ).options,
      {'video-sync': 'display-resample', 'ao': 'aaudio', 'autosync': '30'},
    );
    expect(
      videoPlayerConfiguration(videoSync: 'audio', autosync: '0').options,
      {'video-sync': 'audio'},
    );
  });
}
