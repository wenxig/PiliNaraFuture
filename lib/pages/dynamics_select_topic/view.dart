import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/picker.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';
import 'package:pilinarafuture/pages/dynamics_select_topic/controller.dart';
import 'package:pilinarafuture/pages/dynamics_select_topic/widgets/item.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class SelectTopicPanel extends StatefulWidget {
  const SelectTopicPanel({super.key, this.scrollController, this.onCachePos});

  final ScrollController? scrollController;
  final ValueChanged<double>? onCachePos;

  static Future<TopicItem?> onSelectTopic(
    BuildContext context, {
    double offset = 0,
    ValueChanged<double>? onCachePos,
  }) {
    return showComposerPicker<TopicItem>(
      context,
      offset: offset,
      builder: (scrollController) => SelectTopicPanel(
        scrollController: scrollController,
        onCachePos: onCachePos,
      ),
    );
  }

  @override
  State<SelectTopicPanel> createState() => _SelectTopicPanelState();
}

class _SelectTopicPanelState extends State<SelectTopicPanel> with ModelOwner {
  late final _controller = own(SelectTopicController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ComposerPicker(
      results: _controller,
      hint: tr('pages.dynamics_select_topic.view.hinttext_eccc2373'),
      scrollController: widget.scrollController,
      onCachePos: widget.onCachePos,
      child: LoadView(
        source: _controller.loadingState,
        builder: (_, state) => _buildBody(theme, state),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<TopicItem>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success<List<TopicItem>?>(:final response) =>
        response != null && response.isNotEmpty
            ? ListView.builder(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
                ),
                controller: widget.scrollController,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _controller.onLoadMore();
                  }
                  return DynTopicItem(
                    item: response[index],
                    onTap: (item) => finishRoute(context, item),
                  );
                },
                itemCount: response.length,
              )
            : _errWidget(),
      Failure(:final errMsg) => _errWidget(errMsg),
    };
  }

  Widget _errWidget([String? errMsg]) => scrollErrorWidget(
    errMsg: errMsg,
    controller: widget.scrollController,
    onReload: _controller.onReload,
  );
}
