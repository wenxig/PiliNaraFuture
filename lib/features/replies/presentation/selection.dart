import 'package:collection/collection.dart' show IterableExtension;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Emote;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/extension/selectable_region_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

void showReplyCopyDialog(
  BuildContext context,
  String message,
  Map<String, Emote> emotes,
) {
  bool showEmote = false;
  showAppDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, redraw) => Dialog(
        constraints: const BoxConstraints.tightFor(width: 380),
        child: Padding(
          padding: const .symmetric(horizontal: 20, vertical: 16),
          child: SelectionArea(
            contextMenuBuilder: (_, state) {
              final buttonItems = state.contextMenuButtonItems;
              if (emotes.isNotEmpty) {
                buttonItems.insertOrAdd(
                  3,
                  ContextMenuButtonItem(
                    label: showEmote
                        ? tr(
                            'common.widgets.context_menu.reply_menu_helper.label_dd818618',
                          )
                        : tr(
                            'common.widgets.context_menu.reply_menu_helper.label_c762ed73',
                          ),
                    onPressed: () {
                      state.hideAndClear();
                      if (context.mounted) redraw(() => showEmote = !showEmote);
                    },
                  ),
                );
              }
              state.addLaunchMenuIfNeeded(buttonItems, index: 4);
              if (state.isUncollapsed) {
                buttonItems.add(
                  ContextMenuButtonItem(
                    onPressed: () {
                      final selected = state.selectedText;
                      if (selected == null ||
                          selected.isEmpty ||
                          !context.mounted) {
                        return;
                      }
                      final escapedText = RegExp.escape(selected);

                      showConfirmDialog(
                        context: context,
                        title: Text(
                          tr(
                            'common.widgets.context_menu.reply_menu_helper.text_f5325548',
                          ),
                        ),
                        content: Text(
                          escapedText,
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: .bold,
                          ),
                        ),
                        onConfirm: () async {
                          final currentStored = Pref.banWordForReply;
                          final existingKeywords = KeywordPatterns.parse(
                            currentStored,
                          );
                          if (existingKeywords.contains(escapedText)) {
                            SmartDialog.showToast(
                              tr(
                                'common.widgets.context_menu.reply_menu_helper.showtoast_b49dda80',
                              ),
                            );
                            return;
                          }
                          final newStored = [
                            ...existingKeywords,
                            escapedText,
                          ].join('\n');
                          if (!await saveLocalChange(
                            () => prefs.write(K.banWordForReply.to(newStored)),
                          )) {
                            return;
                          }
                          SmartDialog.showToast(
                            tr(
                              'common.widgets.context_menu.reply_menu_helper.showtoast_1bd91a7d',
                            ),
                          );
                        },
                      );
                    },
                    label: tr(
                      'common.widgets.context_menu.reply_menu_helper.label_ff3028b9',
                    ),
                  ),
                );
              }
              return AdaptiveTextSelectionToolbar.buttonItems(
                buttonItems: buttonItems,
                anchors: state.contextMenuAnchors,
              );
            },
            child: SingleChildScrollView(
              child: Text.rich(
                showEmote
                    ? TextSpan(
                        children: emotes.entries.mapIndexed((i, e) {
                          final emote = e.value;
                          final size = emote.size.toInt() * 25.0;
                          return TextSpan(
                            children: [
                              if (i != 0) const TextSpan(text: '\n\n'),
                              WidgetSpan(
                                child: NetworkImgLayer(
                                  src: emote.url,
                                  type: .emote,
                                  width: size,
                                  height: size,
                                ),
                              ),
                              TextSpan(text: '\n${e.key}\n${emote.url}'),
                            ],
                          );
                        }).toList(),
                      )
                    : TextSpan(text: message),
                style: const TextStyle(fontSize: 15, height: 1.7),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
