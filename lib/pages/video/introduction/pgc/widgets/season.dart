import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/features/video/presentation/episode_scrolls.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';

class SeasonPanel extends StatefulWidget {
  const SeasonPanel({
    super.key,
    required this.pgcController,
  });

  final PgcIntroController pgcController;

  @override
  State<SeasonPanel> createState() => _SeasonPanelState();
}

class _SeasonPanelState extends State<SeasonPanel> {
  final _scrolls = EpisodeScrolls();
  PgcIntroController get pgcController => widget.pgcController;
  int? _shown;
  @override
  void dispose() {
    _scrolls.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seasons = pgcController.pgcItem.seasons;
    if (seasons == null || seasons.isEmpty) return const SizedBox.shrink();
    final index = pgcController.seasonIndex;
    if (_shown != index) {
      _scrolls.revealHorizontal(
        index: index,
        count: seasons.length,
        animate: _shown != null,
      );
      _shown = index;
    }
    final controller = _scrolls.controller(0);
    final colorScheme = ColorScheme.of(context);
    return SizedBox(
      height: 35,
      child: ListView.builder(
        padding: .zero,
        itemExtent: kPageItemExtent,
        controller: controller,
        itemCount: seasons.length,
        scrollDirection: .horizontal,
        physics: const AlwaysScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          final item = seasons[index];
          final isCurr = index == pgcController.seasonIndex;
          return Container(
            width: kPageItemExtent,
            margin: index != seasons.length - 1 ? const .only(right: 10) : null,
            child: Material(
              color: colorScheme.onInverseSurface,
              borderRadius: const .all(.circular(6)),
              child: InkWell(
                borderRadius: const .all(.circular(6)),
                onTap: isCurr || item.seasonId == null
                    ? null
                    : () => pgcController.changeSeason(item.seasonId!),
                child: Padding(
                  padding: const .symmetric(horizontal: 8),
                  child: Align(
                    alignment: .centerLeft,
                    child: Text(
                      item.seasonTitle ?? "",
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: TextStyle(
                        height: 1,
                        fontSize: 13,
                        color: isCurr
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                      strutStyle: const .new(height: 1, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
