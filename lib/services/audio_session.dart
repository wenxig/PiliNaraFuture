import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:audio_session/audio_session.dart';

class AudioSessionHandler {
  late AudioSession _session;
  late final Future<void> _ready;
  Future<void> _operations = Future.value();
  void Function()? _resume;

  AudioSessionHandler() {
    _ready = initSession();
  }

  Future<T> _queue<T>(Future<T> Function() operation) {
    final next = _operations.then((_) => _ready).then((_) => operation());
    _operations = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace _) => LoggerUtils.recordDiagnostic(
        '音频会话操作失败',
        {'errorType': error.runtimeType.toString()},
        enabled: Pref.enableLog,
      ),
    );
    return next;
  }

  Future<bool> setActive(bool active) => _queue(() {
    if (!active) _resume = null;
    if (active && _mixOnAndroid) return Future.value(true);
    return _session.setActive(active);
  });

  bool get _mixOnAndroid => PlatformUtils.isAndroid && Pref.mixWithOthers;

  Future<void> _configureSession() async {
    if (Pref.mixWithOthers && PlatformUtils.isIOS) {
      await _session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          avAudioSessionRouteSharingPolicy:
              AVAudioSessionRouteSharingPolicy.defaultPolicy,
          avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        ),
      );
    } else {
      await _session.configure(const AudioSessionConfiguration.music());
    }
  }

  Future<void> reconfigure() => _queue(() async {
    if (!PlatformUtils.isIOS && !PlatformUtils.isAndroid) return;
    final playing =
        videoPlayerServiceHandler?.isPlaying?.call() ??
        PlPlayerController.instance?.playerStatus.isPlaying ??
        false;
    _resume = null;
    await _session.setActive(false);
    if (_mixOnAndroid) {
      await PlPlayerController.instance?.handleDuck(false);
      return;
    }
    if (PlatformUtils.isIOS) await _configureSession();
    if (playing) await _session.setActive(true);
  });

  Future<void> initSession() async {
    _session = await AudioSession.instance;
    await _configureSession();
    _session.interruptionEventStream.listen(_onInterrupted);
    _session.becomingNoisyEventStream.listen((_) {
      _resume = null;
      final onPause = videoPlayerServiceHandler?.onPause;
      if (onPause != null) {
        onPause();
      } else {
        PlPlayerController.pauseIfExists();
      }
    });
  }

  void _onInterrupted(AudioInterruptionEvent event) {
    // Android may still deliver focus callbacks queued before we released it.
    if (_mixOnAndroid) return;
    final handler = videoPlayerServiceHandler;
    final player = PlPlayerController.instance;
    if (event.type == AudioInterruptionType.duck) {
      if (handler?.isPlaying == null &&
          player != null &&
          (!event.begin || player.playerStatus.isPlaying)) {
        player.handleDuck(event.begin);
      }
      return;
    }
    if (event.begin) {
      if (PlatformUtils.isIOS &&
          Pref.mixWithOthers &&
          event.type == AudioInterruptionType.pause) {
        return;
      }
      final isAudioPlaying = handler?.isPlaying;
      if (isAudioPlaying != null) {
        if (isAudioPlaying()) {
          final onPlay = handler!.onPlay;
          _resume = () {
            if (identical(videoPlayerServiceHandler?.onPlay, onPlay)) {
              onPlay?.call();
            }
          };
          (handler.onInterruptionPause ?? handler.onPause)?.call();
        }
      } else if (player != null && player.playerStatus.isPlaying) {
        final owner = PlPlayerController.playOwner;
        _resume = () {
          if (identical(PlPlayerController.instance, player) &&
              PlPlayerController.playOwner == owner &&
              videoPlayerServiceHandler?.isPlaying == null) {
            player.play();
          }
        };
        player.pause(isInterrupt: true);
      }
    } else {
      final resume = _resume;
      _resume = null;
      if (event.type == AudioInterruptionType.pause) resume?.call();
    }
  }
}
