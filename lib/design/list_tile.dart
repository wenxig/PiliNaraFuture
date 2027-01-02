import 'package:material_ui/material_ui.dart';

/// Material owns layout, colors, semantics and text scale. Screens whose
/// parent already handles the side insets opt out of a second safe area.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    this.safeArea = false,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.dense,
    this.visualDensity,
    this.minLeadingWidth,
    this.contentPadding,
    this.isThreeLine,
    this.iconColor,
    this.tileColor,
    this.titleTextStyle,
    this.enabled = true,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
    this.onSecondaryTapUp,
  });

  final bool safeArea;
  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final bool? dense;
  final VisualDensity? visualDensity;
  final double? minLeadingWidth;
  final EdgeInsetsGeometry? contentPadding;
  final bool? isThreeLine;
  final Color? iconColor;
  final Color? tileColor;
  final TextStyle? titleTextStyle;
  final bool enabled;
  final GestureTapCallback? onTap;
  final GestureLongPressCallback? onLongPress;
  final GestureTapCallback? onSecondaryTap;
  final GestureTapUpCallback? onSecondaryTapUp;

  @override
  Widget build(BuildContext context) {
    Widget row = ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      dense: dense,
      visualDensity: visualDensity,
      minLeadingWidth: minLeadingWidth,
      contentPadding: contentPadding,
      isThreeLine: isThreeLine,
      iconColor: iconColor,
      tileColor: tileColor,
      titleTextStyle: titleTextStyle,
      enabled: enabled,
      onTap: onTap,
      onLongPress: onLongPress,
    );
    if (!safeArea) {
      row = MediaQuery.removePadding(
        context: context,
        removeLeft: true,
        removeRight: true,
        child: row,
      );
    }
    if (!enabled || (onSecondaryTap == null && onSecondaryTapUp == null)) {
      return row;
    }
    // Leave the primary gesture, focus and accessibility actions with ListTile.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTap: onSecondaryTap,
      onSecondaryTapUp: onSecondaryTapUp,
      child: row,
    );
  }
}
