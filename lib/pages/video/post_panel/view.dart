import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/time_range_editor.dart';
import 'package:pilinarafuture/design/value_menu.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/drafts.dart';
import 'package:pilinarafuture/features/segments/application/preview.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/action_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/post_segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';

class PostPanel extends CommonSlidePage {
  const PostPanel({
    super.key,
    super.enableSlide,
    required this.draft,
    required this.current,
    required this.position,
    required this.duration,
    required this.applied,
    this.preview,
  });
  final SegmentDraft draft;
  final bool Function() current;
  final double Function() position;
  final double duration;
  final SegmentPreview? preview;
  final Future<void> Function(List<SegmentItemModel>) applied;

  @override
  State<PostPanel> createState() => _PostPanelState();
}

class _PostPanelState extends State<PostPanel> with CommonSlideMixin {
  SegmentDraft get draft => widget.draft;
  late double bottom;

  @override
  void dispose() {
    widget.preview?.close();
    super.dispose();
  }

  @override
  Widget buildPage() => SignalBuilder(
    builder: (_) {
      final list = draft.rows;
      final enabled = widget.current();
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
                onPressed: enabled
                    ? () {
                        if (widget.current()) draft.add(widget.position());
                      }
                    : null,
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
        body: AbsorbPointer(absorbing: !enabled, child: buildList()),
        fab: list.isEmpty
            ? null
            : Padding(
                padding: .only(
                  right: kFloatingActionButtonMargin,
                  bottom: kFloatingActionButtonMargin + bottom,
                ),
                child: FloatingActionButton(
                  tooltip: tr('pages.video.post_panel.view.tooltip_08a85f4a'),
                  onPressed: !enabled || draft.posting ? null : _confirm,
                  child: const Icon(Icons.check),
                ),
              ),
      );
    },
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    bottom = MediaQuery.viewPaddingOf(context).bottom;
  }

  @override
  Widget buildList() {
    final list = draft.rows;
    if (list.isEmpty) {
      return scrollableError;
    }
    return ListView.builder(
      key: ObjectKey(PrimaryScrollController.maybeOf(context)),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: 88 + bottom),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return _buildItem(list[index]);
      },
    );
  }

  Future<void> _confirm() async {
    if (!widget.current() || draft.posting) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: Text(tr('pages.video.post_panel.view.text_455a98d0')),
      confirmLabel: tr('pages.video.post_panel.view.text_dd2872aa'),
    );
    if (!confirmed || !mounted || !widget.current()) return;
    final panel = widget;
    final result = await panel.draft.submit(panel.duration);
    if (result == null || !panel.current()) return;
    if (result case Success(:final response)) {
      await panel.applied(response);
      if (!mounted || !panel.current()) return;
      if (panel.draft.rows.isEmpty) finishRoute(context);
      SmartDialog.showToast(
        tr('pages.video.post_panel.view.showtoast_205dfc7c'),
      );
    } else if (mounted) {
      SmartDialog.showToast(
        tr('pages.video.post_panel.view.showtoast_4e8a4ecb', [result]),
      );
    }
  }

  Widget _buildItem(PostSegmentModel item) {
    void change(PostSegmentModel? value) {
      if (mounted && widget.current()) draft.change(item, value);
    }

    return Stack(
      key: ObjectKey(item),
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
          child: Column(
            spacing: 8,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (item.actionType != ActionType.full)
                TimeRangeEditor(
                  value: item.segment,
                  currentPosition: widget.position,
                  duration: widget.duration,
                  point: item.category == SegmentType.poi_highlight,
                  onChanged: (range) => change(item.edit(times: range)),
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
                    onSelected: (e) => change(item.edit(type: e)),
                    itemBuilder: (context) => SegmentType.values
                        .map(
                          (e) => PopupMenuItem(value: e, child: Text(e.title)),
                        )
                        .toList(),
                    getSelectTitle: (category) => category.title,
                  ),
                  if (item.category.isGroup)
                    ValueMenu<SegmentSubCategory>(
                      title: tr('segments.subcategory'),
                      value:
                          item.subCategory ?? item.category.subCategories.first,
                      onSelected: (sub) => change(item.edit(sub: sub)),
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
                    onSelected: (e) => change(item.edit(action: e)),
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
        Positioned(
          top: 0,
          right: 4,
          child: iconButton(
            context: context,
            size: 26,
            tooltip: tr('pages.video.post_panel.view.tooltip_6135d415'),
            icon: const Icon(Icons.clear),
            onPressed: () => change(null),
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
            onPressed: widget.preview == null
                ? null
                : () => widget.preview!.play(item.segment),
          ),
        ),
      ],
    );
  }
}
