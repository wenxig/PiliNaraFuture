import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/msg_feed_sys_msg_.dart';
import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/presentation/notices.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/refresh.dart';

class NoticeList<T> extends StatelessWidget {
  const NoticeList({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.grouped = false,
    this.system = false,
  });

  final NoticeController<T> controller;
  final Widget Function(BuildContext, T) itemBuilder;
  final bool grouped;
  final bool system;

  @override
  Widget build(BuildContext context) => AppRefresh(
    onRefresh: controller.onRefresh,
    child: CustomScrollView(
      controller: controller.scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          sliver: LoadView.sliver(
            source: controller.loadingState,
            builder: (context, state) => switch (state) {
              Loading() => _loading(),
              Success(:final response) => _content(
                Theme.of(context),
                response ?? const [],
              ),
              Failure(:final errMsg) => HttpError(
                errMsg: errMsg,
                onReload: controller.onReload,
              ),
            },
          ),
        ),
      ],
    ),
  );

  Widget _loading() {
    final skeleton = system
        ? const MsgFeedSysMsgSkeleton()
        : const MsgFeedTopSkeleton();
    final list = SliverPrototypeExtentList(
      prototypeItem: skeleton,
      delegate: SliverSingleChildDelegate(count: 12, child: skeleton),
    );
    return system
        ? SliverSafeArea(top: false, bottom: false, sliver: list)
        : list;
  }

  Widget _content(ThemeData theme, List<T> rows) {
    final recent = controller.latest;
    final manual = controller.manual;
    if (rows.isEmpty && recent.isEmpty && !manual) {
      return HttpError(onReload: controller.onReload);
    }
    final divider = Divider(
      indent: 72,
      endIndent: 20,
      height: 6,
      color: Colors.grey.withValues(alpha: 0.1),
    );
    Widget section(List<T> items, {required bool last}) => SliverList.separated(
      itemCount: items.length,
      itemBuilder: (context, index) {
        if (last && !manual && index == items.length - 1) {
          controller.onLoadMore();
        }
        return itemBuilder(context, items[index]);
      },
      separatorBuilder: (_, _) => divider,
    );
    return SliverMainAxisGroup(
      slivers: [
        if (recent.isNotEmpty) ...[
          _buildHeader(theme, tr('messages.latest')),
          section(recent, last: rows.isEmpty),
        ],
        if (rows.isNotEmpty) ...[
          if (grouped) _buildHeader(theme, tr('messages.total')),
          section(rows, last: true),
        ],
        if (manual)
          SliverToBoxAdapter(
            child: Center(
              child: TextButton(
                onPressed: controller.onLoadMore,
                child: Text(tr('messages.retryEarlier')),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(ThemeData theme, String title) {
    return SliverSafeArea(
      top: false,
      bottom: false,
      sliver: SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Text(
            title,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
