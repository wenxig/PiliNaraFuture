import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/menu/popup.dart';

/// Compact dark menus are shared by inline and freely positioned controls.
/// Capture the source when opening the menu. A choice from an old episode
/// must not change its successor, even if the same option is available there.
class PlayerChoiceMenu<T extends Object> extends StatelessWidget {
  const PlayerChoiceMenu({
    super.key,
    required this.tooltip,
    required this.selected,
    required this.options,
    required this.label,
    required this.choose,
    required this.guard,
    this.enabled,
    this.semantics,
    this.padding = const EdgeInsets.only(left: 30),
    this.child,
  }) : assert(child != null || selected != null);

  final String tooltip;
  final T? selected;
  final List<T> Function() options;
  final String Function(T) label;
  final String Function(T)? semantics;
  final bool Function() Function() guard;
  final ValueChanged<T> choose;
  final bool Function(T)? enabled;
  final EdgeInsets padding;
  final Widget? child;

  Widget _text(T value, {bool active = true}) => Text(
    label(value),
    style: TextStyle(
      color: active ? Colors.white : const Color(0x62FFFFFF),
      fontSize: 13,
    ),
    semanticsLabel: semantics?.call(value),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  @override
  Widget build(BuildContext context) => StaticPopupMenuButton<T>(
    tooltip: tooltip,
    requestFocus: false,
    initialValue: selected,
    color: Colors.black.withValues(alpha: .8),
    menuPadding: EdgeInsets.zero,
    menuItemOuterPadding: EdgeInsets.zero,
    menuItemStateLayerColor: Colors.white,
    itemBuilder: (_) {
      final current = guard();
      return [
        for (final value in options()) _item(value, current),
      ];
    },
    child:
        child ??
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _text(selected!),
        ),
  );

  PopupMenuItem<T> _item(T value, bool Function() current) {
    final active = enabled?.call(value) ?? true;
    return PopupMenuItem<T>(
      enabled: active,
      height: 35,
      padding: padding,
      value: value,
      onTap: () {
        if (active && current()) choose(value);
      },
      child: _text(value, active: active),
    );
  }
}
