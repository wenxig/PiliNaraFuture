import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Reusable single-choice tile, with independent trailing actions.
class M3eOptionItem extends StatelessWidget {
  const M3eOptionItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.selectionControl = false,
    this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool selectionControl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);
    final foreground = selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurface;
    final secondary = selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurfaceVariant;
    final effectiveLeading =
        leading ??
        (selectionControl
            ? Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              )
            : null);
    return Semantics(
      selected: selectionControl ? selected : null,
      inMutuallyExclusiveGroup: selectionControl,
      child: Material(
        animationDuration: AppMotion.duration(context, AppMotion.feedback),
        color: selected ? colorScheme.secondaryContainer : Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: subtitle == null ? 56 : 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  if (effectiveLeading case final effectiveLeading?) ...[
                    IconTheme(
                      data: IconThemeData(size: 20, color: secondary),
                      child: effectiveLeading,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle(
                          style: textTheme.bodyLarge!.copyWith(
                            color: foreground,
                          ),
                          child: title,
                        ),
                        if (subtitle case final subtitle?)
                          DefaultTextStyle(
                            style: textTheme.bodyMedium!.copyWith(
                              color: secondary,
                            ),
                            child: subtitle,
                          ),
                      ],
                    ),
                  ),
                  if (trailing case final trailing?) ...[
                    const SizedBox(width: 8),
                    IconTheme(
                      data: IconThemeData(
                        size: 20,
                        color: selected
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurface,
                      ),
                      child: trailing,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
