import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';

class SetSwitchItem extends StatefulWidget {
  final String title;
  final String? subtitle;
  final BoolKey field;
  final ValueChanged<bool>? onChanged;
  final bool needReboot;
  final Widget? leading;
  final void Function(BuildContext context)? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? titleStyle;
  final bool isSplit;
  final bool? dense;
  final TextStyle? subtitleStyle;

  /// Only invert the UI. Storage and onChanged keep the original value.
  final bool inverted;

  const SetSwitchItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.field,
    this.onChanged,
    this.needReboot = false,
    this.leading,
    this.onTap,
    this.contentPadding,
    this.titleStyle,
    this.isSplit = false,
    this.dense,
    this.subtitleStyle,
    this.inverted = false,
  });

  @override
  State<SetSwitchItem> createState() => _SetSwitchItemState();
}

class _SetSwitchItemState extends State<SetSwitchItem> {
  late bool val;
  StreamSubscription<bool>? _subscription;
  Object? _pending;

  void _bind() {
    _subscription?.cancel();
    _pending = null;
    final key = widget.field;
    val = prefs.read(key);
    _subscription = prefs.watch(key).listen((value) {
      if (mounted && widget.field == key && val != value) {
        setState(() => val = value);
      }
    });
  }

  @override
  void didUpdateWidget(SetSwitchItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.field != widget.field) _bind();
  }

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> switchChange([bool? value]) async {
    if (_pending != null) return;
    final pending = _pending = Object();
    final next = value == null ? !val : value != widget.inverted;
    final key = widget.field;
    final changed = widget.onChanged;
    final reboot = widget.needReboot;
    try {
      if (next && key == K.badCertificateCallback) {
        final confirmed = await showConfirmDialog(
          context: context,
          title: Text(tr('pages.setting.widgets.switch_item.text_5f926ad1')),
          content: Text(tr('pages.setting.widgets.switch_item.text_863b8897')),
        );
        if (!confirmed || !mounted || _pending != pending) return;
      }
      await prefs.write(key.to(next));
      changed?.call(next);
      if (reboot) {
        SmartDialog.showToast(
          tr('pages.setting.widgets.switch_item.showtoast_c58314ff'),
        );
      }
    } catch (_) {
      SmartDialog.showToast(tr('settings.error'));
    } finally {
      if (_pending == pending) _pending = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = val != widget.inverted;
    final titleStyle =
        widget.titleStyle ??
        theme.textTheme.titleMedium!.copyWith(
          color: widget.onTap != null && !selected
              ? theme.colorScheme.outline
              : null,
        );
    final subTitleStyle =
        widget.subtitleStyle ??
        theme.textTheme.labelMedium!.copyWith(
          color: theme.colorScheme.outline,
        );

    final switchBtn = Transform.scale(
      scale: 0.8,
      alignment: .centerRight,
      child: Switch(value: selected, onChanged: switchChange),
    );

    Widget child(Widget? trailing) => AppListTile(
      dense: widget.dense,
      contentPadding: widget.contentPadding,
      enabled: widget.onTap == null || selected,
      onTap: widget.onTap == null ? switchChange : () => widget.onTap!(context),
      title: Text(widget.title, style: titleStyle),
      subtitle: widget.subtitle != null
          ? Text(widget.subtitle!, style: subTitleStyle)
          : null,
      leading: widget.leading,
      trailing: trailing,
    );

    if (widget.isSplit) {
      return Row(
        children: [
          Expanded(child: child(null)),
          SizedBox(
            height: 25,
            child: VerticalDivider(
              width: 1,
              color: theme.colorScheme.outline.withValues(alpha: .3),
            ),
          ),
          Padding(padding: const .only(left: 4, right: 24), child: switchBtn),
        ],
      );
    }

    return child(switchBtn);
  }
}
