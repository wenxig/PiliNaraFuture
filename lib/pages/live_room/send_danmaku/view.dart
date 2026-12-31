import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide TextField;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/text_field/text_field.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/presentation/chat_draft.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/live_emote/view.dart';

class LiveSendDmPanel extends CommonRichTextPubPage {
  final int roomId;
  final Widget medal;
  final ChatEditor editor;
  final Future<LoadingState<void>> Function(LiveMessage) send;

  LiveSendDmPanel({
    super.key,
    super.autofocus,
    super.panelType,
    required this.roomId,
    required this.send,
    required this.editor,
    this.medal = const SizedBox.shrink(),
  }) : super(items: editor.initial, onSave: editor.save);

  @override
  State<LiveSendDmPanel> createState() => _LiveSendDmPanelState();
}

class _LiveSendDmPanelState
    extends CommonRichTextPubPageState<LiveSendDmPanel> {
  @override
  Widget build(BuildContext context) {
    return ViewSafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            color: theme.colorScheme.surface,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...buildInputView(theme),
              Flexible(child: buildPanelContainer(Colors.transparent)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget? get customPanel => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
    ),
    child: LiveEmotePanel(
      key: ValueKey(widget.roomId),
      onChoose: onChooseEmote,
      roomId: widget.roomId,
      onSendEmoticonUnique: (emote) {
        final code = emote.emoticonUnique;
        if (code != null && code.isNotEmpty) {
          publishOnce(() => _send(code));
        }
      },
    ),
  );

  List<Widget> buildInputView(ThemeData theme) {
    return [
      Padding(
        padding: const EdgeInsets.only(
          top: 12,
          right: 15,
          left: 15,
          bottom: 10,
        ),
        child: Listener(
          onPointerUp: (event) {
            if (panelType.value != .keyboard) {
              updatePanelType(.keyboard);
            }
          },
          child: RichTextField(
            key: key,
            controller: editController,
            minLines: 1,
            maxLines: 2,
            autofocus: false,
            textInputAction: TextInputAction.send,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            focusNode: focusNode,
            decoration: InputDecoration(
              hintText: tr(
                'pages.live_room.send_danmaku.view.hinttext_135e6199',
              ),
              border: InputBorder.none,
              hintStyle: const TextStyle(fontSize: 14),
            ),
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ),
      Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.1)),
      Container(
        height: 52,
        padding: const .symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [emojiBtn, const SizedBox(width: 4), widget.medal],
            ),
            SignalBuilder(
              builder: (_) => FilledButton.tonal(
                onPressed: canSubmit ? submit : null,
                style: FilledButton.styleFrom(
                  visualDensity: .compact,
                  padding: const .symmetric(horizontal: 20, vertical: 10),
                ),
                child: Text(
                  tr('pages.live_room.send_danmaku.view.text_edecf0ae'),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  @override
  Future<void> onCustomPublish({List? pictures}) => _send();

  Future<void> _send([String? emote]) async {
    if (!widget.editor.active()) return;
    final draft = chatMessage(editController.items);
    final message = emote == null
        ? draft
        : (text: emote, replyMid: 0, replyId: '', emote: true);
    final res = await widget.send(message);
    if (!mounted || !widget.editor.active()) return;
    if (!res.isSuccess) {
      res.toast();
      return;
    }
    if (draft == chatMessage(editController.items) &&
        (emote == null || editController.items.isEmpty)) {
      widget.editor.save(const []);
      hasPub = finishRoute(context);
    }
    SmartDialog.showToast(
      tr('pages.live_room.send_danmaku.view.showtoast_34c680fe'),
    );
  }

  @override
  Future<void>? onMention([bool fromClick = false]) => null;
}
