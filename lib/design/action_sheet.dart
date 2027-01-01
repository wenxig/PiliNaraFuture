import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';

/// Describe the visible actions, then let the originating page handle the
/// result. No action runs in the context of an outgoing bottom sheet.
final class SheetChoice<T extends Object> {
  const SheetChoice(this.value, this.label, {this.icon, this.color});
  final T value;
  final String label;
  final IconData? icon;
  final Color? color;
}

Future<T?> chooseAction<T extends Object>(
  BuildContext context,
  List<SheetChoice<T>> choices,
) => showAppSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
  ),
  builder: (sheet) {
    final theme = Theme.of(sheet);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => finishRoute(sheet),
          child: Semantics(
            label: MaterialLocalizations.of(sheet).closeButtonLabel,
            button: true,
            child: SizedBox(
              height: 35,
              width: double.infinity,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline,
                    borderRadius: const .all(.circular(3)),
                  ),
                  child: const SizedBox(width: 32, height: 3),
                ),
              ),
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(sheet).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final choice in choices)
                  ListTile(
                    key: ValueKey(choice.value),
                    onTap: () => finishRoute(sheet, choice.value),
                    minLeadingWidth: 0,
                    leading: choice.icon == null
                        ? null
                        : Icon(choice.icon, color: choice.color, size: 19),
                    title: Text(
                      choice.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: choice.color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  },
);
