import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/tabbed_search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/pages/live_search/child/view.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';

class LiveSearchPage extends StatelessWidget {
  const LiveSearchPage({super.key});

  @override
  Widget build(BuildContext context) => TabbedSearch<LiveSearchChildController>(
    hint: tr('pages.live_search.view.hinttext_57308faa'),
    openDirectly: (text) {
      if (!IdUtils.digitOnlyRegExp.hasMatch(text)) return false;
      final room = int.tryParse(text);
      if (room == null) return false;
      PageUtils.toLiveRoom(room);
      return true;
    },
    create: () => [
      for (final section in LiveSearchType.values)
        LiveSearchChildController(section),
    ],
    label: (section, count) => switch (section.searchType) {
      LiveSearchType.room => tr('pages.live_search.view.text_b2488ca5', [
        count,
      ]),
      LiveSearchType.user => tr('pages.live_search.view.text_a64ee598', [
        count,
      ]),
    },
    body: (section) => LiveSearchChildPage(controller: section),
  );
}
