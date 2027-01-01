import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Keep the draft in the view. Pagination and retries only see submissions.
mixin SearchInput<W extends StatefulWidget> on State<W> {
  final draft = TextEditingController();
  final _focus = FocusNode();

  void submit(String text);
  void clearSearch();

  AppBar searchAppBar({
    String? hint,
    bool autofocus = true,
    List<Widget>? actions,
    IconData icon = Icons.search,
  }) => AppBar(
    actions: [
      IconButton(
        tooltip: tr('pages.common.search.common_search_page.tooltip_44ce7ae9'),
        onPressed: () => submit(draft.text),
        icon: Icon(icon, size: 22),
      ),
      ...?actions,
      const SizedBox(width: 10),
    ],
    title: TextField(
      autofocus: autofocus,
      controller: draft,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      textAlignVertical: TextAlignVertical.center,
      decoration: InputDecoration(
        hintText:
            hint ??
            tr('pages.common.search.common_search_page.hinttext_44ce7ae9'),
        visualDensity: .standard,
        border: InputBorder.none,
        suffixIcon: IconButton(
          tooltip: tr(
            'pages.common.search.common_search_page.tooltip_1ef3de06',
          ),
          icon: const Icon(Icons.clear, size: 22),
          onPressed: () {
            if (draft.text.isEmpty) {
              dismissRoute(context);
              return;
            }
            draft.clear();
            clearSearch();
            _focus.requestFocus();
          },
        ),
      ),
      onChanged: (value) {
        if (value.isEmpty) clearSearch();
      },
      onSubmitted: submit,
    ),
  );

  @override
  void dispose() {
    draft.dispose();
    _focus.dispose();
    super.dispose();
  }
}
