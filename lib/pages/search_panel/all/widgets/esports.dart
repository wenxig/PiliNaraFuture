import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/models/search/search_esports.dart';
import 'package:pilinarafuture/pages/match_info/widgets/match_info_item.dart';
import 'package:pilinarafuture/router/navigation.dart';

class SearchEsportsItem extends StatelessWidget {
  const SearchEsportsItem({
    super.key,
    required this.item,
  });

  final SearchEsports item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final contest = item.contest.first;
    return Padding(
      padding: const .symmetric(vertical: 5),
      child: Center(
        child: PressTarget(
          behavior: .opaque,
          onTap: () => nav.open<void>(
            RouteId.matchInfo,
            parameters: {'cid': contest.id.toString()},
          ),
          child: buildContestItem(colorScheme, contest),
        ),
      ),
    );
  }
}
