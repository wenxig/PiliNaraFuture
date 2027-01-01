import 'package:collection/collection.dart' show IterableExtension;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/selectable_region_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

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
          _showTextDialog(state.context, text);
        },
      ),
    )
    ..insertOrAdd(
      4,
      ContextMenuButtonItem(
        label: tr('common.widgets.context_menu.dyn_menu_helper.label_c762ed73'),
        onPressed: () {
          state.hideAndClear();
          _showEmoteDialog(state.context, moduleDynamic);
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
          if (!state.mounted) return;
          final selected = state.selectedText;
          if (selected == null || selected.isEmpty) return;
          final escapedText = RegExp.escape(selected);
          state.hideAndClear();

          showConfirmDialog(
            context: state.context,
            title: Text(
              tr('common.widgets.context_menu.dyn_menu_helper.text_f2063331'),
            ),
            content: Text(
              escapedText,
              style: const TextStyle(color: Colors.green, fontWeight: .bold),
            ),
            onConfirm: () async {
              final currentStored = Pref.banWordForDyn;
              final existingKeywords = KeywordPatterns.parse(currentStored);
              if (existingKeywords.contains(escapedText)) {
                SmartDialog.showToast(
                  tr(
                    'common.widgets.context_menu.dyn_menu_helper.showtoast_b49dda80',
                  ),
                );
                return;
              }
              final newStored = [...existingKeywords, escapedText].join('\n');
              if (!await saveLocalChange(
                () => prefs.write(K.banWordForDyn.to(newStored)),
              )) {
                return;
              }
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

void _showEmoteDialog(BuildContext context, ModuleDynamicModel? moduleDynamic) {
  if (moduleDynamic == null) return;
  final richTextNodes =
      moduleDynamic.desc?.richTextNodes ??
      moduleDynamic.major?.opus?.summary?.richTextNodes;
  if (richTextNodes == null || richTextNodes.isEmpty) return;
  final emotes = <String, Emoji>{};
  for (final node in richTextNodes) {
    if (node.type == 'RICH_TEXT_NODE_TYPE_EMOJI' &&
        node.origText != null &&
        node.emoji != null) {
      emotes.putIfAbsent(node.origText!, () => node.emoji!);
    }
  }
  if (emotes.isEmpty) return;
  showAppDialog(
    context: context,
    builder: (context) => Dialog(
      child: Padding(
        padding: const .symmetric(horizontal: 20, vertical: 16),
        child: SelectionArea(
          contextMenuBuilder: openUrlMenuBuilder,
          child: SingleChildScrollView(
            child: Text.rich(
              TextSpan(
                children: emotes.entries.mapIndexed((i, e) {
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

void _showTextDialog(BuildContext context, String text) {
  showAppDialog(
    context: context,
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
