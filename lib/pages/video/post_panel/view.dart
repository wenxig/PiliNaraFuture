import 'dart:async';
import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/time_range_editor.dart';
import 'package:pilinarafuture/design/value_menu.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/action_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/post_segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';

class PostPanel extends CommonSlidePage {
  const PostPanel({
    super.key,
    super.enableSlide,
    required this.videoDetailController,
    required this.plPlayerController,
  });

  final VideoDetailController videoDetailController;
  final PlPlayerController plPlayerController;

  @override
  State<PostPanel> createState() => _PostPanelState();
}

class _PostPanelState extends State<PostPanel> with CommonSlideMixin {
  late final VideoDetailController videoDetailController =
      widget.videoDetailController;
  late final PlPlayerController plPlayerController = widget.plPlayerController;
  late final List<PostSegmentModel> list = videoDetailController.postList;

  double get videoDuration => plPlayerController.durationInMilliseconds / 1000;

  double currentPos() => plPlayerController.positionInMilliseconds / 1000;

  late double bottom;

  @override
  Widget buildPage() {
    return SimpleScaffold(
      appBar: SizedBox(
        height: 45,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                tr('pages.video.post_panel.view.text_c015543e'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
            iconButton(
              size: 32,
              context: context,
              tooltip: tr('pages.video.post_panel.view.tooltip_780e77bb'),
              onPressed: () {
                setState(() {
                  list.insert(
                    0,
                    PostSegmentModel(
                      segment: Pair(first: 0, second: currentPos()),
                      category: SegmentType.sponsor,
                      actionType: ActionType.skip,
                    ),
                  );
                });
              },
              icon: const Icon(Icons.add),
            ),
            const SizedBox(width: 10),
            iconButton(
              size: 32,
              context: context,
              tooltip: tr('pages.video.post_panel.view.tooltip_3fd47edc'),
              onPressed: () => finishRoute(context),
              icon: const Icon(Icons.close),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
      body: buildList(),
      fab: list.isEmpty
          ? null
          : Padding(
              padding: .only(
                right: kFloatingActionButtonMargin,
                bottom: kFloatingActionButtonMargin + bottom,
              ),
              child: FloatingActionButton(
                tooltip: tr('pages.video.post_panel.view.tooltip_08a85f4a'),
                onPressed: () => showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      tr('pages.video.post_panel.view.text_455a98d0'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => finishRoute(context),
                        child: Text(
                          tr('pages.video.post_panel.view.text_2cd0f3be'),
                          style: TextStyle(color: theme.colorScheme.outline),
                        ),
                      ),
                      TextButton(
                        onPressed: _onPost,
                        child: Text(
                          tr('pages.video.post_panel.view.text_dd2872aa'),
                        ),
                      ),
                    ],
                  ),
                ),
                child: const Icon(Icons.check),
              ),
            ),
    );
  }

  late Key _key;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = PrimaryScrollController.of(context);
    _key = ValueKey(controller.hashCode);
    bottom = MediaQuery.viewPaddingOf(context).bottom;
  }

  @override
  Widget buildList() {
    if (list.isEmpty) {
      return scrollableError;
    }
    return ListView.builder(
      key: _key,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: 88 + bottom),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return _buildItem(index, list[index]);
      },
    );
  }

  Future<void> _onPost() async {
    Get.back();
    final res = await SponsorBlock.postSkipSegments(
      bvid: videoDetailController.bvid,
      cid: videoDetailController.cid.value,
      videoDuration: videoDuration,
      segments: list,
    );

    if (res case Success(:final response)) {
      Get.back();
      SmartDialog.showToast(
        tr('pages.video.post_panel.view.showtoast_205dfc7c'),
      );
      list.clear();
      videoDetailController.handleSBData(response);
      if (videoDetailController.blockListener == null) {
        videoDetailController.initSkip();
      }
    } else {
      SmartDialog.showToast(
        tr('pages.video.post_panel.view.showtoast_4e8a4ecb', [res]),
      );
    }
  }

  Widget _buildItem(int index, PostSegmentModel item) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.onInverseSurface,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
          ),
          child: StatefulBuilder(
            builder: (context, update) => Column(
              spacing: 8,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (item.actionType != ActionType.full)
                  TimeRangeEditor(
                    value: (
                      start: item.segment.first,
                      end: item.segment.second,
                    ),
                    currentPosition: currentPos,
                    duration: videoDuration,
                    point: item.category == SegmentType.poi_highlight,
                    onChanged: (range) => update(() {
                      item.segment = Pair(
                        first: range.start,
                        second: range.end,
                      );
                    }),
                  ),
                Wrap(
                  runSpacing: 8,
                  spacing: 16,
                  children: [
                    ValueMenu(
                      title: tr(
                        'pages.video.post_panel.view.popupmenutext_51555995',
                      ),
                      value: item.category,
                      onSelected: (e) => update(() {
                        item.category = e;
                        item.subCategory = e.isGroup
                            ? item.subCategory?.group == e
                                  ? item.subCategory
                                  : e.subCategories.first
                            : null;
                        if (!e.toActionType.contains(item.actionType)) {
                          item.actionType = e.toActionType.first;
                        }
                        if (e == SegmentType.poi_highlight) {
                          item.segment.second = item.segment.first;
                        } else if (item.actionType == ActionType.full) {
                          item.segment = Pair(first: 0, second: 0);
                        }
                      }),
                      itemBuilder: (context) => SegmentType.values
                          .map(
                            (e) =>
                                PopupMenuItem(value: e, child: Text(e.title)),
                          )
                          .toList(),
                      getSelectTitle: (category) => category.title,
                    ),
                    if (item.category.isGroup)
                      ValueMenu<SegmentSubCategory>(
                        title: '子类别',
                        value:
                            item.subCategory ??
                            item.category.subCategories.first,
                        onSelected: (sub) =>
                            update(() => item.subCategory = sub),
                        itemBuilder: (context) => item.category.subCategories
                            .map(
                              (sub) => PopupMenuItem(
                                value: sub,
                                child: Text(sub.subTitle),
                              ),
                            )
                            .toList(),
                        getSelectTitle: (sub) => sub.subTitle,
                      ),
                    ValueMenu(
                      title: tr(
                        'pages.video.post_panel.view.popupmenutext_defae7c9',
                      ),
                      value: item.actionType,
                      onSelected: (e) => update(() {
                        item.actionType = e;
                        if (e == ActionType.full) {
                          item.segment = Pair(first: 0, second: 0);
                        }
                      }),
                      itemBuilder: (context) => ActionType.values
                          .map(
                            (e) => PopupMenuItem(
                              enabled: item.category.toActionType.contains(e),
                              value: e,
                              child: Text(e.title),
                            ),
                          )
                          .toList(),
                      getSelectTitle: (i) => i.title,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 4,
          child: iconButton(
            context: context,
            size: 26,
            tooltip: tr('pages.video.post_panel.view.tooltip_6135d415'),
            icon: const Icon(Icons.clear),
            onPressed: () {
              setState(() {
                list.removeAt(index);
              });
            },
          ),
        ),
        Positioned(
          top: 0,
          left: 4,
          child: iconButton(
            context: context,
            size: 26,
            tooltip: tr('pages.video.post_panel.view.tooltip_13d61fea'),
            icon: const Icon(Icons.preview_outlined),
            onPressed: () async {
              final player = plPlayerController.videoPlayerController;
              if (player != null) {
                final start = (item.segment.first * 1000).round();
                Future<void> seekTo() => plPlayerController.seekTo(
                  Duration(milliseconds: (item.segment.second * 1000).round()),
                );
                if (start <= 0) {
                  seekTo();
                  if (!player.state.playing) {
                    await plPlayerController.play();
                  }
                  return;
                }
                final seek = max(0, start - 2000);
                await plPlayerController.seekTo(Duration(milliseconds: seek));
                if (!player.state.playing) {
                  await plPlayerController.play();
                }
                if (start > seek) {
                  final posSub = player.stream.position.listen(
                    null,
                    cancelOnError: true,
                  );
                  final timer = Timer(
                    const Duration(seconds: 10),
                    posSub.cancel,
                  );
                  final duration = Duration(milliseconds: start);
                  posSub.onData((pos) {
                    if (pos >= duration) {
                      seekTo();
                      timer.cancel();
                      posSub.cancel();
                    }
                  });
                } else {
                  seekTo();
                }
              }
            },
          ),
        ),
      ],
    );
  }
}
