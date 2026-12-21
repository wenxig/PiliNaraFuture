part of 'package:pilinarafuture/pages/live_room/superchat/superchat_card.dart';

Widget scMenuBuilder(BuildContext context, SelectableRegionState state) {
  final buttonItems = state.contextMenuButtonItems;
  if (state.isUncollapsed) {
    buttonItems
      ..insertOrAdd(
        3,
        ContextMenuButtonItem(
          label: tr(
            'common.widgets.context_menu.live_menu_helper.label_c20f7618',
          ),
          onPressed: () {
            state.onMenuPressed((text) => PiliScheme.videoPush(null, text));
          },
        ),
      )
      ..insertOrAdd(
        4,
        ContextMenuButtonItem(
          label: tr(
            'common.widgets.context_menu.live_menu_helper.label_44ce7ae9',
          ),
          onPressed: () {
            state.onMenuPressed((text) => nav.results(text));
          },
        ),
      );
  }
  return AdaptiveTextSelectionToolbar.buttonItems(
    buttonItems: buttonItems,
    anchors: state.contextMenuAnchors,
  );
}
