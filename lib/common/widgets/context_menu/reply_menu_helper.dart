part of 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';

void showReplyCopyDialog(
  BuildContext context,
  String message,
  Map<String, Emote> emotes,
) {
  bool showEmote = false;
  showDialog(
    context: context,
    builder: (context) => Dialog(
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
                    showEmote = !showEmote;
                    (context as Element).markNeedsBuild();
                  },
                ),
              );
            }
            state.addLaunchMenuIfNeeded(buttonItems, index: 4);
            if (state.isUncollapsed) {
              buttonItems.add(
                ContextMenuButtonItem(
                  onPressed: () {
                    final escapedText = RegExp.escape(state.selectedText!);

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
                      onConfirm: () {
                        final currentStored = Pref.banWordForReply;
                        final existingKeywords = Pref.parseBanWordItems(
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
                        GStorage.setting.put(
                          SettingBoxKey.banWordForReply,
                          newStored,
                        );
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
  );
}
