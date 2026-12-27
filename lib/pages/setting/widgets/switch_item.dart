import 'dart:async';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class SetSwitchItem extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String setKey;
  final bool defaultVal;
  final ValueChanged<bool>? onChanged;
  final bool needReboot;
  final Widget? leading;
  final void Function(BuildContext context)? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? titleStyle;
  final bool isSplit;

  /// Only invert the UI. Storage and onChanged keep the original value.
  final bool inverted;

  const SetSwitchItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.setKey,
    this.defaultVal = false,
    this.onChanged,
    this.needReboot = false,
    this.leading,
    this.onTap,
    this.contentPadding,
    this.titleStyle,
    this.isSplit = false,
    this.inverted = false,
  });

  @override
  State<SetSwitchItem> createState() => _SetSwitchItemState();
}

class _SetSwitchItemState extends State<SetSwitchItem> {
  late bool val;

  StreamSubscription<bool>? _subscription;
  bool _busy = false;

  void _bind() {
    _subscription?.cancel();
    final key = registeredFields[widget.setKey];
    if (key is BoolKey) {
      val = prefs.read(key);
      _subscription = prefs.watch(key).listen((value) {
        if (mounted && val != value) setState(() => val = value);
      });
    } else {
      final field = storedFields[widget.setKey] as StoredKey<bool>;
      val = prefs.stored(field) ?? widget.defaultVal;
      _subscription = prefs
          .watchStored(field)
          .map((v) => v ?? widget.defaultVal)
          .listen((value) {
            if (mounted && val != value) setState(() => val = value);
          });
    }
  }

  @override
  void didUpdateWidget(SetSwitchItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.setKey != widget.setKey) _bind();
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
    if (_busy) return;
    _busy = true;
    final next = value == null ? !val : value != widget.inverted;
    final address = widget.setKey;
    final changed = widget.onChanged;
    final reboot = widget.needReboot;
    try {
      if (next && address == SettingBoxKey.badCertificateCallback) {
        final confirmed = await showConfirmDialog(
          context: context,
          title: Text(tr('pages.setting.widgets.switch_item.text_5f926ad1')),
          content: Text(tr('pages.setting.widgets.switch_item.text_863b8897')),
        );
        if (!confirmed || !mounted) return;
      }
      final key = registeredFields[address];
      if (key is BoolKey) {
        await prefs.write(key.to(next));
      } else {
        await prefs.write((storedFields[address] as StoredKey<bool>).to(next));
      }
      if (mounted && widget.setKey == address) setState(() => val = next);
      changed?.call(next);
      if (reboot) {
        SmartDialog.showToast(
          tr('pages.setting.widgets.switch_item.showtoast_c58314ff'),
        );
      }
    } catch (_) {
      SmartDialog.showToast(tr('settings.error'));
    } finally {
      _busy = false;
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
    final subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );

    final switchBtn = Transform.scale(
      scale: 0.8,
      alignment: .centerRight,
      child: Switch(value: selected, onChanged: switchChange),
    );

    Widget child(Widget? trailing) => ListTile(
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
