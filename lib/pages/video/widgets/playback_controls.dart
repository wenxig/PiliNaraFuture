import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/features/danmaku/rendering/mask/frame.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/features/player/presentation/surface.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/widgets/end_screen.dart';
import 'package:pilinarafuture/pages/video/widgets/export_clip.dart';
import 'package:pilinarafuture/pages/video/widgets/playback_toolbar.dart';
import 'package:pilinarafuture/pages/video/widgets/video_buttons.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/related_picker.dart';

final class VideoPageControls implements VideoOverlay {
  const VideoPageControls({
    required this.introController,
    required this.showEpisodes,
    required this.showViewPoints,
    required this.showDanmakuSettings,
  });
  final CommonIntroController introController;
  final ugc.ShowEpisodes showEpisodes;
  final VoidCallback showViewPoints;
  final VoidCallback showDanmakuSettings;

  VideoDetailController get videoDetailController =>
      introController.videoDetailCtr;
  PlPlayerController get plPlayerController =>
      videoDetailController.plPlayerController;
  @override
  ProgressMarkers get markers => videoDetailController;
  @override
  ValueListenable<DanmakuMaskFrame?> get mask =>
      videoDetailController.danmakuMaskController.frame;
  @override
  bool get subtitlesActive =>
      videoDetailController.vttSubtitlesIndex.value != 0;
  @override
  bool get showRelated =>
      introController is UgcIntroController &&
      videoDetailController.showRelatedVideo;
  @override
  bool get endScreenVisible => videoDetailController.endScreen.visible.value;
  @override
  bool get interactive => videoDetailController.showSteinEdgeInfo.value;
  @override
  int? get durationMs => videoDetailController.data.timeLength;
  @override
  Future<void> exportClip(BuildContext context) =>
      exportVideoClip(context, videoDetailController);

  PlaybackToolbar _controls(Size size) => PlaybackToolbar(
    introController: introController,
    size: size,
    showEpisodes: showEpisodes,
    showViewPoints: showViewPoints,
    showDanmakuSettings: showDanmakuSettings,
  );

  @override
  Widget toolbar(BuildContext context, Size size) =>
      _controls(size).build(context);

  @override
  Map<PlayerLayoutControl, Widget?> floating(
    BuildContext context,
    Size size,
    FullscreenLayout layout,
  ) {
    late final buttons = videoButtons(context, introController);
    late final bottom = _controls(size).items();
    return {
      for (final item in layout.placement.positions.keys)
        if (item.region != .left && item.region != .right)
          item: switch (item.region) {
            .header => buttons.header[item],
            .actions =>
              plPlayerController.isFileSource ? null : buttons.actions[item],
            .bottom => bottom[item]?.call(),
            _ => null,
          },
    };
  }

  @override
  Widget related(GlobalKey<RelatedPickerState> key) {
    final ugcController = introController;
    if (ugcController is! UgcIntroController) return const SizedBox.shrink();
    final detail = videoDetailController;
    final related = detail.related;
    return SignalBuilder(
      builder: (_) {
        if (plPlayerController.controlsLock.value ||
            detail.showSteinEdgeInfo.value) {
          return const SizedBox.shrink();
        }
        final items = related.loadingState.value.dataOrNull;
        void select(HotVideoItemModel item) {
          detail.endScreen.dismiss();
          ugcController.onChangeEpisode(
            ugc.BaseEpisodeItem(
              aid: item.aid,
              bvid: item.bvid,
              cid: item.cid,
              cover: item.cover,
              title: item.title,
            ),
            manual: true,
          );
        }

        if (detail.endScreen.visible.value) {
          return VideoEndScreen(
            intro: ugcController,
            items: items ?? const [],
            onSelect: select,
          );
        }
        if (items == null || items.isEmpty) return const SizedBox.shrink();
        return RelatedPicker(
          key: key,
          items: items,
          controlsVisible: plPlayerController.showControls.value,
          onOpen: () => plPlayerController.controls = false,
          onSelect: select,
        );
      },
    );
  }
}
