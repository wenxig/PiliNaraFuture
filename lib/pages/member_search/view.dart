import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/tabbed_search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/search_type.dart';
import 'package:pilinarafuture/pages/member_search/child/controller.dart';
import 'package:pilinarafuture/pages/member_search/child/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/space/[mid]/search/params.dart';

class MemberSearchPage extends StatelessWidget {
  const MemberSearchPage({
    super.key,
    required this.mid,
    this.uname,
    this.keyword,
    this.dynamics = false,
  });
  final String? keyword;
  final bool dynamics;
  final String mid;
  final String? uname;

  @override
  Widget build(BuildContext context) =>
      TabbedSearch<MemberSearchChildController>(
        key: ValueKey(mid),
        initialKeyword: keyword,
        initialIndex: dynamics ? 1 : 0,
        onLocation: (context, query, index) => nav.updateAddress(
          ModalRoute.settingsOf(context),
          memberSearchAddress(mid, query, dynamics: index == 1),
        ),
        placeholder: Align(
          alignment: const Alignment(0, -0.5),
          child: Text(
            tr('pages.member_search.view.text_71b7d8d0', [uname ?? mid]),
            textAlign: TextAlign.center,
          ),
        ),
        create: () => [
          for (final section in MemberSearchType.values)
            MemberSearchChildController(mid, section),
        ],
        label: (section, count) => switch (section.searchType) {
          MemberSearchType.archive => tr(
            'pages.member_search.view.text_12bf8377',
            [count],
          ),
          MemberSearchType.dynamic => tr(
            'pages.member_search.view.text_7e3ecf52',
            [count],
          ),
        },
        body: (section) => MemberSearchChildPage(controller: section),
      );
}
