import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/tabbed_search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/reply/reply_search_type.dart';
import 'package:pilinarafuture/pages/video/reply_search_item/child/controller.dart';
import 'package:pilinarafuture/pages/video/reply_search_item/child/view.dart';

class ReplySearchPage extends StatelessWidget {
  const ReplySearchPage({super.key, required this.type, required this.oid});

  final int type;
  final int oid;

  @override
  Widget build(BuildContext context) =>
      TabbedSearch<ReplySearchChildController>(
        key: ValueKey((type, oid)),
        allowEmpty: true,
        create: () => [
          for (final section in ReplySearchType.values)
            ReplySearchChildController(type, oid, section),
        ],
        label: (section, count) => switch (section.searchType) {
          ReplySearchType.video => tr(
            'pages.video.reply_search_item.view.text_c20f7618',
          ),
          ReplySearchType.article => tr(
            'pages.video.reply_search_item.view.text_a503c23f',
          ),
        },
        body: (section) => ReplySearchChildPage(controller: section),
      );
}
