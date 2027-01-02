import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';

Future<void> editSegmentLimit(BuildContext context, double value) => _edit(
  context,
  title: tr('pages.sponsor_block.view.text_b290f187'),
  initial: value.toString(),
  keyboard: const TextInputType.numberWithOptions(decimal: true),
  suffix: tr('pages.sponsor_block.view.suffixtext_043a7187'),
  formatters: FilteringText.decimal,
  error: tr('segments.invalidLength'),
  parse: (input) {
    final seconds = double.tryParse(input);
    return seconds != null &&
            (seconds * 1000).isFinite &&
            K.blockLimit.valid(seconds)
        ? K.blockLimit.to(seconds)
        : null;
  },
);

Future<void> editSegmentIdentity(BuildContext context, String id) => _edit(
  context,
  title: tr('pages.sponsor_block.view.text_2b8eac25'),
  initial: id,
  formatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]+'))],
  error: tr('pages.sponsor_block.view.validator_010ace0d'),
  parse: (input) => RegExp(r'^[a-zA-Z0-9]{30,}$').hasMatch(input)
      ? K.blockUserID.to(input)
      : null,
  random: () => K.blockUserID.to(ClientIds.blockUserId()),
);

Future<void> _edit(
  BuildContext context, {
  required String title,
  required String initial,
  required String error,
  required List<TextInputFormatter> formatters,
  required Change? Function(String input) parse,
  Change Function()? random,
  TextInputType? keyboard,
  String? suffix,
}) async {
  final field = GlobalKey<FormFieldState<String>>();
  final change = await showAppDialog<Change>(
    context: context,
    builder: (dialog) {
      void save() {
        final state = field.currentState;
        if (state != null && state.validate()) {
          finishRoute(dialog, parse(state.value!));
        }
      }

      return AlertDialog(
        scrollable: true,
        title: Text(title, style: const TextStyle(fontSize: 15)),
        content: TextFormField(
          key: field,
          initialValue: initial,
          keyboardType: keyboard,
          textInputAction: TextInputAction.done,
          minLines: 1,
          maxLines: random == null ? 1 : 4,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: formatters,
          decoration: InputDecoration(suffixText: suffix, errorMaxLines: 3),
          validator: (value) => parse(value ?? '') == null ? error : null,
          onFieldSubmitted: (_) => save(),
        ),
        actions: [
          if (random != null)
            TextButton(
              onPressed: () => finishRoute(dialog, random()),
              child: Text(tr('pages.sponsor_block.view.text_75ca4f92')),
            ),
          TextButton(
            onPressed: () => dismissRoute(dialog),
            child: Text(
              tr('pages.sponsor_block.view.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(dialog).outline),
            ),
          ),
          TextButton(
            onPressed: save,
            child: Text(tr('pages.sponsor_block.view.text_fac2a67a')),
          ),
        ],
      );
    },
  );
  if (change != null && context.mounted) {
    await saveLocalChange(() => prefs.write(change));
  }
}
