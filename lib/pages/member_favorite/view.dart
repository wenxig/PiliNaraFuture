import 'dart:math' show pi;

import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_card_h.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/sliver.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/application/profile.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/features/favorites/presentation/profile_card.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/member_favorite/controller.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/pagination.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberFavorite extends StatefulWidget {
  const MemberFavorite({super.key, required this.mid});

  final int mid;

  @override
  State<MemberFavorite> createState() => _MemberFavoriteState();
}

class _MemberFavoriteState extends State<MemberFavorite>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  @override
  bool get wantKeepAlive => true;

  late final MemberFavoriteCtr _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(MemberFavoriteCtr(mid: widget.mid));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return AppRefresh(
      isClampingScrollPhysics: true,
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(theme, _controller.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<ProfileFolders>> loadingState,
  ) => resultsSliver(
    loadingState,
    onReload: _controller.onReload,
    loading: () => SliverPadding(
      padding: const EdgeInsets.only(top: 7),
      sliver: SliverGrid(
        gridDelegate: gridDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 10,
          child: VideoCardHSkeleton(),
        ),
      ),
    ),
    content: (sections) => SliverMainAxisGroup(
      slivers: [
        for (final section in sections) _buildItem(theme, section),
      ],
    ),
  );

  Widget _buildItem(ThemeData theme, ProfileFolders section) {
    final colors = theme.colorScheme;
    return SliverMainAxisGroup(
      key: ObjectKey(section),
      slivers: [
        SliverPinnedHeader(
          child: Material(
            color: colors.surface,
            child: SignalBuilder(
              builder: (context) {
                final expanded = section.expanded.value;
                return Semantics(
                  expanded: expanded,
                  button: true,
                  child: InkWell(
                    onTap: () {
                      if (section.source == FolderSource.created &&
                          section.expanded.peek()) {
                        final position = Scrollable.maybeOf(
                          context,
                          axis: Axis.vertical,
                        )?.position;
                        if (position != null &&
                            position.pixels > position.minScrollExtent) {
                          position.jumpTo(position.minScrollExtent);
                        }
                      }
                      section.expanded.invert();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          DisclosureMotion(
                            open: expanded,
                            builder: (_, t, child) =>
                                Transform.rotate(angle: t * pi, child: child),
                            child: Icon(
                              Icons.expand_more,
                              color: colors.outline,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              section.title ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            section.count.toString(),
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        SignalBuilder(
          builder: (_) {
            final items = section.rows;
            return SliverMorph(
              open: section.expanded.value,
              sliver: SliverMainAxisGroup(
                slivers: [
                  if (items.isNotEmpty)
                    SliverGrid.builder(
                      gridDelegate: gridDelegate,
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final item = items[index];
                        return ProfileFolderCard(
                          item: item,
                          onDelete: () => section.remove(item),
                        );
                      },
                    ),
                  if (section.hasMore)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Center(
                          child: PaginationButton(
                            busy: section.busy,
                            retry: section.failed,
                            onPressed: () {
                              if (!_controller.isLoading) section.next();
                            },
                            label: tr(
                              'pages.member_favorite.view.text_dee4fb15',
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (items.isEmpty)
                    const SliverToBoxAdapter(),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
