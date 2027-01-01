import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/pages/shorts/comments.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/shorts/interaction.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/share_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

/// 播放源。dash 时带音频轨，用项目 pl_player 已验证的 edl:// 合并，
/// 修掉上一版「dash 回退只有视频轨、可能没声音」的问题。
class _PlaySource {
  const _PlaySource(this.video, this.audio);
  final String video;
  final String? audio;

  String get url {
    final a = audio;
    if (a == null || a.isEmpty) return video;
    return 'edl://'
        '!no_chapters;'
        '%${video.length}%$video;'
        '!new_stream;!no_chapters;'
        '%${a.length}%$a';
  }
}

/// 单条 Shorts：全屏视频播放 + 互动。
class ShortsItem extends StatefulWidget {
  const ShortsItem({
    super.key,
    required this.video,
    required this.isActive,
    required this.onReject,
    required this.controller,
  });

  final ShortsVideo video;
  final bool isActive;
  final void Function(String bvid, {String? reason}) onReject;
  final ShortsController controller;

  @override
  State<ShortsItem> createState() => _ShortsItemState();
}

class _ShortsItemState extends State<ShortsItem> with TickerProviderStateMixin {
  Player? _player;
  PlPlayerController? _danmaku;
  VideoController? _videoController;
  final List<StreamSubscription> _subs = <StreamSubscription>[];
  late final StreamSubscription _backgroundModeSub;
  ShortsInteraction? _interaction;

  ShortsInteraction get _it => _interaction ??= ShortsInteraction(widget.video);

  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _total = ValueNotifier(Duration.zero);

  late final AnimationController _heartCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  bool _preparing = false;
  bool _failed = false;
  String _status = tr('shorts.preparing');
  bool _rejected = false;
  bool _showHeart = false;
  Offset _heartAt = Offset.zero;
  bool _showPlayIcon = false;
  bool _isPlaying = true;
  bool _muted = false;
  bool _fast = false;
  int _lastLoopAt = 0;
  Timer? _iconTimer, _heartTimer;

  @override
  void initState() {
    super.initState();
    _backgroundModeSub = prefs.watch(K.shortsBackgroundMode).listen((_) {
      if (mounted) setState(() {});
    });
    if (widget.isActive) _prepare();
  }

  @override
  void didUpdateWidget(covariant ShortsItem old) {
    super.didUpdateWidget(old);
    if (widget.video.bvid != old.video.bvid) {
      _teardown();
      _interaction = null;
      _rejected = false;
      _position.value = Duration.zero;
      _total.value = Duration.zero;
      if (widget.isActive) _prepare();
    } else if (widget.isActive != old.isActive) {
      if (widget.isActive) {
        _prepare();
      } else {
        _teardown();
      }
    }
  }

  @override
  void dispose() {
    _iconTimer?.cancel();
    _backgroundModeSub.cancel();
    _heartTimer?.cancel();
    _heartCtrl.dispose();
    _teardown();
    _position.dispose();
    _total.dispose();
    super.dispose();
  }

  bool _scrubbing = false;
  void _teardown() {
    _scrubbing = false;
    for (final s in _subs) {
      try {
        s.cancel();
      } catch (_) {}
    }
    _subs.clear();
    _danmaku?.detachShorts();
    _danmaku = null;
    _videoController = null;
    final p = _player;
    _player = null;
    try {
      p?.dispose();
    } catch (_) {}
    _isPlaying = true;
    _fast = false;
  }

  void _reject(String reason) {
    if (_rejected) return;
    _rejected = true;
    _teardown();
    widget.onReject(widget.video.bvid, reason: reason);
  }

  // ───────────────────────── 播放 ─────────────────────────

  Future<void> _prepare() async {
    if (_preparing || _player != null || _rejected) return;
    _preparing = true;
    _failed = false;
    if (mounted) setState(() => _status = tr('shorts.details'));

    try {
      // 读取视频信息补齐互动数据，尺寸信息不参与 Shorts 筛选。
      final intro = await VideoHttp.videoIntro(bvid: widget.video.bvid);
      if (!mounted || !widget.isActive) return;
      final detail = switch (intro) {
        Success(:final response) => response,
        _ => null,
      };
      if (detail != null) _it.applyDetail(detail);
      // 互动状态与播放并行，不阻塞起播
      _it.loadRelation();

      final cid = detail?.cid ?? widget.video.cid;
      if (cid == null) {
        _reject(tr('pages.shorts.item.reject_1e9b568a'));
        return;
      }
      final secs = detail?.duration ?? widget.video.duration;
      if (secs > 0) _total.value = Duration(seconds: secs);

      if (!mounted) return;
      setState(() => _status = tr('shorts.stream'));

      // ② 优先 /x/tv/playurl（durl 带音频 mp4 直链），
      //    回退 wbi/playurl 的 dash（用 edl:// 合并音视频轨）
      final source = await _fetchTvSource(cid) ?? await _fetchDashSource(cid);
      if (!mounted || !widget.isActive) return;
      if (source == null) {
        _reject(tr('pages.shorts.item.reject_83a74e23'));
        return;
      }

      // ③ 真播放
      final player = await Player.create();
      final controller = await VideoController.create(player);
      if (!mounted || !widget.isActive || _rejected) {
        try {
          player.dispose();
        } catch (_) {}
        return;
      }
      _player = player;
      _videoController = controller;
      player.setMediaHeader(
        userAgent: BrowserUa.pc,
        referer: HttpString.baseUrl,
      );
      if (_muted) await player.setVolume(0);
      await player.openMedia(
        kIsWeb
            ? Media(
                source.video,
                extras: {'audio': ?source.audio},
              )
            : Media(
                source.url,
                extras: NetworkProxy.mediaOptions(source.video),
              ),
      );
      if (_player != player || !mounted) return;
      try {
        await player.play();
      } catch (_) {}
      if (_player != player || !mounted) return;
      _isPlaying = true;

      final dm = _danmaku = PlPlayerController.forShorts(
        player,
        cid,
        _total.value > Duration.zero ? _total.value : player.state.duration,
      );
      _subs.add(player.stream.playing.listen(dm.syncShortsPlaying));
      _subs.add(
        player.stream.position.listen((d) {
          if (!_scrubbing) _position.value = d;
          dm.syncShortsPosition(d);
        }),
      );
      _subs.add(
        player.stream.completed.listen((done) {
          if (!done || _rejected || !widget.isActive) return;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - _lastLoopAt < 1000) return;
          _lastLoopAt = now;
          try {
            player
              ..seekMedia(Duration.zero)
              ..play();
          } catch (_) {}
        }),
      );
      if (_total.value.inMilliseconds <= 0 &&
          player.state.duration.inMilliseconds > 0) {
        _total.value = player.state.duration;
      }
      if (mounted) setState(() => _status = '');
    } catch (e) {
      if (mounted) {
        setState(() {
          _failed = true;
          _status = tr('shorts.failed', [e]);
        });
      }
    } finally {
      _preparing = false;
    }
  }

  Future<_PlaySource?> _fetchTvSource(int cid) async {
    try {
      final res = await VideoHttp.tvPlayUrl(
        cid: cid,
        objectId: widget.video.aid,
        playurlType: 1,
        qn: 64,
      );
      return switch (res) {
        Success(:final response) => _pickSource(response),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  Future<_PlaySource?> _fetchDashSource(int cid) async {
    try {
      final res = await VideoHttp.videoUrl(
        bvid: widget.video.bvid,
        cid: cid,
        qn: 64,
        tryLook: false,
        videoType: VideoType.ugc,
      );
      return switch (res) {
        Success(:final response) => _pickSource(response),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  _PlaySource? _pickSource(PlayUrlModel data) {
    final durl = data.durl;
    if (durl != null && durl.isNotEmpty) {
      final urls = durl.first.playUrls;
      if (urls.isNotEmpty) return _PlaySource(VideoUtils.getCdnUrl(urls), null);
    }
    final videos = data.dash?.video;
    if (videos != null && videos.isNotEmpty) {
      final vUrls = videos.first.playUrls;
      if (vUrls.isEmpty) return null;
      String? audio;
      final audios = data.dash?.audio;
      if (audios != null && audios.isNotEmpty) {
        final aUrls = audios.first.playUrls;
        if (aUrls.isNotEmpty) audio = VideoUtils.getCdnUrl(aUrls);
      }
      return _PlaySource(VideoUtils.getCdnUrl(vUrls), audio);
    }
    return null;
  }

  // ───────────────────────── 手势 ─────────────────────────

  void _togglePlay() {
    final player = _player;
    if (player == null) return;
    _isPlaying = !_isPlaying;
    try {
      if (_isPlaying) {
        player.play();
      } else {
        player.pause();
      }
    } catch (_) {}
    setState(() => _showPlayIcon = true);
    _iconTimer?.cancel();
    _iconTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showPlayIcon = false);
    });
  }

  void _onDoubleTapDown(TapDownDetails d) => _heartAt = d.localPosition;

  void _onDoubleTap() {
    _it.likeIfNeeded();
    setState(() => _showHeart = true);
    _heartTimer?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _heartCtrl.value = 1;
    } else {
      _heartCtrl.forward(from: 0);
    }
    _heartTimer = Timer(const Duration(milliseconds: 780), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  void _setFast(bool v) {
    if (_fast == v) return;
    _fast = v;
    try {
      _player?.setRate(v ? 2.0 : 1.0);
      _danmaku?.syncDanmakuSpeed(v ? 2.0 : 1.0);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  void _toggleMute() {
    _muted = !_muted;
    try {
      _player?.setVolume(_muted ? 0 : 100);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  void _seekTo(double factor, double width) {
    final player = _player;
    if (player == null || width <= 0) return;
    final total = _total.value;
    if (total.inMilliseconds <= 0) return;
    final ms = (total.inMilliseconds * factor.clamp(0.0, 1.0)).toInt();
    _position.value = Duration(milliseconds: ms);
    if (_scrubbing) return;
    try {
      player.seekMedia(Duration(milliseconds: ms));
    } catch (_) {}
  }

  // ───────────────────────── 面板 / 跳转 ─────────────────────────

  Future<void> _openDetail() async {
    var cid = widget.video.cid ?? _it.meta.cid;
    if (cid == null) {
      final res = await VideoHttp.videoIntro(bvid: widget.video.bvid);
      cid = switch (res) {
        Success(:final response) => response.cid,
        _ => null,
      };
    }
    if (!mounted) return;
    if (cid == null) {
      SmartDialog.showToast(tr('pages.shorts.item.showtoast_ffecb428'));
      return;
    }
    nav.open(
      RouteId.videoV,
      arguments: <String, dynamic>{
        'aid': widget.video.aid,
        'bvid': widget.video.bvid,
        'cid': cid,
        'cover': widget.video.cover,
        'title': widget.video.title,
        'videoType': VideoType.ugc,
        'isVertical': true,
        'heroTag': 'shorts_${widget.video.bvid}',
      },
    );
  }

  void _openComments() {
    final interaction = _it;
    showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => ShortsComments(
        intro: interaction.meta.desc.trim(),
        aid: interaction.video.aid,
        count: interaction.meta.reply,
        onCountChanged: interaction.setReplyCount,
      ),
    );
  }

  void _openShare() {
    showVideoShareDialog(
      context,
      isLogin: activeAccounts.main.isLogin,
      bvid: widget.video.bvid,
      aid: widget.video.aid,
      title: widget.video.title,
      detail: _it.meta.detail,
      cid: _it.meta.cid ?? widget.video.cid,
      position: _position.value,
      onShared: _it.bumpShare,
      onOpenDetail: _openDetail,
    );
  }

  void _openMember() {
    final mid = _it.meta.mid;
    if (mid == null) return;
    nav.space(mid);
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final vc = _videoController;
    final cover = widget.video.cover.isNotEmpty
        ? widget.video.cover
        : _interaction?.meta.detail?.pic ?? '';
    final showBlurredCover =
        ShortsGate.backgroundMode == ShortsBackgroundMode.blurredCover &&
        cover.isNotEmpty;
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (showBlurredCover)
            Positioned.fill(
              child: ClipRect(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Transform.scale(
                    scale: 1.15,
                    child: CachedNetworkImage(
                      imageUrl: thumbnailUrl(cover),
                      fit: BoxFit.cover,
                      memCacheWidth: 480,
                      placeholder: (_, _) =>
                          const ColoredBox(color: Colors.black),
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Colors.black),
                    ),
                  ),
                ),
              ),
            ),
          // 视频纹理
          if (vc != null)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.contain,
                clipBehavior: Clip.hardEdge,
                child: SimpleVideo(controller: vc, fill: Colors.black),
              ),
            ),
          if (_danmaku case final dm?)
            IgnorePointer(
              child: LayoutBuilder(
                builder: (_, constraints) => PlDanmaku(
                  key: ObjectKey(dm),
                  aid: widget.video.aid,
                  cid: dm.cid!,
                  playerController: dm,
                  isFullScreen: true,
                  isFileSource: false,
                  size: constraints.biggest,
                ),
              ),
            ),
          // 顶部/底部渐变
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0x33000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xAA000000),
                  ],
                  stops: <double>[0, 0.2, 0.58, 1],
                ),
              ),
            ),
          ),
          // 全屏手势层（在按钮之下，不抢按钮点击）
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _togglePlay,
              onDoubleTapDown: _onDoubleTapDown,
              onDoubleTap: _onDoubleTap,
              onLongPressStart: (_) => _setFast(true),
              onLongPressEnd: (_) => _setFast(false),
              onLongPressCancel: () => _setFast(false),
            ),
          ),
          // 双击爱心
          if (_showHeart)
            Positioned(
              left: _heartAt.dx - 55,
              top: _heartAt.dy - 55,
              child: IgnorePointer(
                child: MediaQuery.disableAnimationsOf(context)
                    ? const Icon(
                        Icons.favorite,
                        size: 110,
                        color: Colors.redAccent,
                      )
                    : ScaleTransition(
                        scale: Tween<double>(begin: 0.2, end: 1.25).animate(
                          CurvedAnimation(
                            parent: _heartCtrl,
                            curve: Curves.elasticOut,
                          ),
                        ),
                        child: FadeTransition(
                          opacity: CurvedAnimation(
                            parent: _heartCtrl,
                            curve: Curves.easeOut,
                          ),
                          child: const Icon(
                            Icons.favorite,
                            size: 110,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
              ),
            ),
          // 暂停 / 播放 图标反馈
          if (_showPlayIcon)
            Center(
              child: IgnorePointer(
                child: Icon(
                  _isPlaying ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  size: 72,
                  color: Colors.white70,
                ),
              ),
            ),
          // 2x 提示
          if (_fast)
            Positioned(
              top: 76,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      tr('pages.shorts.item.text_1ed4ce50'),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          // 状态 / 错误
          if (_status.isNotEmpty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (!_failed)
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    _status,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  if (_failed)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextButton(
                        onPressed: () {
                          _teardown();
                          _failed = false;
                          _prepare();
                        },
                        child: Text(tr('pages.shorts.item.text_b8784c8d')),
                      ),
                    ),
                ],
              ),
            ),
          // 顶部：静音
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.smart_display_outlined,
                            size: 15,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            tr('pages.shorts.item.text_3c784a16'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: _muted
                          ? tr('pages.shorts.item.tooltip_8d01732e')
                          : tr('pages.shorts.item.tooltip_7db2e189'),
                      icon: Icon(
                        _muted ? Icons.volume_off : Icons.volume_up,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _toggleMute,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 右侧互动列
          Positioned(
            right: 10,
            bottom: 92,
            child: ListenableBuilder(
              listenable: _it,
              builder: (context, _) => _actionColumn(),
            ),
          ),
          // 底部信息 + 进度条
          Positioned(
            left: 14,
            right: 88,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: ListenableBuilder(
                listenable: _it,
                builder: (context, _) => _bottomInfo(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionColumn() {
    final m = _it.meta;
    return Column(
      spacing: 14,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // 头像 + 关注
        Column(
          children: [
            GestureDetector(
              onTap: _openMember,
              child: m.face == null || m.face!.isEmpty
                  ? const SizedBox.square(
                      dimension: 46,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white24,
                        ),
                      ),
                    )
                  : PendantAvatar(m.face, size: 46, mid: m.mid),
            ),
            Semantics(
              button: true,
              label: tr(
                m.followed
                    ? 'common.widgets.video_card.video_card_v.text_9fe1d0c9'
                    : 'models.statType.follow',
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: m.followed ? null : () => _it.follow(context),
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: m.followed ? Colors.white24 : Colors.redAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 1.5),
                      ),
                      child: Icon(
                        m.followed ? Icons.check : Icons.add,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        ActionItem(
          overlay: true,
          icon: const Icon(Icons.favorite_border),
          selectIcon: const Icon(Icons.favorite, color: Colors.redAccent),
          selectStatus: m.liked,
          semanticsLabel: tr(
            'pages.video.introduction.ugc.view.semanticslabel_aced5d7f',
          ),
          text: NumUtils.numFormat(m.like),
          onTap: _it.toggleLike,
        ),
        ActionItem(
          overlay: true,
          icon: const Icon(Icons.mode_comment_outlined),
          semanticsLabel: tr('dynamic.tab.reply'),
          text: NumUtils.numFormat(m.reply),
          onTap: _openComments,
        ),
        SignalBuilder(
          builder: (_) => ActionItem(
            overlay: true,
            icon: const Icon(Icons.star_border),
            selectIcon: const Icon(Icons.star, color: Colors.amberAccent),
            selectStatus: _it.hasFav.value,
            semanticsLabel: tr(
              'pages.video.introduction.ugc.view.semanticslabel_60a53514',
            ),
            text: NumUtils.numFormat(m.favorite),
            onTap: () => _it.showFavBottomSheet(context),
            onLongPress: () =>
                _it.showFavBottomSheet(context, isLongPress: true),
          ),
        ),
        ActionItem(
          overlay: true,
          icon: const Icon(Icons.share_outlined),
          semanticsLabel: tr(
            'pages.video.introduction.ugc.view.semanticslabel_7e564575',
          ),
          text: NumUtils.numFormat(m.share),
          onTap: _openShare,
        ),
        ActionItem(
          overlay: true,
          icon: const Icon(Icons.refresh_outlined),
          semanticsLabel: tr('pages.shorts.item.label_36adbef6'),
          text: tr('pages.shorts.item.label_36adbef6'),
          onTap: widget.controller.refresh,
        ),
      ],
    );
  }

  Widget _bottomInfo() {
    final m = _it.meta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          m.name.isEmpty ? tr('pages.shorts.item.text_b15beb60') : '@${m.name}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          widget.video.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
        if (m.desc.isNotEmpty) ...<Widget>[
          const SizedBox(height: 3),
          Text(
            m.desc,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          tr('pages.shorts.item.text_9dad6743', [NumUtils.numFormat(m.view)]),
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(height: 8),
        _progressBar(),
        const SizedBox(height: 6),
      ],
    );
  }

  void _cancelScrub() {
    if (!_scrubbing) return;
    _scrubbing = false;
    _position.value = _player?.state.position ?? Duration.zero;
  }

  Widget _progressBar() {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return Listener(
          onPointerCancel: (_) => _cancelScrub(),
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) {
              if (_player == null || _total.value <= Duration.zero) return;
              _scrubbing = true;
              _seekTo(d.localPosition.dx / width, width);
            },
            onHorizontalDragCancel: _cancelScrub,
            onHorizontalDragEnd: (_) {
              if (!_scrubbing) return;
              _scrubbing = false;
              _player?.seekMedia(_position.value);
            },
            onHorizontalDragUpdate: (d) {
              if (_scrubbing) _seekTo(d.localPosition.dx / width, width);
            },
            onTapUp: (d) => _seekTo(d.localPosition.dx / width, width),
            child: SizedBox(
              height: 44,
              width: double.infinity,
              child: ValueListenableBuilder<Duration>(
                valueListenable: _position,
                builder: (context, pos, _) {
                  final totalMs = _total.value.inMilliseconds;
                  final double ratio = totalMs > 0
                      ? (pos.inMilliseconds / totalMs)
                            .clamp(0.0, 1.0)
                            .toDouble()
                      : 0.0;
                  void step(int ms) =>
                      _seekTo((pos.inMilliseconds + ms) / totalMs, width);
                  String time(Duration d) => d.toString().split('.').first;
                  return Semantics(
                    slider: true,
                    label: tr('pages.video.reply_new.view.title_7dbd24c9'),
                    value: '${time(pos)} / ${time(_total.value)}',
                    onIncrease: totalMs > 0 ? () => step(5000) : null,
                    onDecrease: totalMs > 0 ? () => step(-5000) : null,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: <Widget>[
                        Container(height: 2, color: Colors.white24),
                        FractionallySizedBox(
                          widthFactor: ratio,
                          child: Container(height: 2, color: Colors.white),
                        ),
                        Positioned(
                          left: (width * ratio - 4)
                              .clamp(0.0, width < 8 ? 0.0 : width - 8)
                              .toDouble(),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
