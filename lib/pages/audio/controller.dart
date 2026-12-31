import 'dart:async';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/audio.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart'
    show
        DetailItem,
        PlayURLResp,
        PlaylistSource,
        PlayInfo,
        ThumbUpReq_ThumbType,
        ListOrder,
        DashItem,
        ResponseUrl;
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/video/play/url.dart'
    as http_model
    show Volume;
import 'package:pilinarafuture/pages/common/common_intro_controller.dart'
    show FavMixin;
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/main_reply/view.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/pages/sponsor_block/block_mixin.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/triple_mixin.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_status.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/services/shutdown_timer_service.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

class AudioController extends GetxController
    with
        GetTickerProviderStateMixin,
        TripleMixin,
        FavMixin,
        BlockConfigMixin,
        BlockMixin,
        AudioNormalizationMixin {
  AudioController(AudioRequest request)
    : oid = Int64(request.oid),
      id = Int64(request.id ?? request.oid),
      subId = request.subId.map(Int64.new).toList(),
      itemType = request.itemType,
      from = request.from,
      heroTag = request.heroTag,
      _start = request.start,
      _initialAudio = request.audioUrl,
      extraId = request.extraId == null ? null : Int64(request.extraId!);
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
    if (activePlayer == null || isClosed) return;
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

  Int64 id;
  Int64 oid;
  List<Int64> subId;
  int itemType;
  Int64? extraId;
  final PlaylistSource from;
  final String heroTag;
  @override
  late final bool isUgc = itemType == 1;

  final audioItem = Signal<DetailItem?>(null);

  bool _hasInit = false;
  @override
  Player? player;
  late int cacheAudioQa;

  late bool isDragging = false;
  final Signal<int> position = Signal<int>(0);
  final Signal<int> duration = Signal<int>(0);

  late final AnimationController animController;

  List<StreamSubscription>? _subscriptions;

  int? index;
  List<DetailItem>? playlist;

  late double speed = 1.0;

  void setSpeed(double value) {
    if (player case final player?) {
      speed = value;
      player.setRate(value);
      _updatePlaybackState();
    }
  }

  late final Signal<PlayRepeat> playMode = signal(Pref.audioPlayMode);

  @override
  late final isLogin = activeAccounts.main.isLogin;

  Duration? _start;
  VideoDetailController? _videoDetailController;

  String? _prev;
  String? _next;
  bool get reachStart => _prev == null;

  ListOrder order = ListOrder.ORDER_NORMAL;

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
  void onInit() {
    super.onInit();
    _activeInstances.add(this);
    if (Get.isRegistered<VideoDetailController>(tag: heroTag)) {
      _videoDetailController = Get.find<VideoDetailController>(tag: heroTag);
    }

    _queryPlayList(isInit: true);

    final audioUrl = _initialAudio;
    final hasAudioUrl = audioUrl != null;
    if (hasAudioUrl) {
      _querySponsorBlock();
      _onOpenMedia(
        audioUrl,
        ua: BrowserUa.pc,
        referer: HttpString.baseUrl,
        volume: _videoDetailController?.volume,
      );
    }
    ConnectivityUtils.isWiFi.then((isWiFi) {
      cacheAudioQa = isWiFi ? Pref.defaultAudioQa : Pref.defaultAudioQaCellular;
      if (!hasAudioUrl) {
        _queryPlayUrl();
      }
    });
    videoPlayerServiceHandler
      ?..onPlay = onPlay
      ..onPause = onPause
      ..onInterruptionPause = (() => onPause(isInterrupt: true))
      ..onSeek = onSeek
      ..onSkipToNext = playNext
      ..onSkipToPrevious = playPrev
      ..isPlaying = () => player?.state.playing ?? false;

    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    if (shutdownTimerService.isActive) {
      shutdownTimerService
        ..onPause = onPause
        ..isPlaying = isPlaying;
    }
  }

  bool isPlaying() {
    return player?.state.playing ?? false;
  }

  Future<void>? onPlay() async {
    if (player == null) return;
    await player?.play();
    await audioSessionHandler?.setActive(true);
  }

  Future<void>? onPause({bool isInterrupt = false}) async {
    if (player == null) return;
    await player?.pause();
    if (!isInterrupt) await audioSessionHandler?.setActive(false);
  }

  Future<void>? playOrPause() {
    if (player == null) return null;
    if (player!.state.playing) {
      return onPause();
    } else {
      return onPlay();
    }
  }

  Future<void>? onSeek(Duration duration) {
    if (kDebugMode) debugPrint('AudioController: onSeek to $duration');
    _videoDetailController?.syncPositionFromAudio(duration);
    _updatePlaybackState(position: duration);
    return player?.seekMedia(duration);
  }

  void _updateCurrItem(DetailItem item) {
    audioItem.value = item;
    hasLike.value = item.stat.hasLike_7;
    coinNum.value = item.stat.hasCoin_8 ? 2 : 0;
    hasFav.value = item.stat.hasFav;
    videoPlayerServiceHandler?.onVideoDetailChange(
      item,
      (subId.firstOrNull ?? oid).toInt(),
      heroTag,
    );
  }

  Future<void> _queryPlayList({
    bool isInit = false,
    bool isLoadPrev = false,
    bool isLoadNext = false,
  }) async {
    final res = await AudioGrpc.audioPlayList(
      id: id,
      oid: isInit ? oid : null,
      subId: isInit ? subId : null,
      itemType: isInit ? itemType : null,
      from: isInit ? from : null,
      next: isLoadPrev
          ? _prev
          : isLoadNext
          ? _next
          : null,
      extraId: extraId,
      order: order,
    );
    if (res case Success(:final response)) {
      if (isInit) {
        late final paginationReply = response.paginationReply;
        _prev = response.reachStart ? null : paginationReply.prev;
        _next = response.reachEnd ? null : paginationReply.next;
        final index = response.list.indexWhere((e) => e.item.oid == oid);
        if (index != -1) {
          this.index = index;
          playlist = response.list;
          _updateCurrItem(response.list[index]);
          if (response.list.length > 1) {
            _updatePlaybackState();
          }
        }
      } else if (isLoadPrev) {
        _prev = response.reachStart ? null : response.paginationReply.prev;
        if (response.list.isNotEmpty) {
          index += response.list.length;
          playlist?.insertAll(0, response.list);
        }
      } else if (isLoadNext) {
        _next = response.reachEnd ? null : response.paginationReply.next;
        if (response.list.isNotEmpty) {
          playlist?.addAll(response.list);
        }
      }
    } else {
      res.toast();
    }
  }

  @pragma('vm:notify-debugger-on-exception')
  void _querySponsorBlock() {
    if (isUgc && enableSponsorBlock) {
      try {
        final bvid = IdUtils.av2bv(oid.toInt());
        final cid = subId.first.toInt();
        querySponsorBlock(bvid: bvid, cid: cid);
      } catch (_) {}
    }
  }

  Future<bool> _queryPlayUrl() async {
    _querySponsorBlock();
    final res = await AudioGrpc.audioPlayUrl(
      itemType: itemType,
      oid: oid,
      subId: subId,
    );
    if (res case Success(:final response)) {
      _onPlay(response);
      return true;
    } else {
      res.toast();
      return false;
    }
  }

  void _onPlay(PlayURLResp data) {
    final PlayInfo? playInfo = data.playerInfo.values.firstOrNull;
    if (playInfo != null) {
      http_model.Volume? volume;
      if (playInfo.hasVolume()) {
        final volumeInfo = playInfo.volume;
        volume = http_model.Volume(
          measuredI: volumeInfo.measuredI,
          measuredLra: volumeInfo.measuredLra,
          measuredTp: volumeInfo.measuredTp,
          measuredThreshold: volumeInfo.measuredThreshold,
          targetOffset: volumeInfo.targetOffset,
          targetI: volumeInfo.targetI,
          targetTp: volumeInfo.targetTp,
        );
      }
      if (playInfo.hasPlayDash()) {
        final playDash = playInfo.playDash;
        final audios = playDash.audio;
        if (audios.isEmpty) {
          return;
        }
        position.value = 0;
        final audio = audios.findTargetMedia((e) => e.id, cacheAudioQa);
        _onOpenMedia(VideoUtils.getCdnUrl(audio.playUrls), volume: volume);
      } else if (playInfo.hasPlayUrl()) {
        final playUrl = playInfo.playUrl;
        final durls = playUrl.durl;
        if (durls.isEmpty) {
          return;
        }
        final durl = durls.first;
        position.value = 0;
        _onOpenMedia(VideoUtils.getCdnUrl(durl.playUrls), volume: volume);
      }
    }
  }

  Future<void> _onOpenMedia(
    String url, {
    String ua = Constants.userAgentApp,
    String? referer,
    http_model.Volume? volume,
  }) async {
    _currentVolume = volume;
    await _initPlayerIfNeeded();
    final activePlayer = player;
    if (activePlayer == null) return;
    activePlayer.setMediaHeader(
      userAgent: ua,
      // mpv cannot clear referer option
      headers: {'Referer': ?referer},
    );
    await activePlayer.openMedia(
      Media(url, start: _start, extras: NetworkProxy.mediaOptions(url)),
      play: false,
    );
    applyAudioNormalization();
    await onPlay();
    _start = null;
  }

  PlayerStatus _playerStatus = .paused;
  void _updatePlaybackState({Duration? position, String? debugLabel}) {
    videoPlayerServiceHandler?.onUpdateState(
      _playerStatus,
      false,
      false,
      position: position ?? player!.state.position,
      speed: speed,
      debugLabel: debugLabel,
    );
  }

  Future<void> _initPlayerIfNeeded() async {
    if (_hasInit) return;
    _hasInit = true;
    assert(player == null, _subscriptions = null);
    player = await Player.create(
      configuration: PlayerConfiguration(
        options: {
          if (PlatformUtils.isAndroid) 'ao': Pref.audioOutput,
          ...Pref.initBuffer(),
        },
      ),
    );
    if (isClosed) {
      player!.dispose();
      player = null;
      return;
    }
    // >100% 的音量走 af 增益+限幅，避免直接放大 mpv volume 导致削波
    await setVolumeCapped(
      player,
      PlatformUtils.isDesktop
          ? desktopVolume.value
          : (Pref.enableAppVolume ? 1.0 : Pref.playerVolume / 100),
      reapplyFilters: applyAudioNormalization,
    );
    _bindPlayerStreams();
  }

  @visibleForTesting
  void attachForTesting({
    required Player testPlayer,
    VideoDetailController? videoDetailController,
  }) {
    _hasInit = true;
    player = testPlayer;
    _videoDetailController = videoDetailController;
    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _bindPlayerStreams();
  }

  void _bindPlayerStreams() {
    final stream = player!.stream;
    _subscriptions = [
      stream.position.listen((position) {
        if (isDragging) return;
        final seconds = position.inSeconds;
        if (seconds != this.position.value) {
          if (seconds == 0 && _playerStatus.isPlaying) {
            _updatePlaybackState(position: position);
          }
          this.position.value = seconds;
          _videoDetailController?.syncPositionFromAudio(position);
        }
      }),
      stream.duration.listen((duration) {
        this.duration.value = duration.inSeconds;
      }),
      stream.playing.listen((playing) {
        if (playing) {
          animController.forward();
          _playerStatus = .playing;
          _stopStatusTimer();
          _updatePlaybackState();
        } else {
          animController.reverse();
          _playerStatus = .paused;
          _startStatusTimer();
        }
      }),
      stream.buffering.listen((bool buffering) {
        if (!_playerStatus.isCompleted) {
          _stopStatusTimer();
          _updatePlaybackState();
        }
      }),
      stream.completed.listen((completed) {
        if (completed) {
          final dur = player?.state.duration;
          if (dur != null && dur > Duration.zero) {
            _videoDetailController?.syncPositionFromAudio(dur);
          }
          _playerStatus = .completed;
          _startStatusTimer();
          if (shutdownTimerService.isWaiting) {
            shutdownTimerService.handleWaiting();
          } else {
            switch (playMode.value) {
              case PlayRepeat.pause:
                break;
              case PlayRepeat.listOrder:
                playNext();
                break;
              case PlayRepeat.singleCycle:
                onPlay();
                break;
              case PlayRepeat.listCycle:
                if (!playNext()) {
                  if (index != null && index != 0 && playlist != null) {
                    playIndex(0);
                  } else {
                    onPlay();
                  }
                }
                break;
              case PlayRepeat.autoPlayRelated:
                break;
            }
          }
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
  Future<void> onPayCoin(int coin, bool coinWithLike) async {
    final balance = coinBalances.main;
    final res = await AudioGrpc.audioCoinAdd(
      oid: oid,
      subId: subId,
      itemType: itemType,
      num: coin,
      thumbUp: coinWithLike,
    );
    if (!identical(balance, coinBalances.main)) return;
    if (res.isSuccess) {
      final updateLike = !hasLike.value && coinWithLike;
      if (updateLike) {
        hasLike.value = true;
      }
      coinNum.value += coin;
      try {
        final stat = audioItem.value!.stat
          ..hasCoin_8 = true
          ..coin += coin;
        if (updateLike) {
          stat
            ..hasLike_7 = true
            ..like += 1;
        }
        audioItem.notifyMutation();
      } catch (_) {}
      balance.spend(coin);
    } else {
      res.toast();
    }
  }

  @override
  void showFavBottomSheet(BuildContext context, {bool isLongPress = false}) {
    if (!isLogin) {
      SmartDialog.showToast(tr('pages.audio.controller.showtoast_14a2c5dc'));
      return;
    }
    if (enableQuickFav) {
      if (!isLongPress) {
        actionFavVideo(isQuick: true);
      } else {
        PageUtils.showFavBottomSheet(context: context, ctr: this);
      }
    } else if (!isLongPress) {
      PageUtils.showFavBottomSheet(context: context, ctr: this);
    }
  }

  void showReply() {
    final item = oid;
    MainReplyPage.toMainReplyPage(
      oid: item.toInt(),
      replyType: isUgc ? 1 : 14,
      playback: ReplyPlayback(
        active: () => !isClosed && oid == item,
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
    showDialog(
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
                  showModalBottomSheet(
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

  bool playPrev() {
    if (index != null && playlist != null && player != null) {
      final prev = index! - 1;
      if (prev >= 0) {
        playIndex(prev);
        return true;
      }
    }
    return false;
  }

  bool playNext() {
    if (audioItem.peek() case DetailItem(:final parts)) {
      if (parts.length > 1) {
        final subId = this.subId.firstOrNull;
        final nextIndex = parts.indexWhere((e) => e.subId == subId) + 1;
        if (nextIndex != 0 && nextIndex < parts.length) {
          final nextPart = parts[nextIndex];
          oid = nextPart.oid;
          this.subId = [nextPart.subId];
          _queryPlayUrl().then((res) {
            if (res) {
              _videoDetailController = null;
            }
          });
          return true;
        }
      }
    }
    if (index != null && playlist != null && player != null) {
      final next = index! + 1;
      if (next < playlist!.length) {
        if (next == playlist!.length - 1 && _next != null) {
          _queryPlayList(isLoadNext: true);
        }
        playIndex(next);
        return true;
      }
    }
    return false;
  }

  void playIndex(int index, {List<Int64>? subId}) {
    if (index == this.index && subId == null) return;
    this.index = index;
    final audioItem = playlist![index];
    final item = audioItem.item;
    oid = item.oid;
    this.subId =
        subId ??
        (item.subId.isNotEmpty ? item.subId : [audioItem.parts.first.subId]);
    itemType = item.itemType;
    _queryPlayUrl().then((res) {
      if (res) {
        _videoDetailController = null;
        _updateCurrItem(audioItem);
      }
    });
  }

  @override
  (Object, int) get getFavRidType => (oid, isUgc ? 2 : 12);

  @override
  void updateFavCount(int count) {
    try {
      audioItem.value!.stat
        ..hasFav = count > 0
        ..favourite += count;
      audioItem.notifyMutation();
    } catch (_) {}
  }

  Future<void> loadPrev(BuildContext context) async {
    if (_prev == null) return;
    final length = playlist!.length;
    await _queryPlayList(isLoadPrev: true);
    if (length != playlist!.length && context.mounted) {
      (context as Element).markNeedsBuild();
    }
  }

  Future<void> loadNext(BuildContext context) async {
    if (_next == null) return;
    final length = playlist!.length;
    await _queryPlayList(isLoadNext: true);
    if (length != playlist!.length && context.mounted) {
      (context as Element).markNeedsBuild();
    }
  }

  void onChangeOrder(ListOrder value) {
    if (order != value) {
      order = value;
      _queryPlayList(isInit: true);
    }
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
  void onClose() {
    _activeInstances.remove(this);
    _stopStatusTimer();
    shutdownTimerService
      ..onPause = null
      ..isPlaying = null
      ..reset();
    final handler = videoPlayerServiceHandler;
    if (handler?.onPlay == onPlay) {
      handler!
        ..onPlay = null
        ..onPause = null
        ..onInterruptionPause = null
        ..onSeek = null
        ..onSkipToNext = null
        ..onSkipToPrevious = null
        ..isPlaying = null
        ..onVideoDetailDispose(heroTag)
        ..clearIfNeeded();
    }
    _subscriptions?.forEach((e) => e.cancel());
    _subscriptions?.clear();
    _subscriptions = null;
    player?.dispose();
    player = null;
    animController.dispose();
    super.onClose();
  }
}

extension on DashItem {
  Iterable<String> get playUrls sync* {
    yield baseUrl;
    yield* backupUrl;
  }
}

extension on ResponseUrl {
  Iterable<String> get playUrls sync* {
    yield url;
    yield* backupUrl;
  }
}
