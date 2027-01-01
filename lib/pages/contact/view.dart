import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/messages/application/sharing.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/fan/view.dart';
import 'package:pilinarafuture/pages/follow/child/child_view.dart';
import 'package:pilinarafuture/pages/follow_search/view.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key, this.isFromSelect = true});

  final bool isFromSelect;

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage>
    with SingleTickerProviderStateMixin {
  late final mid = activeAccounts.main.mid;
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppTabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void onSelect(Contact userModel) {
    finishRoute(context, userModel);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.contact.view.text_06657c27')),
        actions: [
          IconButton(
            onPressed: () async {
              final selected = await openPage<Contact>(
                context,
                (_) => FollowSearchPage(
                  mid: mid,
                  isFromSelect: widget.isFromSelect,
                ),
              );
              if (selected != null && mounted) onSelect(selected);
            },
            icon: const Icon(Icons.search),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _controller,
            tabs: [
              Tab(text: tr('pages.contact.view.text_9dccba0e')),
              Tab(text: tr('pages.contact.view.text_71ad3252')),
            ],
          ),
          Expanded(
            child: tabBarView(
              controller: _controller,
              children: [
                FollowChildPage(
                  mid: mid,
                  onSelect: widget.isFromSelect ? onSelect : null,
                ),
                FansPage(
                  showName: false,
                  onSelect: widget.isFromSelect ? onSelect : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
