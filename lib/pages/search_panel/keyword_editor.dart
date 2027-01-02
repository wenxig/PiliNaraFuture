import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/list_editor_dialog.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class SearchKeywordEditor extends StatelessWidget {
  const SearchKeywordEditor(this.controller, {super.key});
  final SearchFiltersController controller;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return SignalBuilder(
      builder: (context) {
        final includes = controller.includeKeywords;
        final excludes = controller.excludeKeywords;
        final active = controller.hasKeywordFilter;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Text(
              tr('pages.search_panel.controller.text_f42867f2'),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              tr('pages.search_panel.controller.text_8c33a82c', [
                controller.supportsVideoTagFilter
                    ? tr('pages.search_panel.controller.argument_a447c385')
                    : '',
              ]),
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            if (active) ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final group in [includes, excludes])
                    for (final value in group)
                      _chip(colors, group, value, identical(group, includes)),
                ],
              ),
              const SizedBox(height: 12),
            ],
            LayoutBuilder(
              builder: (context, bounds) {
                final buttons = [
                  _button(context, includes, true),
                  _button(context, excludes, false),
                ];
                if (bounds.maxWidth <
                    260 * MediaQuery.textScalerOf(context).scale(14) / 14) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: buttons,
                  );
                }
                return Row(
                  spacing: 8,
                  children: [
                    for (final button in buttons) Expanded(child: button),
                  ],
                );
              },
            ),
            if (active)
              TextButton(
                onPressed: () {
                  includes.clear();
                  excludes.clear();
                },
                child: Text(tr('pages.search_panel.controller.text_29ba2993')),
              ),
          ],
        );
      },
    );
  }

  Widget _chip(
    ColorScheme colors,
    ListSignal<String> entries,
    String word,
    bool include,
  ) {
    final foreground = include
        ? colors.onSecondaryContainer
        : colors.onErrorContainer;
    return InputChip(
      avatar: Text(
        include ? '+' : '-',
        style: TextStyle(
          color: include ? colors.primary : colors.error,
          fontWeight: FontWeight.bold,
        ),
      ),
      label: Text(word, style: TextStyle(fontSize: 13, color: foreground)),
      backgroundColor: include
          ? colors.secondaryContainer
          : colors.errorContainer,
      deleteIconColor: foreground,
      onDeleted: () => entries.remove(word),
    );
  }

  Widget _button(
    BuildContext context,
    ListSignal<String> entries,
    bool include,
  ) {
    final hasWords = entries.isNotEmpty;
    final label = switch ((include, hasWords)) {
      (true, true) => 'pages.search_panel.controller.text_48b22366',
      (true, false) => 'pages.search_panel.controller.text_b8b82edd',
      (false, true) => 'pages.search_panel.controller.text_81981324',
      (false, false) => 'pages.search_panel.controller.text_3b1aff14',
    };
    return OutlinedButton.icon(
      onPressed: () => _edit(context, entries, include),
      icon: Icon(
        hasWords
            ? Icons.edit
            : include
            ? Icons.add
            : Icons.remove,
        size: 16,
      ),
      label: Text(tr(label)),
    );
  }

  Future<void> _edit(
    BuildContext context,
    ListSignal<String> keywords,
    bool isInclude,
  ) async {
    final supportsVideoTagFilter = controller.supportsVideoTagFilter;
    final title = tr(
      isInclude
          ? 'pages.search_panel.controller.title_26f33d5c'
          : 'pages.search_panel.controller.title_4b75b363',
    );
    final result = await showAppDialog<List<String>>(
      context: context,
      builder: (context) => ListEditorDialog(
        title: title,
        initialItems: List.from(keywords),
        hintText: supportsVideoTagFilter
            ? tr('pages.search_panel.controller.hinttext_18874498')
            : tr('pages.search_panel.controller.hinttext_1d288988'),
        itemLabel: isInclude
            ? tr('pages.search_panel.controller.itemlabel_0ce17fc2')
            : tr('pages.search_panel.controller.itemlabel_584a4dca'),
        validator: (value) {
          if (value.isEmpty) {
            return tr('pages.search_panel.controller.validator_8225dee9');
          }
          if (value.startsWith('#')) {
            if (!supportsVideoTagFilter) {
              return tr('pages.search_panel.controller.validator_ef8eea16');
            }
            return value.substring(1).trim().isEmpty
                ? tr('pages.search_panel.controller.validator_46970c82')
                : null;
          }
          try {
            RegExp(value);
            return null;
          } catch (_) {
            return tr('pages.search_panel.controller.validator_4c888103');
          }
        },
      ),
    );
    if (!controller.disposed && context.mounted && result != null) {
      keywords.value = result;
      SmartDialog.showToast(
        tr('pages.search_panel.controller.showtoast_45c09649', [title]),
      );
    }
  }
}
