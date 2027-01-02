import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/presentation/page_tabs.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class _Model extends ViewModel {
  _Model(this.index);
  final int index;
  int departures = 0;
}

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host>
    with SingleTickerProviderStateMixin, ModelOwner, PageTabs<_Host, _Model> {
  @override
  _Model createPage(int index) => _Model(index);
  @override
  void leavePage(_Model page) => page.departures++;
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets(
    'a late tab list reuses the initial model; switches and concurrent routes stay isolated',
    (tester) async {
      await tester.pumpWidget(
        const Row(
          textDirection: TextDirection.ltr,
          children: [_Host(), _Host()],
        ),
      );
      final a = tester.state<_HostState>(find.byType(_Host).first);
      final b = tester.state<_HostState>(find.byType(_Host).last);
      final main = a.activePage;
      a.configureTabs(vsync: a, length: 4);
      b.configureTabs(vsync: b, length: 4);
      final sibling = b.activePage;
      expect(sibling, isNot(same(main)));
      expect(a.loadedPages, [main]);
      expect(a.activePage, same(main));
      a.tabsController.animateTo(3);
      await tester.pump();
      final selected = a.activePage;
      expect(selected.index, 3);
      expect(main.departures, 1);
      a.tabsController.animateTo(0);
      await tester.pumpAndSettle();
      expect(selected.departures, 1);
      expect(a.loadedPages, [main, selected]);
      expect(b.loadedPages, [sibling]);
      expect(sibling.departures, 0);
      await tester.pumpWidget(const SizedBox());
      expect(
        [main, sibling, selected].every((model) => model.disposed),
        isTrue,
      );
    },
  );
}
