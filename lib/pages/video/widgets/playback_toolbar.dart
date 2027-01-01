import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/disabled_icon.dart';
import 'package:pilinarafuture/common/widgets/player_bar.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/chapter_button.dart';
import 'package:pilinarafuture/features/player/presentation/choice_menu.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/playback_time.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/send_danmaku/open.dart';
import 'package:pilinarafuture/pages/video/widgets/subtitle_menu.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/video_fit_type.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/play_pause_btn.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

final class PlaybackToolbar {
  const PlaybackToolbar({
    required this.introController,
    required this.size,
    required this.showEpisodes,
    required this.showViewPoints,
    required this.showDanmakuSettings,
  });

  final CommonIntroController introController;
  final Size size;
  final ugc.ShowEpisodes showEpisodes;
  final VoidCallback showViewPoints;
  final VoidCallback showDanmakuSettings;
  VideoDetailController get videoDetailController =>
      introController.videoDetailCtr;
  PlPlayerController get plPlayerController =>
      videoDetailController.plPlayerController;
  bool get _hasEpisodes {
    final detail = introController.videoDetail.value;
    return detail.hasSeason ||
        detail.hasParts ||
        !videoDetailController.isUgc ||
        videoDetailController.isPlayAll;
  }

  double get _width =>
      size.width > size.height && plPlayerController.isFullScreen.value
      ? 42
      : 35;

  Map<PlayerLayoutControl, Widget Function()> items() {
    final isLandscape = size.width > size.height;
    final videoDetail = introController.videoDetail.value;
    final isSeason = videoDetail.hasSeason;
    final isPart = videoDetail.hasParts;
    final isPgc = !videoDetailController.isUgc;
    final isPlayAll = videoDetailController.isPlayAll;
    final isFullScreen = plPlayerController.isFullScreen.value;
    final wide =
        isFullScreen || plPlayerController.isDesktopPip || size.width >= 500;
    final stream = !plPlayerController.isFileSource;
    final widgetWidth = _width;
    return {
      if (plPlayerController.showViewPoints)
        .viewPoints: () => ChapterButton(
          markers: videoDetailController,
          position: plPlayerController.position,
          wide: isLandscape && isFullScreen,
          width: widgetWidth,
          onTap: showViewPoints,
        ),

      if (plPlayerController.showDmChart)
        .dmChart: () => SignalBuilder(
          builder: (_) {
            final list = videoDetailController.dmTrend.value?.dataOrNull;
            if (list != null && list.isNotEmpty) {
              final show = videoDetailController.showDmTrendChart.value;
              return PlayerControlButton(
                width: widgetWidth,
                height: 30,
                tooltip: tr('plugin.pl_player.view.view.tooltip_16d3d3be'),
                icon: DisabledIcon(
                  disable: !show,
                  child: const Icon(
                    Icons.show_chart,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
                onTap: () =>
                    videoDetailController.showDmTrendChart.value = !show,
              );
            }
            return const SizedBox.shrink();
          },
        ),

      if (plPlayerController.isAnim)
        .superResolution: () => SignalBuilder(
          builder: (_) => PlayerChoiceMenu<SuperResolutionType>(
            tooltip: tr('plugin.pl_player.view.view.tooltip_909e8c29'),
            selected: plPlayerController.superResolutionType.value,
            guard: videoDetailController.guardSource,
            options: () => SuperResolutionType.values,
            label: (type) => type.label,
            choose: (type) => plPlayerController.setShader(type),
          ),
        ),
      if (stream && _hasEpisodes)
        .episode: () => PlayerControlButton(
          width: widgetWidth,
          height: 30,
          tooltip: tr('plugin.pl_player.view.view.tooltip_3df9d174'),
          icon: const Icon(Icons.list, size: 22, color: Colors.white),
          onTap: () {
            if (videoDetailController.isFileSource) {
              return;
            }
            // part -> playAll -> season(pgc)
            if (isPlayAll && !isPart) {
              showEpisodes(type: null);
              return;
            }
            showEpisodes(
              type: isSeason
                  ? .season
                  : isPgc
                  ? .pgc
                  : .part,
            );
          },
        ),

      if (wide)
        .fit: () => SignalBuilder(
          builder: (_) => PlayerChoiceMenu<VideoFitType>(
            tooltip: tr('plugin.pl_player.view.view.tooltip_5c6d3903'),
            selected: plPlayerController.videoFit.value,
            guard: videoDetailController.guardSource,
            options: () => VideoFitType.values,
            label: (fit) => fit.desc,
            choose: plPlayerController.toggleVideoFit,
          ),
        ),
      if (stream)
        .aiTranslate: () => SignalBuilder(
          builder: (_) {
            final languages = videoDetailController.languages.value;
            if (languages == null || languages.isEmpty) {
              return const SizedBox.shrink();
            }
            final titles = {
              '': tr('plugin.pl_player.view.view.text_68860e6b'),
              for (final language in languages)
                if (language.lang case final code? when code.isNotEmpty)
                  code: language.title ?? code,
            };
            return PlayerChoiceMenu<String>(
              tooltip: tr('plugin.pl_player.view.view.tooltip_a52a0833'),
              selected: videoDetailController.currLang.value,
              guard: videoDetailController.guardSource,
              options: () => titles.keys.toList(),
              label: (code) => titles[code]!,
              choose: videoDetailController.setLanguage,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: widgetWidth,
                height: 30,
                child: const Icon(
                  Icons.translate,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),

      .subtitle: () => SubtitleMenu(
        videoDetailController: videoDetailController,
        width: widgetWidth,
      ),
      .speed: () => SignalBuilder(
        builder: (_) => PlayerChoiceMenu<double>(
          tooltip: tr('plugin.pl_player.view.view.tooltip_55020185'),
          selected: plPlayerController.playbackSpeed,
          guard: videoDetailController.guardSource,
          options: () => plPlayerController.speedList,
          label: (speed) =>
              tr('plugin.pl_player.view.view.text_16b83bf4', [speed]),
          semantics: (speed) =>
              tr('plugin.pl_player.view.view.text_6bb780e5', [speed]),
          choose: plPlayerController.setManualPlaybackSpeed,
        ),
      ),
      if (stream && wide)
        .qa: () => SignalBuilder(
          builder: (_) {
            final current = videoDetailController.currentVideoQa.value;
            final videos = videoDetailController.data.dash?.video;
            if (current == null || videos == null || videos.isEmpty) {
              return const SizedBox.shrink();
            }
            final available = videos.availableVideoQualities;
            final labels = videoDetailController.qualityLabels;
            return PlayerChoiceMenu<int>(
              tooltip: tr('plugin.pl_player.view.view.tooltip_77ccdb7b'),
              selected: current.code,
              guard: videoDetailController.guardSource,
              options: () => labels.keys.toList(),
              label: (value) => labels[value]!,
              enabled: available.contains,
              choose: videoDetailController.selectVideoQuality,
              padding: const EdgeInsets.only(left: 15, right: 10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  current.shortDesc,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            );
          },
        ),
    };
  }

  Widget _skip({required bool next}) => PlayerControlButton(
    width: PlayerControlButton.bottomTarget,
    height: PlayerControlButton.bottomTarget,
    tooltip: tr(
      next
          ? 'plugin.pl_player.view.view.tooltip_5598ae0e'
          : 'plugin.pl_player.view.view.tooltip_9af8d848',
    ),
    icon: Icon(
      next ? Icons.skip_next : Icons.skip_previous,
      size: 22,
      color: Colors.white,
    ),
    onTap: () {
      final moved = next
          ? introController.nextPlay(manual: true)
          : introController.prevPlay(manual: true);
      if (!moved) {
        SmartDialog.showToast(
          tr(
            next
                ? 'plugin.pl_player.view.view.showtoast_ae2523c9'
                : 'plugin.pl_player.view.view.showtoast_541c9647',
          ),
        );
      }
    },
  );

  Widget _fullscreen() {
    final isFullScreen = plPlayerController.isFullScreen.value;
    return PlayerControlButton(
      width: PlayerControlButton.bottomTarget,
      height: PlayerControlButton.bottomTarget,
      tooltip: isFullScreen
          ? tr('plugin.pl_player.view.view.tooltip_0f1505b6')
          : tr('plugin.pl_player.view.view.tooltip_22ea3f47'),
      icon: isFullScreen
          ? const Icon(Icons.fullscreen_exit, size: 24, color: Colors.white)
          : const Icon(Icons.fullscreen, size: 24, color: Colors.white),
      onTap: () => plPlayerController.triggerFullScreen(status: !isFullScreen),
      onSecondaryTap: () => plPlayerController.triggerFullScreen(
        status: !isFullScreen,
        inAppFullScreen: true,
      ),
    );
  }

  Widget build(BuildContext context) {
    const danmakuStyle = ButtonStyle(padding: WidgetStatePropertyAll(.zero));
    final isNotFileSource = !plPlayerController.isFileSource;
    final buttons = items();
    final widgetWidth = _width;
    final layout = plPlayerController.fullscreenLayout.value;
    final ordered = plPlayerController.usesFullscreenLayout
        ? layout.items(.bottom).where(layout.showInBar)
        : buttons.keys;
    return PlayerBar(
      left: Row(
        mainAxisSize: .min,
        children: [
          plPlayerController.playPauseButton(),
          SignalBuilder(
            builder: (_) => PlaybackTime(
              position: DurationUtils.formatDuration(
                plPlayerController.position.value,
              ),
              duration: DurationUtils.formatDuration(
                plPlayerController.duration.value,
              ),
            ),
          ),
          if (!isNotFileSource || _hasEpisodes) ...[
            _skip(next: false),
            _skip(next: true),
          ],
        ],
      ),
      right: Row(
        mainAxisSize: .min,
        children: [
          if (isNotFileSource) ...[
            SizedBox(
              width: widgetWidth,
              height: 34,
              child: IconButton(
                tooltip: tr(
                  'pages.video.widgets.header_control.tooltip_cc6c505f',
                ),
                style: danmakuStyle,
                onPressed: () =>
                    videoDetailController.showShootDanmakuSheet(context),
                icon: const Icon(
                  Icons.comment_outlined,
                  size: 19,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(
              width: widgetWidth,
              height: 34,
              child: SignalBuilder(
                builder: (_) {
                  final enableShowDanmaku =
                      plPlayerController.enableShowDanmaku.value;
                  return IconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_control.tooltip_4d376ef0',
                      [
                        enableShowDanmaku
                            ? tr(
                                'pages.video.widgets.header_control.argument_3fd47edc',
                              )
                            : tr(
                                'pages.video.widgets.header_control.argument_8da97ddd',
                              ),
                      ],
                    ),
                    style: danmakuStyle,
                    onPressed: plPlayerController.toggleDanmaku,
                    icon: enableShowDanmaku
                        ? const Icon(
                            size: 20,
                            CustomIcons.dm_on,
                            color: Colors.white,
                          )
                        : const Icon(
                            size: 20,
                            CustomIcons.dm_off,
                            color: Colors.white,
                          ),
                  );
                },
              ),
            ),
          ],
          SizedBox(
            width: widgetWidth,
            height: 34,
            child: IconButton(
              tooltip: tr(
                'pages.video.widgets.header_control.tooltip_316cf8c1',
              ),
              style: danmakuStyle,
              onPressed: showDanmakuSettings,
              icon: const Icon(
                size: 20,
                CustomIcons.dm_settings,
                color: Colors.white,
              ),
            ),
          ),
          for (final item in ordered)
            if (buttons[item] case final build?) build(),
          if (plPlayerController.usesFullscreenLayout ||
              !plPlayerController.isDesktopPip)
            _fullscreen(),
        ],
      ),
    );
  }
}
