import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Widget selectedItemMask<T>(
  ColorScheme colorScheme,
  ItemSelection<T> selection,
  T item, {
  BorderRadiusGeometry borderRadius = Style.mdRadius,
}) => ListenableBuilder(
  listenable: selection,
  builder: (_, _) => selectMask(
    colorScheme,
    selection.contains(item),
    borderRadius: borderRadius,
  ),
);

Widget selectMask(
  ColorScheme colorScheme,
  bool checked, {
  BorderRadiusGeometry borderRadius = Style.mdRadius,
}) {
  return Builder(
    builder: (context) => AnimatedOpacity(
      opacity: checked ? 1 : 0,
      duration: AppMotion.duration(context, AppMotion.press),
      curve: AppMotion.out,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: Colors.black.withValues(alpha: 0.6),
        ),
        child: AnimatedScale(
          scale: checked || MediaQuery.disableAnimationsOf(context) ? 1 : .94,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.press,
          curve: AppMotion.out,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.done_all_outlined,
              color: colorScheme.primary,
              semanticLabel: tr(
                'common.widgets.select_mask.semanticlabel_74966e20',
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
