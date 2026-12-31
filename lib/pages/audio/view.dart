import 'dart:math' show min;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide DraggableScrollableSheet;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/hero.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/pages/audio/controller.dart';
import 'package:pilinarafuture/pages/audio/volume_button.dart';
import 'package:pilinarafuture/pages/audio/widgets/transport_controls.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/setting/models/play_settings.dart'
    show showPlayerVolumeDialog;
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart'
    show HeaderControlState;
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/services/live_pip_overlay_service.dart';
import 'package:pilinarafuture/services/pip_overlay_service.dart';
import 'package:pilinarafuture/services/shutdown_timer_service.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

class AudioPage extends StatefulWidget {
  final AudioRequest input;

  const AudioPage({required this.input, super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();

  static Future<void>? toAudioPage({
    int? id,
    required int oid,
    List<int>? subId,
    required int itemType,
    required PlaylistSource from,
    String? heroTag,
    Duration? start,
    String? audioUrl,
    int? extraId,
  }) {
    return nav.push(
      audioTarget(
        AudioRequest(
          id: id,
          oid: oid,
          subId: subId,
          from: from,
          itemType: itemType,
          heroTag: heroTag ?? Utils.makeHeroTag(oid),
          start: start,
          audioUrl: audioUrl,
          extraId: extraId,
        ),
      ),
    );
  }
}

extension _ListOrderExt on ListOrder {
  String get title => [
    tr('pages.audio.view.title_f74da603'),
    tr('pages.audio.view.title_6d916243'),
    tr('pages.audio.view.title_7fd0cf65'),
    tr('pages.audio.view.title_75ca4f92'),
  ][value];
}

class _AudioPageState extends State<AudioPage> {
  late final _controller = Get.put(
    AudioController(widget.input),
    tag: widget.input.heroTag,
  );
  late bool isPortrait;
  late ColorScheme colorScheme;
  late EdgeInsets padding;

  @override
  void initState() {
    super.initState();
    // 进入听视频界面时，确保关闭所有应用内小窗
    if (PipOverlayService.isInPipMode) {
      PipOverlayService.stopPip(
        callOnClose: false,
        immediate: true,
        releaseSavedOwner: true,
        // 仅 Pop 收起时小窗独立持有播放器计数；Push 收起时原页仍在栈内，只暂停不 dispose
        disposeSavedOwnerPlayer: PipOverlayService.isFromPop,
      );
    }
    if (LivePipOverlayService.isInPipMode) {
      final savedLive =
          LivePipOverlayService.getSavedController<LiveRoomController>();
      final liveFromPop = LivePipOverlayService.consumeFromPop();
      // 旧直播 controller 就此退休，关闭其弹幕流/计时器/通知条目防泄漏
      LivePipOverlayService.cleanupSavedController();
      LivePipOverlayService.stopLivePip(callOnClose: false, immediate: true);
      final savedPlayer = savedLive?.plPlayerController;
      if (savedPlayer != null) {
        if (liveFromPop) {
          savedPlayer.dispose();
          if (savedPlayer.videoPlayerController != null && savedPlayer.isLive) {
            savedPlayer.pause();
          }
        } else if (savedPlayer.isLive) {
          savedPlayer.pause();
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.didChangeDependencies(context);
    colorScheme = ColorScheme.of(context);
    isPortrait = (MediaQuery.orientationOf(context) == Orientation.portrait);
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          if (_controller.isUgc && _controller.enableSponsorBlock)
            SignalBuilder(
              builder: (_) {
                if (_controller.segmentProgressList.isNotEmpty) {
                  return IconButton(
                    tooltip: tr('pages.audio.view.tooltip_a3c7f3f1'),
                    onPressed: () => _controller.showSBDetail(context),
                    icon: const Icon(MdiIcons.advertisements, size: 22),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          IconButton(
            tooltip: tr('pages.audio.view.tooltip_8e4a4f2e'),
            onPressed: () => shutdownTimerService
              ..onPause = _controller.onPause
              ..isPlaying = _controller.isPlaying
              ..showScheduleExitDialog(
                context,
                isFullScreen: false,
                isAudio: true,
              ),
            icon: const Icon(Icons.schedule, size: 22),
          ),
          if (_controller.isUgc)
            IconButton(
              tooltip: tr('pages.audio.view.tooltip_38844b13'),
              onPressed: _showMore,
              icon: const Icon(Icons.more_vert, size: 22),
            ),
          const SizedBox(width: 5),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(
          left: 20 + padding.left,
          right: 20 + padding.right,
          bottom: 30 + padding.bottom,
        ),
        child: isPortrait
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildInfo(colorScheme, isPortrait)),
                  const SizedBox(height: 25),
                  _buildProgressBar(colorScheme),
                  _buildDuration(colorScheme),
                  _buildControls(),
                ],
              )
            : Row(
                spacing: 12,
                children: [
                  Expanded(child: _buildInfo(colorScheme, isPortrait)),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SignalBuilder(
                          builder: (_) {
                            final audioItem = _controller.audioItem.value;
                            if (audioItem != null) {
                              return _buildActions(audioItem);
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        const SizedBox(height: 25),
                        _buildProgressBar(colorScheme),
                        _buildDuration(colorScheme),
                        _buildControls(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showPlaylist() {
    if (_controller.playlist case final playlist?) {
      final initialScrollOffset = 45.0 * _controller.index!;
      final scrollController = ScrollController(
        initialScrollOffset: initialScrollOffset,
      );
      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
        ),
        builder: (context) {
          final colorScheme = ColorScheme.of(context);
          Widget child = CustomScrollView(
            controller: scrollController,
            physics: _controller.reachStart
                ? null
                : const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 100,
                ),
                sliver: SliverList.builder(
                  itemCount: playlist.length,
                  itemBuilder: (_, index) {
                    if (index == playlist.length - 1) {
                      _controller.loadNext(context);
                    }
                    final isCurr = index == _controller.index;
                    final item = playlist[index];
                    if (item.parts.length > 1) {
                      final subId = _controller.subId.firstOrNull;
                      return MorphExpansionTile(
                        dense: true,
                        minTileHeight: 45,
                        initiallyExpanded: isCurr,
                        collapsedIconColor: isCurr ? colorScheme.primary : null,
                        iconColor: isCurr ? null : colorScheme.onSurfaceVariant,
                        title: Text(
                          item.arc.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: isCurr
                              ? TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                )
                              : const TextStyle(fontSize: 14),
                        ),
                        trailing: isCurr
                            ? null
                            : iconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  if (index < _controller.index!) {
                                    _controller.index -= 1;
                                  }
                                  playlist.removeAt(index);
                                  (context as Element).markNeedsBuild();
                                },
                                iconColor: colorScheme.outline,
                                size: 28,
                                iconSize: 18,
                              ),
                        children: item.parts.map((e) {
                          final isCurr = e.subId == subId;
                          return ListTile(
                            dense: true,
                            minTileHeight: 45,
                            contentPadding: const EdgeInsetsDirectional.only(
                              start: 56.0,
                              end: 24.0,
                            ),
                            onTap: () {
                              finishRoute(context);
                              if (!isCurr) {
                                _controller.playIndex(index, subId: [e.subId]);
                              }
                            },
                            title: Text.rich(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: isCurr
                                  ? TextStyle(
                                      fontSize: 14,
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    )
                                  : TextStyle(
                                      fontSize: 14,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              TextSpan(
                                children: [
                                  if (isCurr) ...[
                                    WidgetSpan(
                                      alignment: .bottom,
                                      child: Image.asset(
                                        Assets.livingChart,
                                        width: 16,
                                        height: 16,
                                        cacheWidth: 16.cacheSize(context),
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    const TextSpan(text: '  '),
                                  ],
                                  TextSpan(text: e.title),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    }
                    return ListTile(
                      dense: true,
                      minTileHeight: 45,
                      onTap: () {
                        finishRoute(context);
                        if (!isCurr) {
                          _controller.playIndex(index);
                        }
                      },
                      title: Text.rich(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: isCurr
                            ? TextStyle(
                                fontSize: 14,
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              )
                            : const TextStyle(fontSize: 14),
                        TextSpan(
                          children: [
                            if (isCurr) ...[
                              WidgetSpan(
                                alignment: .bottom,
                                child: Image.asset(
                                  Assets.livingChart,
                                  width: 16,
                                  height: 16,
                                  cacheWidth: 16.cacheSize(context),
                                  color: colorScheme.primary,
                                ),
                              ),
                              const TextSpan(text: '  '),
                            ],
                            TextSpan(text: item.arc.title),
                          ],
                        ),
                      ),
                      trailing: isCurr
                          ? null
                          : iconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                if (index < _controller.index!) {
                                  _controller.index -= 1;
                                }
                                playlist.removeAt(index);
                                (context as Element).markNeedsBuild();
                              },
                              iconColor: colorScheme.outline,
                              size: 28,
                              iconSize: 18,
                            ),
                    );
                  },
                ),
              ),
            ],
          );
          if (!_controller.reachStart) {
            child = refreshIndicator(
              onRefresh: () => _controller.loadPrev(context),
              isClampingScrollPhysics: true,
              child: child,
            );
          }
          return FractionallySizedBox(
            heightFactor:
                PlatformUtils.isMobile &&
                    !(MediaQuery.orientationOf(context) == Orientation.portrait)
                ? 1.0
                : 0.7,
            alignment: Alignment.bottomCenter,
            child: Column(
              children: [
                InkWell(
                  onTap: () => finishRoute(context),
                  borderRadius: Style.bottomSheetRadius,
                  child: SizedBox(
                    height: 35,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 3,
                        decoration: BoxDecoration(
                          color: colorScheme.outline,
                          borderRadius: const .all(.circular(3)),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Material(type: .transparency, child: child),
                ),
                Divider(
                  height: 1,
                  color: colorScheme.outline.withValues(alpha: 0.1),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: InkWell(
                    onTap: () => finishRoute(context),
                    child: SizedBox(
                      height: 45,
                      child: Center(
                        child: Text(
                          tr('pages.audio.view.text_3fd47edc'),
                          style: TextStyle(color: colorScheme.outline),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ).whenComplete(scrollController.dispose);
    }
  }

  void _showPlaySettings() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        final colorScheme = ColorScheme.of(context);
        final settings = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => finishRoute(context),
              borderRadius: Style.bottomSheetRadius,
              child: SizedBox(
                height: 35,
                child: Center(
                  child: Container(
                    width: 32,
                    height: 3,
                    decoration: BoxDecoration(
                      color: colorScheme.outline,
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                top: 12,
                left: 20,
                right: 20,
                bottom: MediaQuery.viewPaddingOf(context).bottom + 20,
              ),
              child: Column(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(
                    builder: (context) => Column(
                      spacing: 12,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('pages.audio.view.text_530b4a52', [
                            _controller.speed,
                          ]),
                        ),
                        Slider(
                          padding: EdgeInsets.zero,
                          min: 0.5,
                          max: 2.0,
                          divisions: 15,
                          value: _controller.speed,
                          onChanged: (value) {
                            _controller.speed = value.toPrecision(1);
                            (context as Element).markNeedsBuild();
                          },
                          onChangeEnd: (_) =>
                              _controller.setSpeed(_controller.speed),
                        ),
                      ],
                    ),
                  ),
                  Text(tr('pages.audio.view.text_e6feabea')),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: PlayRepeat.values
                        .take(4)
                        .map(
                          (e) => _playModeWidget(
                            context,
                            colorScheme: colorScheme,
                            playMode: e,
                          ),
                        )
                        .toList(),
                  ),
                  Text(tr('pages.audio.view.text_07cdc6eb')),
                  StatefulBuilder(
                    builder: (context, setState) => Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final order in ListOrder.values)
                          ChoiceChip(
                            label: Text(order.title),
                            selected: order == _controller.order,
                            onSelected: (_) => setState(
                              () => _controller.onChangeOrder(order),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        return SingleChildScrollView(child: settings);
      },
    );
  }

  Widget _playModeWidget(
    BuildContext sheet, {
    required ColorScheme colorScheme,
    required PlayRepeat playMode,
  }) {
    final isCurr = playMode == _controller.playMode.value;
    final color = isCurr ? colorScheme.primary : colorScheme.outline;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!finishRoute(sheet)) return;
        if (!isCurr) {
          _controller.playMode.value = playMode;
          prefs.write(K.audioPlayMode.to(playMode.index));
        }
      },
      child: Column(
        spacing: 6,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCurr
                  ? colorScheme.primary.withValues(alpha: 0.15)
                  : colorScheme.onInverseSurface.withValues(alpha: 0.8),
            ),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(size: 26, playMode.icon, color: color),
            ),
          ),
          Text(playMode.label, style: TextStyle(fontSize: 13, color: color)),
        ],
      ),
    );
  }

  void _showMore() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        final colorScheme = ColorScheme.of(context);
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => finishRoute(context),
                borderRadius: Style.bottomSheetRadius,
                child: SizedBox(
                  height: 35,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 3,
                      decoration: BoxDecoration(
                        color: colorScheme.outline,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.warning_amber_rounded, size: 20),
                title: Text(
                  tr('pages.audio.view.text_d2433b5a'),
                  style: const TextStyle(fontSize: 14),
                ),
                onTap: () {
                  finishRoute(context);
                  reportVideo(_controller.oid.toInt());
                },
              ),
              if (_controller.player case final player?) ...[
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.info_outline, size: 20),
                  title: Text(
                    tr('pages.audio.view.text_e3c4de28'),
                    style: const TextStyle(fontSize: 14),
                  ),
                  onTap: () {
                    finishRoute(context);
                    HeaderControlState.showPlayerInfo(context, player: player);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.graphic_eq, size: 20),
                  title: Text(
                    tr('pages.audio.view.text_5431dc7b'),
                    style: const TextStyle(fontSize: 14),
                  ),
                  onTap: () {
                    finishRoute(context);
                    nav.open(RouteId.loudnessSetting);
                  },
                ),
                if (PlatformUtils.isMobile)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.volume_up, size: 20),
                    title: Text(
                      Pref.enableAppVolume
                          ? tr('pages.audio.view.text_38a1a702')
                          : tr('pages.audio.view.text_82739fb1', [
                              Pref.playerVolume.toStringAsFixed(0),
                            ]),
                      style: const TextStyle(fontSize: 14),
                    ),
                    onTap: () {
                      finishRoute(context);
                      showPlayerVolumeDialog(
                        context,
                        () {},
                        onChanged: (v) =>
                            _controller.applyVolumeCapped(v / 100),
                      );
                    },
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildActions(DetailItem audioItem) {
    return SizedBox(
      height: 48,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: _controller.tripleAnimation,
              icon: const Icon(FontAwesomeIcons.thumbsUp),
              selectIcon: const Icon(FontAwesomeIcons.solidThumbsUp),
              selectStatus: _controller.hasLike.value,
              semanticsLabel: tr('pages.audio.view.semanticslabel_aced5d7f'),
              text: NumUtils.numFormat(audioItem.stat.like),
              onStartTriple: _controller.onStartTriple,
              onCancelTriple: _controller.onCancelTriple,
            ),
          ),
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: _controller.tripleAnimation,
              icon: const Icon(FontAwesomeIcons.b),
              selectIcon: const Icon(FontAwesomeIcons.b),
              onTap: () => _controller.actionCoinVideo(context),
              selectStatus: _controller.hasCoin,
              semanticsLabel: tr('pages.audio.view.semanticslabel_9e7e005e'),
              text: NumUtils.numFormat(audioItem.stat.coin),
            ),
          ),
          SignalBuilder(
            builder: (_) => ActionItem(
              animation: _controller.tripleAnimation,
              icon: const Icon(FontAwesomeIcons.star),
              selectIcon: const Icon(FontAwesomeIcons.solidStar),
              onTap: () => _controller.showFavBottomSheet(context),
              onLongPress: () =>
                  _controller.showFavBottomSheet(context, isLongPress: true),
              selectStatus: _controller.hasFav.value,
              semanticsLabel: tr('pages.audio.view.semanticslabel_60a53514'),
              text: NumUtils.numFormat(audioItem.stat.favourite),
            ),
          ),
          ActionItem(
            icon: const Icon(FontAwesomeIcons.comment),
            onTap: _controller.showReply,
            semanticsLabel: tr('pages.audio.view.semanticslabel_6849b825'),
            text: NumUtils.numFormat(audioItem.stat.reply),
          ),
          ActionItem(
            icon: const Icon(FontAwesomeIcons.shareFromSquare),
            onTap: () => _controller.actionShareVideo(context),
            selectStatus: false,
            semanticsLabel: tr('pages.audio.view.semanticslabel_7e564575'),
            text: NumUtils.numFormat(audioItem.stat.share),
          ),
          if (audioItem.associatedItem.hasOid() &&
              audioItem.associatedItem.subId.isNotEmpty)
            ActionItem(
              icon: const Icon(FontAwesomeIcons.circlePlay),
              onTap: () {
                _controller.onPause();
                openVideo(
                  cid: audioItem.associatedItem.subId.first.toInt(),
                  aid: audioItem.associatedItem.oid.toInt(),
                );
              },
              selectStatus: false,
              semanticsLabel: tr('pages.audio.view.semanticslabel_72be802d'),
              text: tr('pages.audio.view.text_72be802d'),
            ),
        ],
      ),
    );
  }

  void _onDragStart(ThumbDragDetails details) {
    _controller
      ..position.value = details.seconds
      ..isDragging = true;
  }

  void _onDragUpdate(ThumbDragDetails details) {
    _controller.position.value = details.seconds;
  }

  void _onSeek(int milliseconds) {
    _controller
      ..isDragging = false
      ..onSeek(Duration(milliseconds: milliseconds));
  }

  Widget _buildProgressBar(ColorScheme colorScheme) {
    final primary = colorScheme.primary;
    final thumbGlowColor = primary.withAlpha(80);
    final baseBarColor = colorScheme.isDark
        ? const Color(0x33FFFFFF)
        : const Color(0x33999999);
    Widget child = SignalBuilder(
      builder: (_) => ProgressBar(
        progress: _controller.position.value,
        total: _controller.duration.value,
        baseBarColor: baseBarColor,
        progressBarColor: primary,
        bufferedBarColor: Colors.transparent,
        thumbColor: primary,
        thumbGlowColor: thumbGlowColor,
        thumbGlowRadius: 0,
        thumbRadius: 6,
        onDragStart: _onDragStart,
        onDragUpdate: _onDragUpdate,
        onSeek: _onSeek,
      ),
    );
    if (_controller.isUgc && _controller.enableSponsorBlock) {
      child = Stack(
        children: [
          child,
          Positioned(
            left: 0,
            right: 0,
            bottom: 3.5,
            child: SignalBuilder(
              builder: (_) {
                if (_controller.segmentProgressList.isNotEmpty) {
                  return SegmentProgressBar(
                    height: 5,
                    segments: _controller.segmentProgressList,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      );
    }
    if (kDebugMode || PlatformUtils.isDesktop) {
      child = Row(
        spacing: 10,
        children: [
          Expanded(child: child),
          VolumeButton(controller: _controller),
        ],
      );
    }
    return child;
  }

  Widget _buildDuration(ColorScheme colorScheme) {
    return SizedBox(
      height: 30,
      child: DefaultTextStyle(
        style: TextStyle(fontSize: 13, color: colorScheme.outline),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SignalBuilder(
              builder: (_) {
                final position = _controller.position.value;
                if (_controller.player != null) {
                  return Text(DurationUtils.formatDuration(position));
                }
                return const SizedBox.shrink();
              },
            ),
            SignalBuilder(
              builder: (_) {
                final duration = _controller.duration.value;
                if (_controller.player != null) {
                  return Text(DurationUtils.formatDuration(duration));
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return AudioTransportControls(
      animation: _controller.animController,
      onPrevious: _controller.playPrev,
      onPlayPause: _controller.playOrPause,
      onNext: _controller.playNext,
      leading: SignalBuilder(
        builder: (_) => IconButton(
          onPressed: _showPlaySettings,
          icon: Icon(size: 26, _controller.playMode.value.icon),
        ),
      ),
      trailing: IconButton(
        onPressed: _showPlaylist,
        icon: const Icon(size: 26, Icons.menu_rounded),
      ),
    );
  }

  Widget _buildInfo(ColorScheme colorScheme, bool isPortrait) {
    return SignalBuilder(
      builder: (_) {
        final audioItem = _controller.audioItem.value;
        if (audioItem != null) {
          final cover = audioItem.arc.cover.http2https;
          return Column(
            children: [
              Expanded(
                child: Center(
                  child: ListView(
                    padding: .zero,
                    shrinkWrap: true,
                    physics: platformClampingPhysics,
                    key: const PageStorageKey(_AudioPageState),
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: () => showGallery(
                            imgList: [SourceModel(url: cover)],
                          ),
                          child: fromHero(
                            tag: cover,
                            child: NetworkImgLayer(
                              src: cover,
                              width: 170,
                              height: 170,
                              cacheWidth: false,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectionText(
                        audioItem.arc.title,
                        style: const TextStyle(height: 1.7, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      if (audioItem.owner.hasName()) ...[
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _controller.onPause();
                            nav.space(audioItem.owner.mid);
                          },
                          child: Row(
                            spacing: 6,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (audioItem.owner.hasAvatar())
                                PendantAvatar(
                                  audioItem.owner.avatar,
                                  size: 22,
                                  mid: audioItem.owner.mid,
                                ),
                              Text(
                                remarkedName(
                                  audioItem.owner.mid.toInt(),
                                  audioItem.owner.name,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Icon(
                            size: 14,
                            Icons.headphones_outlined,
                            color: colorScheme.outline,
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      ' ${NumUtils.numFormat(audioItem.stat.view)}   '
                                      '${DateFormatUtils.dateFormat(audioItem.arc.publish.toInt(), long: DateFormatUtils.longFormatD)}   ',
                                ),
                                TextSpan(
                                  text: audioItem.arc.displayedOid,
                                  style: TextStyle(
                                    color: colorScheme.secondary,
                                  ),
                                  recognizer: NoDeadlineTapGestureRecognizer()
                                    ..onTap = () => Utils.copyText(
                                      audioItem.arc.displayedOid,
                                    ),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                      if (audioItem.arc.hasDesc()) ...[
                        const SizedBox(height: 10),
                        SelectionText(audioItem.arc.desc),
                      ],
                    ],
                  ),
                ),
              ),
              if (isPortrait) ...[
                const SizedBox(height: 10),
                _buildActions(audioItem),
              ],
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

extension _PlayReatExt on PlayRepeat {
  IconData get icon => switch (this) {
    PlayRepeat.pause => Icons.pause_rounded,
    PlayRepeat.listOrder => Icons.keyboard_double_arrow_right_rounded,
    PlayRepeat.singleCycle => Icons.play_circle_outline_rounded,
    PlayRepeat.listCycle => Icons.sync_rounded,
    PlayRepeat.autoPlayRelated => throw UnimplementedError(),
  };
}
