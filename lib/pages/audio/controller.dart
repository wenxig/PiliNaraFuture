import 'dart:async';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/audio/application/playback.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/application/source.dart';
import 'package:pilinarafuture/features/audio/data/playlist.dart';
import 'package:pilinarafuture/features/audio/data/stream.dart';
import 'package:pilinarafuture/features/favorites/presentation/actions.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/features/video/presentation/reactions.dart';
import 'package:pilinarafuture/grpc/audio.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart'
    show DetailItem, ThumbUpReq_ThumbType;
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/video/play/url.dart'
    as http_model
    show Volume;
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/main_reply/view.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/pages/sponsor_block/block_mixin.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/media.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show Player, PlayerConfiguration, PlaybackCommands;
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

class AudioController extends ViewModel
    with
        TripleMixin,
        FavMixin,
        BlockConfigMixin,
        BlockMixin,
        AudioNormalizationMixin {
  AudioController(
    AudioRequest request, {
    this.player,
    ReadPlaylist? read,
    ResolveAudio resolve = resolveAudio,
    Future<Player> Function() createPlayer = _createNativePlayer,
  }) : heroTag = request.heroTag,
       _origin = request.origin,
       _start = request.start,
       _initialAudio = request.audioUrl,
       _factory = createPlayer {
    queue = AudioQueue(
      initial: AudioTrack(
        oid: Int64(request.oid),
        subId: request.subId.map(Int64.new),
        itemType: request.itemType,
      ),
      read:
          read ??
          PlaylistSourceReader(
            id: Int64(request.id ?? request.oid),
            from: request.from,
            extraId: request.extraId == null ? null : Int64(request.extraId!),
          ).call,
      present: _updateCurrItem,
      failed: _failure,
    );
    _playback = AudioPlayback(
      queue: queue,
      session: PlaybackSession(observe: appPerformance.begin),
      resolve: resolve,
      prepare: _prepare,
      position: () => player?.state.position ?? Duration.zero,
      playing: () => player?.state.playing ?? false,
      ready: _onReady,
      play: onPlay,
      failed: _failure,
    );
  }
  late final AudioQueue queue;
  late final AudioPlayback _playback;
  final Future<Player> Function() _factory;
  final String? _initialAudio;

  static final Set<AudioController> _activeInstances = <AudioController>{};

  static void syncAllAudioNormalization() {
    for (final controller in _activeInstances) {
      controller.applyAudioNormalization();
    }
  }

  http_model.Volume? _currentVolume;

  void applyAudioNormalization() {
    final activePlayer = player;
    if (activePlayer == null || disposed) return;
    applyCombinedAudioFilters(
      activePlayer,
      config: Pref.audioNormalization,
      targetLufs: Pref.loudnessTarget,
      strength: Pref.loudnessStrength,
      volume: _currentVolume,
      fallbackConfig: Pref.fallbackNormalization,
      isLive: false,
    );
  }

  void applyVolumeCapped(double factor) {
    setVolumeCapped(player, factor, reapplyFilters: applyAudioNormalization);
  }

  Int64 get oid => queue.current.oid;
  List<Int64> get subId => queue.current.subId;
  int get itemType => queue.current.itemType;
  final String heroTag;
  late final _mediaOwner = MediaOwner.audio(
    heroTag,
    transport: PlaybackTransport(
      decoder: () => player,
      isPlaying: isPlaying,
      play: onPlay,
      pause: onPause,
      interrupt: () => onPause(isInterrupt: true),
      seek: onSeek,
    ),
    controls: (
      previous: playPrev,
      next: playNext,
      hasEpisodes: () =>
          queue.window.peek().items.length > 1 ||
          (audioItem.peek()?.parts.length ?? 0) > 1,
    ),
  );
  @override
  bool get isUgc => itemType == 1;

  final audioItem = Signal<DetailItem?>(null);

  @override
  Player? player;

  bool isDragging = false;
  final Signal<int> position = Signal<int>(0);
  final Signal<int> duration = Signal<int>(0);

  final playing = signal(false);

  List<StreamSubscription>? _subscriptions;

  final speed = signal(1.0);

  void setSpeed(double value) {
    speed.value = value;
    player?.setRate(value);
    _updatePlaybackState();
  }

  late final Signal<PlayRepeat> playMode = signal(Pref.audioPlayMode);

  @override
  bool get isLogin => activeAccounts.main.isLogin;

  final Duration? _start;
  AudioOrigin? _origin;

  double? _lastVolume;
  late final Signal<double> desktopVolume = Signal<double>(Pref.desktopVolume);

  Timer? _statusTimer;

  void _startStatusTimer() {
    _statusTimer?.cancel();
    _statusTimer = Timer(
      const Duration(milliseconds: 500),
      _updatePlaybackState,
    );
  }

  void _stopStatusTimer() {
    _statusTimer?.cancel();
    _statusTimer = null;
  }

  void toggleVolume() {
    if (_lastVolume == null) {
      _lastVolume = desktopVolume.value;
      setVolume(0, clearLastVolme: false);
    } else {
      setVolume(_lastVolume!);
    }
  }

  void setVolume(double volume, {bool clearLastVolme = true}) {
    if (clearLastVolme) {
      _lastVolume = null;
    }
    desktopVolume.value = volume;
    setVolumeCapped(player, volume, reapplyFilters: applyAudioNormalization);
  }

  void syncVolume([_]) {
    final volume = desktopVolume.value;
    final videoController = PlPlayerController.instance;
    if (videoController != null) {
      videoController.volume.value = volume;
      videoController.setVolumeCapped(
        videoController.videoPlayerController,
        volume,
        reapplyFilters: videoController.applyAudioNormalization,
      );
    }
    prefs.write(K.desktopVolume.to(volume.toPrecision(3)));
  }

  @override
  void initialize() {
    super.initialize();
    _activeInstances.add(this);
    claimPlayback(_mediaOwner);
    if (player case final attached?) {
      playing.value = attached.state.playing;
      _bindPlayerStreams();
      return;
    }

    unawaited(queue.reload());
    final url = _initialAudio;
    unawaited(
      _playback.start(
        source: url == null || url.isEmpty
            ? null
            : ListenSource(url, browser: true, volume: _origin?.volume),
        start: _start,
      ),
    );
  }

  bool isPlaying() =>
      _playback.pendingPlay.peek() ?? player?.state.playing ?? false;
  bool get showPlaying => _playback.pendingPlay.value ?? playing.value;

  Future<void> onPlay() async {
    if (disposed) return;
    final current = _playback.command(true);
    if (_playback.waiting) return;
    if (_playback.needsRetry) return _playback.retry();
    final decoder = player;
    if (decoder == null) return;
    final focus = mediaSystem?.focus.prepare(_mediaOwner, active: true);
    await decoder.play();
    if (current() && identical(decoder, player)) await focus?.call();
  }

  Future<void> onPause({bool isInterrupt = false}) async {
    if (disposed) return;
    final current = _playback.command(false);
    final decoder = player;
    final focus = isInterrupt
        ? null
        : mediaSystem?.focus.prepare(_mediaOwner, active: false);
    if (decoder != null && !_playback.replacing) await decoder.pause();
    if (current() && identical(decoder, player)) await focus?.call();
  }

  Future<void> playOrPause() => isPlaying() ? onPause() : onPlay();

  Future<void>? onSeek(Duration duration) {
    if (disposed || _playback.replacing) return null;
    if (kDebugMode) debugPrint('AudioController: onSeek to $duration');
    _origin?.position(duration);
    _updatePlaybackState(position: duration);
    return player?.seekMedia(duration);
  }

  void _updateCurrItem(DetailItem item) {
    audioItem.value = item;
    hasLike.value = item.stat.hasLike_7;
    coinNum.value = item.stat.hasCoin_8 ? 2 : 0;
    hasFav.value = item.stat.hasFav;
    mediaSystem?.controls.publish(
      _mediaOwner.listenTrack(item, queue.current.part.toInt()),
    );
    _updatePlaybackState();
  }

  void _failure(Failure error) {
    if (disposed || error.kind == FailureKind.cancelled) return;
    if (error.toString().isNotEmpty) {
      error.toast();
    } else {
      SmartDialog.showToast(tr('audio.playbackFailed'));
    }
  }

  Future<void> _prepare(
    SourceLoad load,
    ListenSource source,
    Duration? start,
  ) async {
    await _initPlayerIfNeeded();
    if (!load.current || disposed) return;
    final decoder = player!
      ..setMediaHeader(
        userAgent: source.browser ? BrowserUa.pc : Constants.userAgentApp,
        headers: {if (source.browser) 'Referer': HttpString.baseUrl},
      );
    await decoder.openMedia(
      playbackMedia((video: source.url, audio: null), start: start),
      play: false,
    );
  }

  void _onReady(ListenSource source, {required bool changed}) {
    if (changed) _origin = null;
    _currentVolume = source.volume;
    applyAudioNormalization();
    final state = player!.state;
    position.value = state.position.inSeconds;
    duration.value = state.duration.inSeconds;
    playing.value = state.playing;
    _playerStatus = state.playing ? PlayerStatus.playing : PlayerStatus.paused;
    if (isUgc && enableSponsorBlock && subId.isNotEmpty && oid > Int64.ZERO) {
      unawaited(
        querySponsorBlock(
          bvid: IdUtils.av2bv(oid.toInt()),
          cid: subId.first.toInt(),
        ),
      );
    } else {
      resetBlock();
    }
    _updatePlaybackState();
  }

  @override
  bool get canAutoSkip => !_playback.replacing;

  PlayerStatus _playerStatus = .paused;
  void _updatePlaybackState({Duration? position}) {
    if (disposed || player == null) return;
    mediaSystem?.controls.update(
      _mediaOwner,
      _playerStatus,
      false,
      false,
      position: position ?? player!.state.position,
      speed: speed.peek(),
    );
  }

  static Future<Player> _createNativePlayer() => Player.create(
    configuration: PlayerConfiguration(
      options: {
        if (PlatformUtils.isAndroid) 'ao': Pref.audioOutput,
        ...Pref.initBuffer(),
      },
    ),
  );

  Future<void> _initPlayerIfNeeded() async {
    if (player != null || disposed) return;
    final created = await _factory();
    var installed = false;
    try {
      if (disposed) return;
      await setVolumeCapped(
        created,
        PlatformUtils.isDesktop
            ? desktopVolume.peek()
            : (Pref.enableAppVolume ? 1.0 : Pref.playerVolume / 100),
        reapplyFilters: applyAudioNormalization,
      );
      if (disposed) return;
      if (speed.peek() != 1) await created.setRate(speed.peek());
      if (disposed) return;
      player = created;
      _bindPlayerStreams();
      installed = true;
    } finally {
      if (!installed) {
        if (identical(created, player)) player = null;
        await created.dispose();
      }
    }
  }

  void _bindPlayerStreams() {
    final stream = player!.stream;
    _subscriptions = [
      stream.position.listen((position) {
        if (disposed || isDragging || _playback.replacing) return;
        final seconds = position.inSeconds;
        if (seconds != this.position.value) {
          if (seconds == 0 && _playerStatus.isPlaying) {
            _updatePlaybackState(position: position);
          }
          this.position.value = seconds;
          _origin?.position(position);
        }
      }),
      stream.duration.listen((duration) {
        if (disposed || _playback.replacing) return;
        this.duration.value = duration.inSeconds;
      }),
      stream.playing.listen((playing) {
        if (disposed || _playback.replacing) return;
        this.playing.value = playing;
        if (playing) {
          _playerStatus = .playing;
          _stopStatusTimer();
          _updatePlaybackState();
        } else {
          _playerStatus = .paused;
          _startStatusTimer();
        }
      }),
      stream.buffering.listen((bool buffering) {
        if (disposed || _playback.replacing) return;
        if (!_playerStatus.isCompleted) {
          _stopStatusTimer();
          _updatePlaybackState();
        }
      }),
      stream.completed.listen((completed) {
        if (!completed || disposed || _playback.replacing) return;
        final dur = player?.state.duration;
        if (dur != null && dur > Duration.zero) _origin?.position(dur);
        _playerStatus = .completed;
        _startStatusTimer();
        if (playbackTimer.complete(_mediaOwner) || _playback.waiting) return;
        switch (playMode.peek()) {
          case PlayRepeat.listOrder:
            playNext();
          case PlayRepeat.singleCycle:
            unawaited(onPlay());
          case PlayRepeat.listCycle:
            unawaited(_playback.advance(forward: true, loop: true));
          case PlayRepeat.pause:
          case PlayRepeat.autoPlayRelated:
            break;
        }
      }),
    ];
  }

  @override
  Future<void> actionLikeVideo() async {
    if (!isLogin) {
      SmartDialog.showToast(tr('pages.audio.controller.showtoast_14a2c5dc'));
      return;
    }
    final newVal = !hasLike.value;
    final res = await AudioGrpc.audioThumbUp(
      oid: oid,
      subId: subId,
      itemType: itemType,
      type: newVal
          ? ThumbUpReq_ThumbType.LIKE
          : ThumbUpReq_ThumbType.CANCEL_LIKE,
    );
    if (res case Success(:final response)) {
      hasLike.value = newVal;
      try {
        audioItem.value!.stat
          ..hasLike_7 = newVal
          ..like += newVal ? 1 : -1;
        audioItem.notifyMutation();
      } catch (_) {}
      SmartDialog.showToast(response.message);
    } else {
      res.toast();
    }
  }

  @override
  Future<void> actionTriple() async {
    if (!isLogin) {
      SmartDialog.showToast(tr('pages.audio.controller.showtoast_14a2c5dc'));
      return;
    }
    final balance = coinBalances.main;
    final res = await AudioGrpc.audioTripleLike(
      oid: oid,
      subId: subId,
      itemType: itemType,
    );
    if (!identical(balance, coinBalances.main)) return;
    if (res case Success(:final response)) {
      hasLike.value = true;
      if (response.coinOk && !hasCoin) {
        coinNum.value = 2;
        balance.spend(2);
        try {
          audioItem.value!.stat
            ..hasCoin_8 = true
            ..coin += 2;
          audioItem.notifyMutation();
        } catch (_) {}
      }
      hasFav.value = true;
      if (!hasCoin) {
        SmartDialog.showToast(tr('pages.audio.controller.showtoast_d5ccb826'));
      } else {
        SmartDialog.showToast(tr('pages.audio.controller.showtoast_dc3a40a6'));
      }
    } else {
      res.toast();
    }
  }

  @override
  int get copyright => audioItem.value?.arc.copyright ?? 1;

  @override
  Object? get coinTarget =>
      audioItem.peek() == null ? null : (oid, itemType, subId.firstOrNull);

  @override
  Future<LoadingState<void>> sendCoins(CoinChoice choice) =>
      AudioGrpc.audioCoinAdd(
        oid: oid,
        subId: List.of(subId),
        itemType: itemType,
        num: choice.count,
        thumbUp: choice.like,
      );

  @override
  void showCoinResult(CoinChoice choice, LoadingState<void> res) {
    if (!res.isSuccess) {
      res.toast();
      return;
    }
    final updateLike = !hasLike.peek() && choice.like;
    final stat = audioItem.peek()!.stat
      ..hasCoin_8 = true
      ..coin += choice.count;
    if (updateLike) {
      hasLike.value = true;
      stat
        ..hasLike_7 = true
        ..like += 1;
    }
    coinNum.value += choice.count;
    audioItem.notifyMutation();
  }

  void showReply() {
    final item = oid;
    MainReplyPage.toMainReplyPage(
      oid: item.toInt(),
      replyType: isUgc ? 1 : 14,
      playback: ReplyPlayback(
        active: () => !disposed && oid == item,
        durationMs: () => timeLength ?? 0,
        position: () => Duration(milliseconds: currPosInMilliseconds),
        seek: seekTo,
      ),
    );
  }

  void actionShareVideo(BuildContext context) {
    final audioUrl = isUgc
        ? '${HttpString.baseUrl}/video/${IdUtils.av2bv(oid.toInt())}'
        : '${HttpString.baseUrl}/audio/au$oid';
    showAppDialog(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          DialogOption(
            child: Text(
              tr('pages.audio.controller.text_8e86f9b1'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              finishRoute(dialogContext);
              Utils.copyText(audioUrl);
            },
          ),
          DialogOption(
            child: Text(
              tr('pages.audio.controller.text_be06288e'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              finishRoute(dialogContext);
              PiliAndroidHelper.openUrl(audioUrl);
            },
          ),
          DialogOption(
            child: Text(
              tr('pages.audio.controller.text_1a24caba'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              finishRoute(dialogContext);
              if (audioItem.value case DetailItem(:final arc, :final owner)) {
                ShareUtils.shareText(
                  '${arc.title} '
                  'UP主: ${owner.name}'
                  ' - $audioUrl',
                );
              }
            },
          ),
          if (isLogin)
            DialogOption(
              child: Text(
                tr('pages.audio.controller.text_d8216c17'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () {
                finishRoute(dialogContext);
                if (audioItem.value case DetailItem(:final arc, :final owner)) {
                  showAppSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    enableDrag: false,
                    builder: (context) => RepostPanel(
                      rid: oid.toInt(),
                      dynType: isUgc ? 8 : 256,
                      pic: arc.cover,
                      title: arc.title,
                      uname: owner.name,
                    ),
                  );
                }
              },
            ),
          if (isUgc && isLogin)
            DialogOption(
              child: Text(
                tr('pages.audio.controller.text_49a4223a'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () {
                finishRoute(dialogContext);
                if (audioItem.value case DetailItem(:final arc, :final owner)) {
                  try {
                    showPrivateShare(
                      context,
                      content: {
                        "id": oid.toString(),
                        "title": arc.title,
                        "headline": arc.title,
                        "source": 5,
                        "thumb": arc.cover,
                        "author": owner.name,
                        "author_id": owner.mid.toString(),
                      },
                    );
                  } catch (e) {
                    SmartDialog.showToast(e.toString());
                  }
                }
              },
            ),
        ],
      ),
    );
  }

  void playPrev() => unawaited(_playback.advance(forward: false));
  void playNext() => unawaited(_playback.advance(forward: true));
  void playSelection(AudioTrack choice) => unawaited(_playback.select(choice));

  @override
  (Object, int) get getFavRidType => (oid, isUgc ? 2 : 12);

  @override
  bool get favoriteActive => !disposed;
  @override
  void updateFavCount(int count) {
    try {
      audioItem.value!.stat
        ..hasFav = count > 0
        ..favourite += count;
      audioItem.notifyMutation();
    } catch (_) {}
  }

  @override
  BlockConfigMixin get blockConfig => this;

  @override
  int get currPosInMilliseconds => player?.state.position.inMilliseconds ?? 0;

  @override
  int? get timeLength => player?.state.duration.inMilliseconds ?? 0;

  @override
  Future<void>? seekTo(Duration duration, {bool userInitiated = true}) =>
      onSeek(duration);

  @override
  bool get autoPlay => true;

  @override
  bool get preInitPlayer => true;

  @override
  void release() {
    _playback.close();
    _activeInstances.remove(this);
    _origin = null;
    closeSegments();
    _stopStatusTimer();
    releasePlayback(_mediaOwner);
    _subscriptions?.forEach((e) => e.cancel());
    _subscriptions?.clear();
    _subscriptions = null;
    player?.dispose();
    player = null;
    super.release();
  }
}
