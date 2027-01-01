import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_service_mpris/audio_service_mpris.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/android_pip.dart';
import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/ios_pip.dart';
import 'package:pilinarafuture/playback/audio_focus.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/system_controls.dart';
import 'package:pilinarafuture/playback/window.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

final _videoCommands = PlaybackTransport(
  decoder: () => PlPlayerController.instance?.videoPlayerController,
  isPlaying: () => PlPlayerController.instance?.playerStatus.isPlaying ?? false,
  play: PlPlayerController.playIfExists,
  pause: PlPlayerController.pauseIfExists,
  interrupt: () => PlPlayerController.pauseIfExists(isInterrupt: true),
  seek: PlPlayerController.seekToIfExists,
  duck: (lower) => PlPlayerController.instance?.handleDuck(lower),
);

WindowPlayback _playbackWindow() => WindowPlayback(
  pause: () => PlPlayerController.instance?.pauseTemporarily(),
  resume: _videoCommands.play,
  onError: (type) => LoggerUtils.recordDiagnostic('窗口播放操作失败', {
    'errorType': type.toString(),
  }, enabled: prefs.read(K.enableLog)),
);

final _mobileWindow = _playbackWindow();

/// One observer above the navigator. The old page and its mini-player may
/// coexist during a transition and must never pause the decoder twice.
void mobilePlaybackLifecycle(AppLifecycleState state) {
  final player = PlPlayerController.instance;
  if (player == null) {
    _mobileWindow.cancel();
    return;
  }
  if (state == .resumed) {
    unawaited(_mobileWindow.show());
  } else if ((state == .paused || state == .detached) &&
      !player.continuePlayInBackground.peek() &&
      !player.inSystemPip) {
    _mobileWindow.hide();
  }
  player.backgroundAudio.lifecycle(state);
}

void _pipChanged(bool active) {
  final player = PlPlayerController.instance;
  if (player == null) return;
  // Android uses the Flutter surface for system PiP. iOS presents the
  // native texture separately and leaves the Flutter layout alone.
  if (PlatformUtils.isAndroid) player.isNativePip.value = active;
  if (active) unawaited(_mobileWindow.show());
  player.backgroundAudio.pipChanged(active);
}

Future<void> connectMobilePlayer() async {
  if (PlatformUtils.isAndroid) {
    listenForAndroidPip(Utils.channel, _pipChanged);
    await configureAndroidPlayback(prefs);
  } else if (PlatformUtils.isIOS) {
    await IOSPipHelper.init(
      onActive: _pipChanged,
      resumed: () =>
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
      onFailure: () =>
          SmartDialog.showToast(tr('utils.ios.pip_helper.showtoast_e8412d85')),
      onBackgroundClose: () {
        if (PlPlayerController.instance?.continuePlayInBackground.peek() ==
            false) {
          _videoCommands.pause();
        }
      },
      onPlayback: (playing) =>
          playing ? _videoCommands.play() : _videoCommands.pause(),
      onSkip: (interval) {
        if (PlPlayerController.instance case final player?) {
          _videoCommands.seek(
            Duration(milliseconds: player.positionInMilliseconds) + interval,
          );
        }
      },
    );
  }
}

/// The virtual Android video codec can accept a track and never produce a
/// picture. Leave physical devices and explicit decoder choices unchanged.
Future<void> configureAndroidPlayback(
  Settings settings, {
  Future<bool> Function()? isPhysical,
}) async {
  if (!settings.isAndroid) return;
  try {
    final actual = isPhysical == null
        ? (await DeviceInfoPlugin().androidInfo).isPhysicalDevice
        : await isPhysical();
    settings.configureAndroid(physicalDevice: actual);
  } on PlatformException {
    // The host did not report device capabilities. Keep its existing default.
  } on MissingPluginException {
    // Hosts without the optional probe also retain their default.
  }
}

void disconnectMobilePlayer() {
  _mobileWindow.cancel();
  if (PlatformUtils.isAndroid) listenForAndroidPip(Utils.channel, null);
  if (PlatformUtils.isIOS) IOSPipHelper.disconnect();
}

void connectDesktopPlayer(
  WindowController window, {
  required Future<void> Function() quit,
  required bool hasTray,
}) {
  window.init(
    onQuit: quit,
    hasTray: hasTray,
    updatePipBounds: (bounds) =>
        PlPlayerController.instance?.updatePipBounds(bounds) ?? false,
    playback: _playbackWindow(),
  );
}

void connectPlaybackTimer(Future<void> Function() quit) {
  playbackTimer.connect(
    video: _videoCommands,
    flush: () => PlPlayerController.instance?.flushProgress(),
    exit: quit,
    paused: () =>
        SmartDialog.showToast(tr('ui_metadata.shutdown_timer.paused')),
    failed: (type) => LoggerUtils.recordDiagnostic('定时播放操作失败', {
      'errorType': type.toString(),
    }, enabled: prefs.read(K.enableLog)),
  );
}

Future<void> installMediaSystem() async {
  final active = ActiveMedia(_videoCommands);
  final controls = await _initControls(active);
  mediaSystem = MediaSystem(
    controls,
    AudioFocus(
      active,
      mix: () => prefs.read(K.mixWithOthers),
      failed: (error) => LoggerUtils.recordDiagnostic('音频会话操作失败', {
        'errorType': error.runtimeType.toString(),
      }, enabled: prefs.read(K.enableLog)),
    ),
  );
}

SystemControls _controls(ActiveMedia media) {
  final controls = SystemControls(
    media,
    enableBackgroundPlay: prefs.read(K.enableBackgroundPlay),
    updatePip: (live, playing) {
      if (PlatformUtils.isAndroid &&
          (PiliAndroidHelper.isPipMode ||
              PlPlayerController.instance?.isAutoEnterPip == true)) {
        PiliAndroidHelper.updatePipActions(live, playing);
      }
    },
  );
  if (PlatformUtils.isAndroid &&
      DeviceUtils.sdkInt >= 36 &&
      PiliAndroidHelper.manufacturer?.toLowerCase() == 'vivo') {
    controls.androidPlaybackInfo.add(
      RemoteAndroidPlaybackInfo(
        volumeControlType: .fixed,
        maxVolume: 100,
        volume: 50,
      ),
    );
  }
  return controls;
}

Future<SystemControls> _initControls(ActiveMedia media) {
  if (PlatformUtils.isLinux) {
    AudioServiceMpris.init(
      dBusName: 'io.github.wenxig.pilinarafuture.audio',
      identity: Constants.appName,
      desktopEntry: 'io.github.wenxig.pilinarafuture',
      canGoNext: true,
      canGoPrevious: true,
      canPlay: true,
      canPause: true,
      canControl: true,
    );
  }
  return AudioService.init(
    builder: () => _controls(media),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'io.github.wenxig.pilinarafuture.audio',
      androidNotificationChannelName: 'Audio Service ${Constants.appName}',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      fastForwardInterval: Duration(seconds: 10),
      rewindInterval: Duration(seconds: 10),
      androidNotificationChannelDescription: 'Media notification channel',
      androidNotificationIcon: 'drawable/ic_notification_icon',
    ),
  );
}
