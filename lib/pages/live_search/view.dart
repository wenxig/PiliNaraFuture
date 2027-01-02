import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/tabbed_search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/pages/live_search/child/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class LiveSearchPage extends StatelessWidget {
  const LiveSearchPage({super.key});

  @override
  Widget build(BuildContext context) => TabbedSearch<LiveSearchSection<Object>>(
    hint: tr('pages.live_search.view.hinttext_57308faa'),
    openDirectly: (text) {
      if (!IdUtils.digitOnlyRegExp.hasMatch(text)) return false;
      final room = int.tryParse(text);
      if (room == null) return false;
      nav.live(room);
      return true;
    },
    create: () => [LiveRoomResults(), LiveUserResults()],
    label: (section, count) => switch (section) {
      LiveRoomResults() => tr('pages.live_search.view.text_b2488ca5', [
        count,
      ]),
      LiveUserResults() => tr('pages.live_search.view.text_a64ee598', [
        count,
      ]),
    },
    body: (section) => LiveSearchChildPage(controller: section),
  );
}
