part of 'package:pilinarafuture/pages/dynamics/widgets/content_panel.dart';

Widget dynTextMenuBuilder(
  SelectableRegionState state,
  String text,
  ModuleDynamicModel? moduleDynamic,
) {
  final buttonItems = state.contextMenuButtonItems
    ..insertOrAdd(
      3,
      ContextMenuButtonItem(
        label: tr('common.widgets.context_menu.dyn_menu_helper.label_dd818618'),
        onPressed: () {
          state.hideAndClear();
          _showTextDialog(text);
        },
      ),
    )
    ..insertOrAdd(
      4,
      ContextMenuButtonItem(
        label: tr('common.widgets.context_menu.dyn_menu_helper.label_c762ed73'),
        onPressed: () {
          state.hideAndClear();
          _showEmoteDialog(moduleDynamic);
        },
      ),
    );
  _addDynFilterItem(buttonItems, state);
  state.addLaunchMenuIfNeeded(buttonItems, index: 5);
  return AdaptiveTextSelectionToolbar.buttonItems(
    buttonItems: buttonItems,
    anchors: state.contextMenuAnchors,
  );
}

void _addDynFilterItem(
  List<ContextMenuButtonItem> buttonItems,
  SelectableRegionState state,
) {
  if (state.isUncollapsed) {
    buttonItems.add(
      ContextMenuButtonItem(
        onPressed: () {
          final escapedText = RegExp.escape(state.selectedText!);

          showConfirmDialog(
            context: Get.context!,
            title: Text(
              tr('common.widgets.context_menu.dyn_menu_helper.text_f2063331'),
            ),
            content: Text(
              escapedText,
              style: const TextStyle(color: Colors.green, fontWeight: .bold),
            ),
            onConfirm: () {
              final currentStored = Pref.banWordForDyn;
              final existingKeywords = Pref.parseBanWordItems(currentStored);
              if (existingKeywords.contains(escapedText)) {
                SmartDialog.showToast(
                  tr(
                    'common.widgets.context_menu.dyn_menu_helper.showtoast_b49dda80',
                  ),
                );
                return;
              }
              final newStored = [...existingKeywords, escapedText].join('\n');
              GStorage.setting.put(SettingBoxKey.banWordForDyn, newStored);
              DynamicsDataModel.banWordForDyn = Pref.compileBanWord(newStored);
              DynamicsDataModel.enableFilter = true;
              SmartDialog.showToast(
                tr(
                  'common.widgets.context_menu.dyn_menu_helper.showtoast_1bd91a7d',
                ),
              );
            },
          );
        },
        label: tr('common.widgets.context_menu.dyn_menu_helper.label_ff3028b9'),
      ),
    );
  }
}

void _showEmoteDialog(ModuleDynamicModel? moduleDynamic) {
  if (moduleDynamic == null) return;
  final richTextNodes =
      moduleDynamic.desc?.richTextNodes ??
      moduleDynamic.major?.opus?.summary?.richTextNodes;
  if (richTextNodes == null || richTextNodes.isEmpty) return;
  Map<String, Emoji>? emotes;
  for (final e in richTextNodes) {
    if (e.type == 'RICH_TEXT_NODE_TYPE_EMOJI') {
      emotes ??= <String, Emoji>{};
      if (!emotes.containsKey(e.origText)) {
        emotes[e.origText!] = e.emoji!;
      }
    }
  }
  if (emotes == null || emotes.isEmpty) return;
  showDialog(
    context: Get.context!,
    builder: (context) => Dialog(
      child: Padding(
        padding: const .symmetric(horizontal: 20, vertical: 16),
        child: SelectionArea(
          contextMenuBuilder: openUrlMenuBuilder,
          child: SingleChildScrollView(
            child: Text.rich(
              TextSpan(
                children: emotes!.entries.mapIndexed((i, e) {
                  final emoji = e.value;
                  final size = emoji.size * 25.0;
                  return TextSpan(
                    children: [
                      if (i != 0) const TextSpan(text: '\n\n'),
                      WidgetSpan(
                        child: NetworkImgLayer(
                          src: emoji.url,
                          type: .emote,
                          width: size,
                          height: size,
                        ),
                      ),
                      TextSpan(text: '\n${e.key}\n${emoji.url}'),
                    ],
                  );
                }).toList(),
              ),
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
          ),
        ),
      ),
    ),
  );
}

void _showTextDialog(String text) {
  showDialog(
    context: Get.context!,
    builder: (context) => Dialog(
      child: Padding(
        padding: const .symmetric(horizontal: 20, vertical: 16),
        child: SelectionArea(
          contextMenuBuilder: (_, state) {
            final buttonItems = state.contextMenuButtonItems;
            state.addLaunchMenuIfNeeded(buttonItems, index: 3);
            _addDynFilterItem(buttonItems, state);
            return AdaptiveTextSelectionToolbar.buttonItems(
              buttonItems: buttonItems,
              anchors: state.contextMenuAnchors,
            );
          },
          child: SingleChildScrollView(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
          ),
        ),
      ),
    ),
  );
}
