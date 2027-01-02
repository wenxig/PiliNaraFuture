import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/mention_controller.dart';
import 'package:pilinarafuture/features/dynamics/presentation/mention_item.dart';
import 'package:pilinarafuture/features/dynamics/presentation/picker.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class DynMentionPanel extends StatefulWidget {
  const DynMentionPanel({
    super.key,
    this.scrollController,
    this.onCachePos,
    this.top,
  });

  final ScrollController? scrollController;
  final ValueChanged<double>? onCachePos;
  final MentionItem? top;

  static Future<List<MentionItem>?> onDynMention(
    BuildContext context, {
    double offset = 0,
    ValueChanged<double>? onCachePos,
    MentionItem? top,
  }) {
    return showComposerPicker<List<MentionItem>>(
      context,
      offset: offset,
      builder: (scrollController) => DynMentionPanel(
        scrollController: scrollController,
        onCachePos: onCachePos,
        top: top,
      ),
    );
  }

  @override
  State<DynMentionPanel> createState() => _DynMentionPanelState();
}

class _DynMentionPanelState extends State<DynMentionPanel> with ModelOwner {
  late final _controller = own(DynMentionController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.paddingOf(context).bottom;
    return ComposerPicker(
      results: _controller,
      hint: tr('pages.dynamics_mention.view.hinttext_ff8fe4fe'),
      scrollController: widget.scrollController,
      onCachePos: widget.onCachePos,
      child: ScaffoldLayout(
        body: CustomScrollView(
          controller: widget.scrollController,
          slivers: [
            LoadView.sliver(
              source: _controller.loadingState,
              builder: (_, state) => _buildBody(theme, state),
            ),
            SliverToBoxAdapter(child: SizedBox(height: padding + 100)),
          ],
        ),
        fab: ListenableBuilder(
          listenable: _controller.selection,
          builder: (context, _) {
            final selection = _controller.selection;
            final hidden = selection.isEmpty;
            return Padding(
              padding: .only(
                right: kFloatingActionButtonMargin,
                bottom: kFloatingActionButtonMargin + padding,
              ),
              child: ViewInsetsSafeArea(
                child: IgnorePointer(
                  ignoring: hidden,
                  child: ExcludeSemantics(
                    excluding: hidden,
                    child: AnimatedSlide(
                      curve: AppMotion.out,
                      offset: hidden ? const Offset(0, 3) : Offset.zero,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.press,
                      child: FloatingActionButton(
                        onPressed: () {
                          if (!selection.isEmpty) {
                            finishRoute(
                              context,
                              List<MentionItem>.unmodifiable(selection.items),
                            );
                          }
                        },
                        child: const Icon(Icons.check),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<MentionGroup>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => const SliverPadding(
        padding: EdgeInsets.only(top: 8),
        sliver: linearLoading,
      ),
      Success<List<MentionGroup>?>(:final response) =>
        response != null && response.isNotEmpty
            ? SliverMainAxisGroup(
                slivers: [
                  if (_controller.keyword.isEmpty)
                    if (widget.top case final top?)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const .only(top: 5),
                          child: DynMentionItem(
                            item: top,
                            onTap: () => finishRoute(context, [top]),
                          ),
                        ),
                      ),
                  ...response.map((group) {
                    if (group.items.isNullOrEmpty) {
                      return const SliverToBoxAdapter();
                    }
                    return SliverMainAxisGroup(
                      slivers: [
                        SliverPinnedHeader(
                          backgroundColor:
                              theme.bottomSheetTheme.backgroundColor,
                          child: Padding(
                            padding: const .symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(group.groupName!),
                          ),
                        ),
                        SliverList.builder(
                          itemCount: group.items!.length,
                          itemBuilder: (context, index) {
                            final item = group.items![index];
                            return DynMentionItem(
                              item: item,
                              onTap: () => finishRoute(context, [item]),
                              selection: _controller.selection,
                            );
                          },
                        ),
                      ],
                    );
                  }),
                ],
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }
}
