import 'dart:io';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// The Linux runner reads this marker before starting Flutter. Preserve the
/// native contract and publish only successful changes, including in search.
class WindowDecorationSwitch extends StatefulWidget {
  const WindowDecorationSwitch({
    super.key,
    required this.marker,
    required this.title,
  });
  final File marker;
  final String title;
  @override
  State<WindowDecorationSwitch> createState() => _WindowDecorationSwitchState();
}

class _WindowDecorationSwitchState extends State<WindowDecorationSwitch> {
  late bool _selected = widget.marker.existsSync();
  bool _saving = false;

  @override
  void didUpdateWidget(WindowDecorationSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.marker.path != widget.marker.path) {
      _selected = widget.marker.existsSync();
    }
  }

  Future<void> _toggle(bool enabled) async {
    if (_saving) return;
    final marker = widget.marker;
    setState(() => _saving = true);
    final saved = await saveLocalChange(() async {
      if (enabled) {
        await marker.create(recursive: true);
      } else if (marker.existsSync()) {
        await marker.delete();
      }
    });
    if (!mounted) return;
    setState(() {
      _selected = widget.marker.existsSync();
      _saving = false;
    });
    if (saved) {
      SmartDialog.showToast(
        tr('pages.setting.widgets.switch_item.showtoast_c58314ff'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _selected;
    final ready = !_saving;
    return AppListTile(
      title: Text(widget.title),
      leading: const Icon(Icons.web_asset),
      onTap: ready ? () => _toggle(!current) : null,
      trailing: Transform.scale(
        scale: .8,
        alignment: Alignment.centerRight,
        child: Switch(value: current, onChanged: ready ? _toggle : null),
      ),
    );
  }
}
