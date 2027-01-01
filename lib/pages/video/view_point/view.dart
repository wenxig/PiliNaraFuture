import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

class ViewPointsPage extends CommonSlidePage {
  const ViewPointsPage({
    super.key,
    super.enableSlide,
    required this.videoDetailController,
    required this.plPlayerController,
  });

  final VideoDetailController videoDetailController;
  final PlPlayerController? plPlayerController;

  @override
  State<ViewPointsPage> createState() => _ViewPointsPageState();
}

class _ViewPointsPageState extends State<ViewPointsPage>
    with CommonSlideMixin, ScrollOffsetMixin {
  VideoDetailController get videoDetailController =>
      widget.videoDetailController;
  PlPlayerController? get plPlayerController => widget.plPlayerController;

  @override
  final scrollController = ScrollController();

  @override
  late final int itemIndex;
  @override
  int get itemCount => videoDetailController.viewPointList.length;

  ColorScheme get colorScheme => theme.colorScheme;

  @override
  void initState() {
    super.initState();
    final posInSeconds =
        videoDetailController.plPlayerController.position.value;
    itemIndex = max(
      0,
      videoDetailController.viewPointList.indexWhere((e) {
        if (e.from != null && e.to != null) {
          return posInSeconds >= e.from! && posInSeconds < e.to!;
        }
        return false;
      }),
    );
    if (itemIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback(jumpToCurrent);
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget buildPage() {
    return SimpleScaffold(
      appBar: Container(
        height: 45,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colorScheme.outline.withValues(alpha: 0.1),
            ),
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                tr('pages.video.view_point.view.text_dbb3bdfd'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
            Text(
              tr('pages.video.view_point.view.text_a5d8c6f7'),
              style: const TextStyle(fontSize: 16),
            ),
            SignalBuilder(
              builder: (_) => Transform.scale(
                alignment: .centerLeft,
                scale: 0.8,
                child: Switch(
                  value: videoDetailController.showVP.value,
                  onChanged: (value) {
                    videoDetailController.showVP.set(value);
                    if (plPlayerController?.tempPlayerConf != true) {
                      prefs.write(K.showViewPointsOverlay.to(value));
                    }
                  },
                ),
              ),
            ),
            iconButton(
              context: context,
              size: 30,
              icon: const Icon(Icons.clear),
              tooltip: tr('pages.video.view_point.view.tooltip_3fd47edc'),
              onPressed: () => finishRoute(context),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
      body: buildList(),
    );
  }

  @override
  Widget buildList() {
    return CustomScrollView(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            top: EpisodeLayout.top,
            bottom:
                MediaQuery.viewPaddingOf(context).bottom + EpisodeLayout.bottom,
          ),
          sliver: SliverFixedExtentList.builder(
            itemExtent: EpisodeLayout.single,
            itemCount: videoDetailController.viewPointList.length,
            itemBuilder: (context, index) {
              final segment = videoDetailController.viewPointList[index];
              return Padding(
                padding: const .only(bottom: 2),
                child: _buildItem(segment, itemIndex == index),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItem(ViewPointSegment segment, bool isCurr) {
    return Material(
      type: .transparency,
      child: InkWell(
        onTap: segment.from != null
            ? () {
                if (!finishRoute(context)) return;
                plPlayerController?.seekTo(Duration(seconds: segment.from!));
              }
            : null,
        child: Padding(
          padding: const .symmetric(horizontal: Style.safeSpace, vertical: 5),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              NetworkImgLayer(src: segment.url, width: 160, height: 100),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  spacing: 10,
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      segment.title ?? '',
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: isCurr
                          ? TextStyle(
                              fontWeight: .bold,
                              color: colorScheme.primary,
                            )
                          : null,
                    ),
                    Text(
                      '${segment.from != null ? DurationUtils.formatDuration(segment.from) : ''} - '
                      '${segment.to != null ? DurationUtils.formatDuration(segment.to) : ''}',
                      style: TextStyle(color: colorScheme.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
