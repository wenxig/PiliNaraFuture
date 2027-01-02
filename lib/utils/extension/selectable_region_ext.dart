import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

extension SelectableRegionStateExt on SelectableRegionState {
  static final _schemeRegex = RegExp(r'[\w\-]+://\S');

  void addLaunchMenuIfNeeded(
    List<ContextMenuButtonItem> buttonItems, {
    required int index,
  }) {
    if (isUncollapsed) {
      final isScheme = selectedText?.startsWith(_schemeRegex) == true;
      buttonItems.insertOrAdd(
        index,
        ContextMenuButtonItem(
          label: isScheme ? tr('links.open') : tr('links.search'),
          onPressed: () => onMenuPressed(
            isScheme
                ? openLink
                : (text) => nav.results(
                    text,
                    off: routeStackObserver.topRoute is! PageRoute,
                  ),
          ),
        ),
      );
    }
  }

  String? get selectedText => selectable?.getSelectedContent()?.plainText;

  bool get isUncollapsed => selectionDelegate.value.status == .uncollapsed;

  void onMenuPressed(
    ValueChanged<String> callback, {
    ValueGetter<String?>? content,
  }) {
    final text = content?.call() ?? selectedText;
    hideAndClear();
    if (text != null && text.isNotEmpty) {
      callback(text);
    }
  }

  void hideAndClear() {
    hideToolbar();
    clearSelection();
  }
}
