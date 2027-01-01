import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/player/presentation/first_frame.dart';
import 'package:pilinarafuture/features/shorts/application/playback.dart';
import 'package:pilinarafuture/features/shorts/data/streams.dart';
import 'package:pilinarafuture/features/shorts/presentation/feedback.dart';
import 'package:pilinarafuture/features/shorts/presentation/interaction.dart';
import 'package:pilinarafuture/features/shorts/presentation/output.dart';
import 'package:pilinarafuture/features/video/presentation/action_item.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/pages/shorts/comments.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/share_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';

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

class _ShortsItemState extends State<ShortsItem> {
  late ClipPlayback<ClipOutput> _session;
  ClipOutput? get _output => _session.output;
  final _navigation = LatestIntent();
  FirstFrame? _frame;
  final _videoAccount = activeAccounts.roleRevision(.video);
  late final StreamSubscription<ShortsBackgroundMode> _backgroundModeSub;
  ShortsInteraction? _interaction;

  ShortsInteraction get _it => _interaction ??= ShortsInteraction(widget.video);

  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _total = ValueNotifier(Duration.zero);

  final _hints = ClipHints();
  ClipStage? _stage;
  bool _rejected = false;
  bool _muted = false;
  Offset _heartAt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _videoAccount.addListener(_restart);
    _session = _makeSession();
    _backgroundModeSub = prefs.watch(K.shortsBackgroundMode).listen((_) {
      if (mounted) setState(() {});
    });
    if (widget.isActive) _prepare();
  }

  @override
  void didUpdateWidget(covariant ShortsItem old) {
    super.didUpdateWidget(old);

    if (!identical(widget.video, old.video)) {
      _teardown();
      _session.dispose();
      _interaction?.dispose();
      _interaction = null;
      _rejected = false;
      _session = _makeSession();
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
    _videoAccount.removeListener(_restart);
    _backgroundModeSub.cancel();
    _teardown();
    _session.dispose();
    _interaction?.dispose();
    _hints.dispose();
    _position.dispose();
    _total.dispose();
    super.dispose();
  }

  bool _scrubbing = false;
  void _teardown() {
    _navigation.cancel();
    _scrubbing = false;
    _frame?.dispose();
    _frame = null;
    _session.pause();
    _interaction?.pause();
    _hints.reset();
    _stage = null;
    _position.value = Duration.zero;
    _total.value = Duration.zero;
  }

  void _restart() {
    if (!mounted || !widget.isActive || _rejected) return;
    _teardown();
    _prepare();
  }

  void _prepare() {
    if (!widget.isActive || _rejected) return;
    _frame ??= FirstFrame();
    _session.activate();
  }

  ClipPlayback<ClipOutput> _makeSession() => ClipPlayback(
    video: widget.video,
    intro: ClipStreams.intro,
    tv: ClipStreams.tv,
    dash: ClipStreams.dash,
    open: (media, load) => ClipOutput.open(
      media,
      load,
      muted: () => _muted,
      position: (value) {
        if (!_scrubbing && mounted && load.current) _position.value = value;
      },
    ),
    release: (output) => output.close(),
    onStage: _onStage,
    onDetail: (detail) {
      if (detail != null) _it.applyDetail(detail);
      _it.loadRelation();
    },
    onReject: (why) {
      if (_rejected) return;
      _rejected = true;
      _teardown();
      widget.onReject(
        widget.video.bvid,
        reason: switch (why) {
          ClipRejection.missingPart => tr('pages.shorts.item.reject_1e9b568a'),
          ClipRejection.missingStream => tr(
            'pages.shorts.item.reject_83a74e23',
          ),
        },
      );
    },
  );

  void _onStage(ClipStage stage) {
    if (!mounted) return;
    if (stage == ClipStage.playing) {
      final output = _output!;
      _total.value = output.duration;
      _frame?.attach(output.screen, () => identical(_output, output));
    } else if (stage == ClipStage.failed) {
      _frame?.fail();
      _frame?.dispose();
      _frame = null;
    }
    setState(() => _stage = stage);
  }

  // ───────────────────────── 手势 ─────────────────────────

  void _togglePlay() {
    final output = _output;
    if (output == null) return;
    output.setPlaying(_hints.toggle());
  }

  void _onDoubleTapDown(TapDownDetails d) => _heartAt = d.localPosition;

  void _onDoubleTap() {
    _it.likeIfNeeded();
    _hints.like(_heartAt);
  }

  void _setFast(bool value) {
    if (_output == null || _hints.fast == value) return;
    _hints.speed(value);
    _output!.setFast(value);
  }

  void _toggleMute() {
    _muted = !_muted;
    _output?.setMuted(_muted);
    if (mounted) setState(() {});
  }

  void _seekTo(double factor, double width) {
    final output = _output;
    if (output == null || width <= 0) return;
    final total = _total.value;
    if (total.inMilliseconds <= 0) return;
    final ms = (total.inMilliseconds * factor.clamp(0.0, 1.0)).toInt();
    _position.value = Duration(milliseconds: ms);
    if (_scrubbing) {
      output.comments.danmakuClock.preview(_position.value);
    } else {
      output.seek(_position.value);
    }
  }

  // ───────────────────────── 面板 / 跳转 ─────────────────────────

  Future<void> _openDetail() async {
    final current = _navigation.begin();
    var cid = widget.video.cid ?? _it.meta.cid;
    if (cid == null) {
      final res = await VideoHttp.videoIntro(bvid: widget.video.bvid);
      cid = switch (res) {
        Success(:final response) => response.cid,
        _ => null,
      };
    }
    if (!mounted || !current() || !widget.controller.owns(widget.video)) return;
    if (cid == null) {
      SmartDialog.showToast(tr('pages.shorts.item.showtoast_ffecb428'));
      return;
    }
    nav.open<void>(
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
    final vc = _output?.screen;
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
          if (_output?.comments case final dm?)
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
          if (widget.isActive) ...[
            ClipFeedback(hints: _hints),
            ClipStatus(stage: _stage, retry: _restart),
          ],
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
            PressTarget(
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
              child: PressTarget(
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
          count: m.like,
          onTap: _it.toggleLike,
        ),
        ActionItem(
          overlay: true,
          icon: const Icon(Icons.mode_comment_outlined),
          semanticsLabel: tr('dynamic.tab.reply'),
          count: m.reply,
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
            count: m.favorite,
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
          count: m.share,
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
    _position.value = _output?.player.state.position ?? Duration.zero;
    _output?.comments.danmakuClock.cancelPreview(
      _position.value.inMilliseconds,
    );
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
              if (_output == null || _total.value <= Duration.zero) return;
              _scrubbing = true;
              _seekTo(d.localPosition.dx / width, width);
            },
            onHorizontalDragCancel: _cancelScrub,
            onHorizontalDragEnd: (_) {
              if (!_scrubbing) return;
              _scrubbing = false;
              _output?.seek(_position.value);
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
