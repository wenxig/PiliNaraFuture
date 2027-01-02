import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/self_sized_horizontal_list.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/motion/press.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/features/messages/application/sharing.dart';
import 'package:pilinarafuture/features/messages/data/sharing.dart';
import 'package:pilinarafuture/features/people/domain/contact.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/contact/view.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

Future<void> showPrivateShare(
  BuildContext context, {
  required Map<Object?, Object?> content,
}) async {
  final source = PrivateShare(content);
  final draft = ShareDraft(source);
  await draft.load();
  if (!context.mounted || !source.current) return;
  if (draft.contacts.isEmpty) {
    final recipient = await _chooseContact(context);
    if (recipient != null) draft.choose(recipient);
  }
  if (!context.mounted || !source.current) return;
  await showAppSheet<void>(
    context: context,
    builder: (_) => _SharePanel(draft: draft),
    useSafeArea: true,
    enableDrag: false,
    isScrollControlled: true,
  );
}

Future<Contact?> _chooseContact(BuildContext context) =>
    openPage<Contact>(context, (_) => const ContactPage());

class _SharePanel extends StatefulWidget {
  const _SharePanel({required this.draft});
  final ShareDraft draft;
  @override
  State<_SharePanel> createState() => _SharePanelState();
}

class _SharePanelState extends State<_SharePanel> {
  ShareDraft get _draft => widget.draft;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contacts = _draft.contacts;
    return Padding(
      padding: const EdgeInsets.all(12) + MediaQuery.paddingOf(context),
      child: ViewInsetsSafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('pages.share.view.text_3bb607e9')),
                iconButton(
                  size: 32,
                  iconSize: 18,
                  tooltip: tr('pages.share.view.tooltip_3fd47edc'),
                  icon: const Icon(Icons.clear),
                  onPressed: () => dismissRoute(context),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: SelfSizedHorizontalList(
                    padding: .zero,
                    itemCount: contacts.length,
                    controller: _scrollController,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = contacts[index];
                      return _Recipient(
                        key: ValueKey(item.mid),
                        contact: item,
                        selected: _draft.selected(item.mid),
                        onTap: _draft.sending
                            ? null
                            : () => setState(() => _draft.toggle(item.mid)),
                      );
                    },
                  ),
                ),
                PressTarget(
                  onTap: _draft.sending
                      ? null
                      : () async {
                          _focusNode.unfocus();
                          final selected = await _chooseContact(context);
                          if (!mounted ||
                              selected == null ||
                              !_draft.source.current) {
                            return;
                          }
                          setState(() => _draft.choose(selected));
                          if (_scrollController.hasClients) {
                            _scrollController.jumpToTop();
                          }
                        },
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 65,
                    child: Column(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          alignment: Alignment.center,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.onInverseSurface,
                            ),
                            child: Icon(
                              Icons.person_add_alt,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('pages.share.view.text_38844b13'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    readOnly: _draft.sending,
                    minLines: 1,
                    maxLines: 2,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: tr('pages.share.view.hinttext_869bab66'),
                      visualDensity: .standard,
                      hintStyle: const TextStyle(fontSize: 14),
                      border: const OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                      filled: true,
                      isDense: true,
                      contentPadding: const .symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      fillColor: theme.colorScheme.onInverseSurface,
                    ),
                    inputFormatters: [LengthLimitingTextInputFormatter(100)],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.tonal(
                  onPressed: _draft.sending ? null : _onSend,
                  style: FilledButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: const VisualDensity(
                      horizontal: -2,
                      vertical: -1,
                    ),
                  ),
                  child: Text(tr('pages.share.view.text_edecf0ae')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSend() async {
    if (_draft.sending) return;
    final result = _draft.send(_controller.text);
    if (_draft.sending) setState(() {});
    final outcome = await result;
    if (!mounted || outcome == ShareResult.busy) return;
    if (outcome == ShareResult.sent) {
      dismissRoute(context);
    } else {
      setState(() {});
    }
    SmartDialog.showToast(switch (outcome) {
      ShareResult.sent => tr('pages.share.view.showtoast_0b94eb5e'),
      ShareResult.partial => tr('pages.share.view.showtoast_1b188617'),
      ShareResult.empty => tr('pages.share.view.showtoast_4fa3108c'),
      _ => tr('pages.share.view.showtoast_9063bb4e'),
    });
  }
}

class _Recipient extends StatelessWidget {
  const _Recipient({
    super.key,
    required this.contact,
    required this.selected,
    required this.onTap,
  });
  final Contact contact;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final color = ColorScheme.of(context).primary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: PressFeedback(
          enabled: onTap != null,
          child: SizedBox(
            width: 65,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 50,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PendantAvatar(contact.avatar, size: 40, mid: contact.mid),
                      Positioned.fill(
                        child: DisclosureMotion(
                          open: selected,
                          builder: (context, p, child) => p <= 0
                              ? const SizedBox.shrink()
                              : Transform.scale(
                                  scale: 0.76 + 0.24 * p,
                                  child: Opacity(
                                    opacity: p.clamp(0, 1),
                                    child: child,
                                  ),
                                ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .3),
                              shape: BoxShape.circle,
                              border: Border.all(width: 1.5, color: color),
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  contact.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
